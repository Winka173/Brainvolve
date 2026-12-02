"""Compare both rendered scenes, including the pixels of each location."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from io import BytesIO
from pathlib import Path

from PIL import Image, ImageChops
from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


CELL = re.compile(r'checkbox "Scene ([AB]) · ([A-D][1-4]) · ([^"]+)"')


def read_scenes(page):
    view = " ".join(page.locator("body").aria_snapshot().split())
    scenes = {"A": {}, "B": {}}
    for scene, cell, detail in CELL.findall(view):
        scenes[scene][cell] = detail
    assert [len(contents) for contents in scenes.values()] == [16, 16], view
    return scenes


def checkbox(page, label):
    return page.get_by_role("checkbox", name=label, exact=True)


def select(page, label):
    control = checkbox(page, label)
    expect(control).to_be_visible()
    expect(control).to_be_enabled()
    bounds = control.bounding_box()
    assert bounds, label
    page.mouse.click(bounds["x"] + bounds["width"] / 2, bounds["y"] + bounds["height"] / 2)
    expect(control).to_be_checked()


def location_label(scenes, which, cell):
    return f"Scene {which} · {cell} · {scenes[which][cell]}"


def pixel_differences(page, scenes):
    page.mouse.move(40, 55)
    screenshot = Image.open(BytesIO(page.screenshot())).convert("RGB")
    changed = {}
    for location in scenes["A"]:
        sections = []
        for which in ("A", "B"):
            box = checkbox(page, location_label(scenes, which, location)).bounding_box()
            assert box and box["width"] > 44 and box["height"] > 44, (location, box)
            left = round(box["x"] + 6)
            top = round(box["y"] + 6)
            width = int(box["width"]) - 12
            height = int(box["height"]) - 12
            sections.append(screenshot.crop((left, top, left + width, top + height)))
        diff = ImageChops.difference(*sections)
        changed[location] = sum(max(channel) > 24 for channel in diff.getdata())
    return changed


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 8):
        expect(semantic_text(page, f"Round {index} of 7")).to_be_visible()
        scenes = read_scenes(page)
        changes = sorted(location for location in scenes["A"] if scenes["A"][location] != scenes["B"][location])
        assert len(changes) == 4
        # This verifies what the raster actually depicts, including the cells
        # that accessible labels say should be unchanged.
        pixels = pixel_differences(page, scenes)
        if {cell for cell, count in pixels.items() if count > 25} != set(changes):
            page.screenshot(path=evidence / "debug-difference-hunt-pixel-mismatch.png")
            raise AssertionError((index, changes, pixels, scenes))
        picked = changes[:]
        check = button(page, "Check differences")
        expect(check).to_be_disabled()
        if index == 1:
            capture(page, check, "preview-difference-hunt-pair-en", evidence)
            picked[0] = next(cell for cell in scenes["A"] if cell not in changes)
        for count, location in enumerate(picked, 1):
            which = "B" if count % 2 else "A"
            select(page, location_label(scenes, which, location))
            other = "A" if which == "B" else "B"
            expect(checkbox(page, location_label(scenes, other, location))).to_be_checked()
            expect(semantic_text(page, f"{count}/4 locations marked")).to_be_visible()
            if (index, count) == (1, 1):
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                assert read_scenes(page) == scenes
                for panel in ("A", "B"):
                    expect(checkbox(page, location_label(scenes, panel, location))).to_be_checked()
                capture(page, check, "preview-difference-hunt-recovered-en", evidence)
        press(page, "Check differences")
        expect(page.get_by_role("heading", name=f"{3 if index == 1 else 4}/4 differences found", exact=True)).to_be_visible()
        view = " ".join(page.locator("body").aria_snapshot().split())
        for location in changes:
            assert f"{location} · Changed from {scenes['A'][location]} to {scenes['B'][location]}." in view, view
        if index == 1:
            capture(page, button(page, "Next round"), "preview-difference-hunt-graded-en", evidence)
        press(page, "Next round" if index < 7 else "See results")
    expect(semantic_text(page, "In-app score: 96/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-difference-hunt-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    select(page, "Cảnh A · B1 · 1 viên đá")
    choose(page, "Cảnh B")
    expect(checkbox(page, "Cảnh B · B1 · Đèn có 1 khe")).to_be_checked()
    select(page, "Cảnh B · B2 · 2 viên đá")
    press(page, "Kiểm tra khác biệt")
    expect(page.get_by_role("heading", name="Tìm đúng 2/2 điểm khác biệt", exact=True)).to_be_visible()
    view = " ".join(page.locator("body").aria_snapshot().split())
    assert "Cảnh B · B2 · 2 viên đá · Tìm đúng khác biệt" in view, view
    capture(page, button(page, "Kết thúc luyện tập"), "preview-difference-hunt-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 1060}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=ATT05",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: exact pixel changes on seven scene pairs, 27/28 at 96/100, recovered shared marks and Vietnamese comparison.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-attention-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-difference-hunt")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="ATT05", title="Difference Hunt", slug="difference-hunt")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

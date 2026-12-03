"""Verify rendered projections by tracing rays through the displayed cube stacks."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page


def trace(heights, direction):
    side = max(r for r, _ in heights)
    extent = max(side, max(heights.values()))
    occupied = {(r, c, z) for (r, c), height in heights.items() for z in range(1, height + 1)}
    if direction == "top":
        return {(r, c) for r, c, _ in occupied}
    if direction == "front":
        return {(extent + 1 - z, c) for _, c, z in occupied}
    if direction == "right":
        return {(extent + 1 - z, side + 1 - r) for r, _, z in occupied}
    if direction == "back":
        return {(extent + 1 - z, side + 1 - c) for _, c, z in occupied}
    assert direction == "left"
    return {(extent + 1 - z, r) for r, _, z in occupied}


def collect(page, vietnamese=False):
    snapshot = page.locator("body").aria_snapshot()
    if vietnamese:
        row, column, height, prefix = "hàng", "cột", "độ cao", "Phương án"
    else:
        row, column, height, prefix = "row", "column", "height", "Option"
    heights = {
        (int(r), int(c)): int(h)
        for r, c, h in re.findall(rf'cell "{row} (\d+), {column} (\d+) · {height} (\d+)"', snapshot, re.IGNORECASE)
    }
    choices = {}
    for number, points in re.findall(rf'button "{prefix} (\d+) · ([^"]+)"', snapshot):
        choices[int(number)] = {
            (int(r), int(c)) for r, c in re.findall(rf"{row}\s+(\d+),\s+{column}\s+(\d+)", points, re.IGNORECASE)
        }
    return heights, choices


def option(page, label, index):
    return page.get_by_role("button", name=re.compile(rf"^{label} {index} · "))


def click_choice(page, label, index):
    control = option(page, label, index)
    control.scroll_into_view_if_needed()
    rect = control.bounding_box()
    page.mouse.click(rect["x"] + rect["width"] / 2, rect["y"] + rect["height"] / 2)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    directions = set()
    for index in range(1, 11):
        expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
        prompt = page.get_by_role("heading", name=re.compile(r"^Choose the \w+ view$"))
        direction = prompt.text_content().split()[2]
        directions.add(direction)
        if index == 1:
            rotation = button(page, "Rotate model")
            rotation.scroll_into_view_if_needed()
            rect = rotation.bounding_box()
            page.mouse.dblclick(rect["x"] + rect["width"] / 2, rect["y"] + rect["height"] / 2)
            expect(semantic_text(page, "Model rotation · 180 degrees")).to_be_visible()
        press(page, "Inspect stack heights")
        expect(page.get_by_role("cell", name=re.compile(r"^Row 1, column 1 ·"))).to_be_visible()
        heights, choices = collect(page)
        assert len(heights) == 16 and len(choices) == 5, (heights, choices, page.locator("body").aria_snapshot())
        matching = [number for number, cells in choices.items() if cells == trace(heights, direction)]
        assert len(matching) == 1, (direction, heights, choices, matching)
        correct = matching[0]
        if index == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(button(page, "View 3D model")).to_be_visible()
            assert collect(page) == (heights, choices)
            press(page, "View 3D model")
            expect(semantic_text(page, "Model rotation · 180 degrees")).to_be_visible()
            capture(page, button(page, "Rotate model"), "preview-perspective-match-recovered-en", evidence)
            wrong = next(number for number in choices if number != correct)
            focus_with_tab(page, option(page, "Option", wrong))
            page.keyboard.press("Enter")
            expect(option(page, "Your choice", wrong)).to_be_visible()
            capture(page, button(page, "Next round"), "preview-perspective-match-review-en", evidence)
        else:
            click_choice(page, "Option", correct)
        expect(option(page, "Correct view", correct)).to_be_visible()
        press(page, "Next round" if index < 10 else "See results")
    assert directions == {"front", "right", "top", "back", "left"}, directions
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-perspective-match-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    for direction in ["front", "top"]:
        press(page, "Xem độ cao của các chồng khối")
        expect(page.get_by_role("cell", name=re.compile(r"^Hàng 1, cột 1 ·"))).to_be_visible()
        heights, choices = collect(page, vietnamese=True)
        assert len(heights) == 4 and len(choices) == 3, page.locator("body").aria_snapshot()
        matching = [number for number, cells in choices.items() if cells == trace(heights, direction)]
        assert len(matching) == 1, choices
        press(page, "Xem mô hình 3D")
        expect(button(page, "Xem độ cao của các chồng khối")).to_be_enabled()
        click_choice(page, "Phương án", matching[0])
        expect(option(page, "Hình chiếu đúng", matching[0])).to_be_visible()
        if direction == "front":
            press(page, "Vòng tiếp theo")
    capture(page, button(page, "Kết thúc luyện tập"), "preview-perspective-match-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 980}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=SPA07",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: ten rendered projections, all five directions, "
                      "90/100 after one deliberate keyboard miss, and exact camera and inspection recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-spatial-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-perspective-match")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPA07", title="Perspective Match", slug="perspective-match")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

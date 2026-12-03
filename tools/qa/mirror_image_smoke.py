"""Independently reflect the displayed spatial patterns and check their painted marks."""

import argparse
import functools
import io
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from PIL import Image
from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page


def positions(label):
    return {(int(row), int(column)): mark for mark, row, column in re.findall(r"(circle|square|diamond) at row (\d+), column (\d+)", label)}


def transform(axis, marks):
    def coordinate(row, column):
        match axis:
            case "vertical":
                return row, 7 - column
            case "horizontal":
                return 7 - row, column
            case "top left to bottom right":
                return column, row
            case "top right to bottom left":
                return 7 - column, 7 - row
        raise AssertionError(axis)

    return {coordinate(row, column): mark for (row, column), mark in marks.items()}


def rendered_marks(page, reference, marks):
    bounds = page.get_by_role("img", name=reference, exact=True).bounding_box()
    assert bounds and bounds["width"] >= 144 and bounds["height"] >= 144, bounds
    image = Image.open(io.BytesIO(page.screenshot())).convert("RGB")
    # The reference grid has a 144 px canvas and a 2 px inset on each side.
    unit = 140 / 6
    x = bounds["x"] + (bounds["width"] - 140) / 2
    y = bounds["y"] + (bounds["height"] - 140) / 2
    grouped = {}
    for (row, column), mark in marks.items():
        pixel = image.getpixel((round(x + (column - .5) * unit), round(y + (row - .5) * unit)))
        grouped.setdefault(mark, set()).add(pixel)
    assert all(len(colors) == 1 for colors in grouped.values()), grouped
    assert len(set.union(*grouped.values())) == 3, grouped


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    axes = set()
    for round_number in range(1, 11):
        expect(semantic_text(page, f"Round {round_number} of 10")).to_be_visible()
        snapshot = page.locator("body").aria_snapshot()
        axis = re.search(r"Mirror line · ([^\n\"]+)", snapshot)[1]
        reference_match = re.search(
            r"Reference pattern · (?:circle|square|diamond) at row \d+, column \d+"
            r"(?: · (?:circle|square|diamond) at row \d+, column \d+){5}", snapshot,
        )
        assert reference_match, snapshot
        reference = reference_match[0]
        choices = re.findall(r'button "(Option (\d+) · [^"\n]+)"', snapshot)
        marks = positions(reference)
        assert len(marks) == 6 and len(choices) == 5, snapshot
        axes.add(axis)
        rendered_marks(page, reference, marks)
        exact = transform(axis, marks)
        solution, = [(label, index) for label, index in choices if positions(label) == exact]
        if round_number == 1:
            wrong, wrong_index = next((label, index) for label, index in choices if positions(label) != exact and positions(label).keys() == exact.keys())
            focus_with_tab(page, button(page, wrong))
            page.keyboard.press("Enter")
            review = wrong.replace(f"Option {wrong_index}", f"Your choice {wrong_index}", 1)
            expect(button(page, review)).to_be_visible()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(button(page, review)).to_be_disabled()
            capture(page, button(page, "Next round"), "preview-mirror-image-recovered-en", evidence)
        else:
            press(page, solution[0])
        correct = solution[0].replace(f"Option {solution[1]}", f"Correct reflection {solution[1]}", 1)
        expect(button(page, correct)).to_be_visible()
        press(page, "Next round" if round_number < 10 else "See results")
    assert len(axes) == 4
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-mirror-image-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    snap = page.locator("body").aria_snapshot()
    assert "Đường đối xứng · dọc" in snap and "hình tròn ở hàng 1, cột 1" in snap
    choices = re.findall(r'button "(Phương án \d+ · [^"\n]+)"', snap)
    label, = [choice for choice in choices if all(mark in choice for mark in [
        "hình tròn ở hàng 1, cột 4", "hình vuông ở hàng 2, cột 3", "hình thoi ở hàng 4, cột 4",
    ])]
    press(page, label)
    expect(button(page, "Vòng tiếp theo")).to_be_visible()
    assert "hình tròn · hàng 1, cột 1 sang hàng 1, cột 4" in page.locator("body").aria_snapshot()
    capture(page, button(page, "Vòng tiếp theo"), "preview-mirror-image-practice-vi-dark", evidence)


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
                    page, external, errors = start_page(browser, url, viewport=viewport, locale=locale, color_scheme=scheme, entry="?game=SPA03")
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: ten independently reflected patterns across four axes, painted mark centers, 90/100, keyboard and exact grade recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-spatial-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-mirror-image")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPA03", title="Mirror Image", slug="mirror-image")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

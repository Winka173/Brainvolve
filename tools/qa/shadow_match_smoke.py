"""Verify the rendered shadow choices by intersecting rays with the displayed towers."""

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


def axis_times(coordinate, edge, slope):
    if slope == 0:
        return (float("-inf"), float("inf")) if edge <= coordinate <= edge + 1 else None
    limits = [(coordinate - edge) / slope, (coordinate - edge - 1) / slope]
    return min(limits), max(limits)


def trace(heights, direction, origin, rows, columns):
    east, south = (value / 2 for value in direction)
    result = set()
    for row in range(1, rows + 1):
        for column in range(1, columns + 1):
            x = (column - origin[1]) / 2 + 0.25
            y = (row - origin[0]) / 2 + 0.25
            for (r, c), height in heights.items():
                if not height:
                    continue
                x_times = axis_times(x, c - 1, east)
                y_times = axis_times(y, r - 1, south)
                if x_times and y_times and max(0, x_times[0], y_times[0]) <= min(height, x_times[1], y_times[1]):
                    result.add((row, column))
                    break
    return result


def option(page, label, index):
    return page.get_by_role("button", name=re.compile(rf"^{label} {index} · "))


def collect(page, count, vietnamese=False):
    snapshot = page.locator("body").aria_snapshot()
    if vietnamese:
        shift = r"ngang (-?\d+), dọc (-?\d+)"
        frame = r"Viền đế bắt đầu ở hàng (\d+), cột (\d+)"
        tower = r'Hàng (\d+), cột (\d+) · độ cao (\d+)'
        strip = r"hàng (\d+), cột (\d+) đến (\d+)"
        prefix = "Phương án"
    else:
        shift = r"horizontal (-?\d+), vertical (-?\d+)"
        frame = r"The outlined base starts at row (\d+), column (\d+)"
        tower = r'Row (\d+), column (\d+) · height (\d+)'
        strip = r"row (\d+), columns (\d+) to (\d+)"
        prefix = "Option"
    direction = tuple(map(int, re.search(shift, snapshot).groups()))
    origin = tuple(map(int, re.search(frame, snapshot).groups()))
    heights = {(int(r), int(c)): int(h) for r, c, h in re.findall(rf'cell "{tower}"', snapshot)}
    choices = {}
    for index in range(1, count + 1):
        label = option(page, prefix, index).aria_snapshot()
        choices[index] = {
            (int(r), c)
            for r, first, last in re.findall(strip, label)
            for c in range(int(first), int(last) + 1)
        }
    assert heights and all(choices.values()), snapshot
    return heights, direction, origin, choices


def correct_index(heights, direction, origin, choices):
    all_cells = set().union(*choices.values())
    rows = max(r for r, _ in all_cells)
    columns = max(c for _, c in all_cells)
    shadow = trace(heights, direction, origin, rows, columns)
    matches = [index for index, cells in choices.items() if cells == shadow]
    assert len(matches) == 1, (heights, direction, origin, len(shadow), matches)
    return matches[0]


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
        press(page, "Inspect stack heights")
        expect(page.get_by_role("cell", name=re.compile(r"^Row 1, column 1 ·"))).to_be_visible()
        heights, direction, origin, choices = collect(page, 5)
        assert len(heights) == 16
        directions.add(direction)
        correct = correct_index(heights, direction, origin, choices)
        if index == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(button(page, "View 3D model")).to_be_visible()
            assert collect(page, 5) == (heights, direction, origin, choices)
            capture(page, button(page, "View 3D model"), "preview-shadow-match-recovered-en", evidence)
            press(page, "View 3D model")
            expect(button(page, "Inspect stack heights")).to_be_visible()
            capture(page, button(page, "Inspect stack heights"), "preview-shadow-match-model-en", evidence)
            wrong = next(number for number in choices if number != correct)
            focus_with_tab(page, option(page, "Option", wrong))
            page.keyboard.press("Enter")
            expect(option(page, "Your choice", wrong)).to_be_visible()
        else:
            click_choice(page, "Option", correct)
        expect(option(page, "Correct shadow", correct)).to_be_visible()
        press(page, "Next round" if index < 10 else "See results")
    assert len(directions) == 7, directions
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-shadow-match-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Xem độ cao của các chồng khối")
    expect(page.get_by_role("cell", name=re.compile(r"^Hàng 1, cột 1 ·"))).to_be_visible()
    heights, direction, origin, choices = collect(page, 3, vietnamese=True)
    assert len(heights) == 4 and direction == (1, 1)
    correct = correct_index(heights, direction, origin, choices)
    click_choice(page, "Phương án", correct)
    expect(option(page, "Bóng đúng", correct)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-shadow-match-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=SPA09",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 10 independent rendered shadows in seven directions, "
                      "90/100 after one deliberate keyboard miss, and exact inspection recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-spatial-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-shadow-match")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPA09", title="Shadow Match", slug="shadow-match")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

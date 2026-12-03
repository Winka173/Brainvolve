"""Solve rendered tower clues with a rational linear system."""

import argparse
import functools
import math
import re
import threading
from fractions import Fraction
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page


CELL = re.compile(r"Row (\d+), column (\d+) · (−?\d+|Blank)")
TILE = re.compile(r'button "(Tile (\d+) · (−?\d+))"')


def shown(value):
    return str(value).replace("-", "−")


def amount(value):
    return int(value.replace("−", "-"))


def solve(page):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    cells = {(int(row), int(col)): value for row, col, value in CELL.findall(snapshot)}
    assert len(cells) == 15, snapshot
    coefficients = {}
    clues = []
    blanks = []
    for (row, col), value in sorted(cells.items()):
        level = 5 - row
        vector = [math.comb(level, space - col) if 0 <= space - col <= level else 0 for space in range(1, 6)]
        coefficients[(row, col)] = vector
        if value == "Blank":
            blanks.append((row, col))
        else:
            clues.append(list(map(Fraction, [*vector, amount(value)])))
    assert len(blanks) == 8
    for col in range(5):
        pivot = next(i for i in range(col, len(clues)) if clues[i][col])
        clues[col], clues[pivot] = clues[pivot], clues[col]
        scale = clues[col][col]
        clues[col] = [value / scale for value in clues[col]]
        for i in range(len(clues)):
            if i != col and clues[i][col]:
                factor = clues[i][col]
                clues[i] = [a - factor * b for a, b in zip(clues[i], clues[col])]
    bottom = [clues[i][5] for i in range(5)]
    plan = []
    for row, col in blanks:
        value = sum(x * y for x, y in zip(coefficients[(row, col)], bottom))
        assert value.denominator == 1
        plan.append((row, col, int(value)))
    tokens = [(label, amount(value)) for label, _, value in TILE.findall(snapshot)]
    assert len(tokens) == 11, snapshot
    return plan, tokens


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        plan, tokens = solve(page)
        required = {value for _, _, value in plan}
        for slot, (row, col, correct) in enumerate(plan):
            first = index == 1 and slot == 0
            if first:
                label, value = next(token for token in tokens if token[1] not in required)
                focus_with_tab(page, button(page, label))
                page.keyboard.press("Enter")
                placed = f"Row {row}, column {col} · {shown(value)}"
                expect(button(page, placed)).to_be_visible()
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(button(page, placed)).to_be_enabled()
                capture(page, button(page, "Check tower"), "preview-number-tower-recovered-en", evidence)
                correction = f"Row {row}, column {col} · you placed {shown(value)}. Correct value · {shown(correct)}."
            else:
                label, value = next(token for token in tokens if token[1] == correct)
                press(page, label)
            tokens.remove((label, value))
            expect(button(page, f"Row {row}, column {col} · {shown(value)}")).to_be_visible()
        press(page, "Check tower")
        if index == 1:
            expect(semantic_text(page, correction)).to_be_visible()
            capture(page, button(page, "Next round"), "preview-number-tower-correction-en", evidence)
        else:
            expect(semantic_text(page, "All cells are correct.")).to_be_visible()
        press(page, "Next round" if index < 6 else "See results")
    expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
    expect(semantic_text(page, "Exact towers · 5/6. Correct cells · 47/48.")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-number-tower-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Thẻ 3 · 9")
    press(page, "Thẻ 2 · 11")
    press(page, "Kiểm tra tháp")
    expect(semantic_text(page, "Hàng 3, cột 2 · bạn đặt 11. Giá trị đúng · 5.")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-number-tower-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 990}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MAT12",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: six independent tower solutions, 47/48 cells and 83/100, exact partial recovery, keyboard and Vietnamese correction.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-number-tower")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT12", title="Number Tower", slug="number-tower")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

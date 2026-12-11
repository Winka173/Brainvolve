"""Solve each rendered clue list by brute force and place the shapes through the grid."""

import argparse
import functools
import itertools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page

CLUES = [
    (re.compile(r"^The (\w+) is in row (\d+)\.$"), lambda p, a, n, s: p[a][0] == int(n) - 1),
    (re.compile(r"^The (\w+) is in column (\d+)\.$"), lambda p, a, n, s: p[a][1] == int(n) - 1),
    (re.compile(r"^The (\w+) is in a corner\.$"), lambda p, a, s: p[a][0] in (0, s - 1) and p[a][1] in (0, s - 1)),
    (re.compile(r"^The (\w+) is directly left of the (\w+)\.$"),
     lambda p, a, b, s: p[a][0] == p[b][0] and p[b][1] - p[a][1] == 1),
    (re.compile(r"^The (\w+) is directly above the (\w+)\.$"),
     lambda p, a, b, s: p[a][1] == p[b][1] and p[b][0] - p[a][0] == 1),
    (re.compile(r"^The (\w+) is in a column left of the (\w+)\.$"), lambda p, a, b, s: p[a][1] < p[b][1]),
    (re.compile(r"^The (\w+) is in a row above the (\w+)\.$"), lambda p, a, b, s: p[a][0] < p[b][0]),
    (re.compile(r"^The (\w+) shares a side with the (\w+)\.$"),
     lambda p, a, b, s: abs(p[a][0] - p[b][0]) + abs(p[a][1] - p[b][1]) == 1),
]


def read(page):
    clues = []
    for index in itertools.count(1):
        line = page.get_by_text(re.compile(rf"^{index}\. ")).and_(page.locator("flt-semantics span"))
        if not line.count():
            break
        text = line.inner_text().split(". ", 1)[1]
        for pattern, check in CLUES:
            match = pattern.match(text)
            if match:
                clues.append((check, match.groups()))
                break
        else:
            raise AssertionError(text)
    shapes = [re.sub(r" · placed$", "", c.get_attribute("aria-label") or c.inner_text())
              for c in page.get_by_role("checkbox").all()]
    size = int(len(page.get_by_role("button", name=re.compile(r"^Row \d+, column \d+: ")).all()) ** .5)
    return clues, shapes, size


def solve(clues, shapes, size):
    found = []
    for cells in itertools.permutations(range(size * size), len(shapes)):
        at = {shape: divmod(cell, size) for shape, cell in zip(shapes, cells)}
        if all(check(at, *args, size) for check, args in clues):
            found.append(cells)
    assert len(found) == 1, (clues, found[:3])
    return found[0]


def cell_name(cell, size, content):
    return f"Row {cell // size + 1}, column {cell % size + 1}: {content}"


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        clues, shapes, size = read(page)
        cells = list(solve(clues, shapes, size))
        if index == 1:
            cells[0], cells[1] = cells[1], cells[0]
        for order, (shape, cell) in enumerate(zip(shapes, cells)):
            name = cell_name(cell, size, "empty")
            if index == 2 and order == 0:
                focus_with_tab(page, button(page, name))
                page.keyboard.press("Enter")
            else:
                press(page, name)
            expect(button(page, cell_name(cell, size, shape))).to_have_count(1)
            if index == 1 and order == 1:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                for placed in range(2):
                    expect(button(page, cell_name(cells[placed], size, shapes[placed]))).to_have_count(1)
                capture(page, button(page, "Check arrangement"), "preview-spatial-grid-recovered-en", evidence)
        press(page, "Check arrangement")
        heading = "The arrangement breaks a clue" if index == 1 else "Every shape is in place"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 1:
            expect(page.get_by_text(re.compile(r"^Solution: ")).and_(page.locator("flt-semantics span"))).to_be_visible()
            capture(page, button(page, "Next round"), "preview-spatial-grid-review-en", evidence)
        press(page, "Next round" if index < 6 else "See results")
    expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-spatial-grid-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Hàng 1, cột 1: trống")
    press(page, "Hàng 1, cột 2: trống")
    press(page, "Kiểm tra")
    expect(page.get_by_role("heading", name="Mọi hình đã đúng chỗ", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-spatial-grid-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1100}, "light", english),
                    ("vi-VN", {"width": 393, "height": 900}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=SPA13",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: six rendered clue lists each had exactly one brute-force "
                      "arrangement, 83/100 after one deliberate swap, keyboard placement and exact partial recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-spatial-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-spatial-grid")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPA13", title="Spatial Grid", slug="spatial-grid")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

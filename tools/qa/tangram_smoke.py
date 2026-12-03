"""Solve the rendered Tangram by exact geometric cover and submit through the UI."""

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


FORMS = {
    "large triangle": [(0, 0), (4, 0), (0, 4)],
    "medium triangle": [(0, 0), (4, 0), (2, 2)],
    "small triangle": [(0, 0), (2, 0), (0, 2)],
    "square": [(0, 0), (2, 0), (2, 2), (0, 2)],
    "parallelogram": [(0, 0), (2, 0), (4, 2), (2, 2)],
}
EN_PARTS = ["top", "right", "bottom", "left"]
VI_PARTS = ["phía trên", "bên phải", "phía dưới", "bên trái"]


def polygon(kind, turns, flipped):
    vertices = []
    for x, y in FORMS[kind]:
        if flipped:
            x = -x
        for _ in range(turns):
            x, y = -y, x
        vertices.append((x, y))
    left = min(x for x, _ in vertices)
    top = min(y for _, y in vertices)
    return [(x - left, y - top) for x, y in vertices]


def covers(points, x, y):
    inside = False
    for (x1, y1), (x2, y2) in zip(points, points[1:] + points[:1]):
        if (y1 > y) != (y2 > y) and x < x1 + (x2 - x1) * (y - y1) / (y2 - y1):
            inside = not inside
    return inside


def transform_options(kind, size, target):
    options = {}
    for turned in range(4):
        for flipped in [False, True] if kind == "parallelogram" else [False]:
            points = polygon(kind, turned, flipped)
            height = max(y for x, y in points)
            width = max(x for x, y in points)
            tiles = [
                (r, c, side) for r in range(height) for c in range(width)
                for side, (dx, dy) in enumerate(((.5, 1 / 6), (5 / 6, .5), (.5, 5 / 6), (1 / 6, .5)))
                if covers(points, c + dx, r + dy)
            ]
            for row in range(1, size + 2 - height):
                for column in range(1, size + 2 - width):
                    filled = frozenset((row + dr, column + dc, side) for dr, dc, side in tiles)
                    if filled <= target:
                        options.setdefault(filled, (row, column, turned, flipped))
    return list(options.items())


def solve(kinds, size, target):
    by_kind = {kind: transform_options(kind, size, target) for kind in set(kinds)}

    @functools.cache
    def place(index, uncovered):
        if index == len(kinds):
            return [] if not uncovered else None
        for filled, orientation in by_kind[kinds[index]]:
            if filled <= uncovered:
                rest = place(index + 1, uncovered - filled)
                if rest is not None:
                    return [orientation, *rest]
        return None

    return place(0, frozenset(target))


def read_grid(page, pattern, parts, full, outside):
    cells = {}
    filled = set()
    view = page.locator("body").aria_snapshot()
    for label, row, column, detail in re.findall(pattern, view):
        r, c = int(row), int(column)
        cells[(r, c)] = label
        if detail == outside:
            continue
        if detail == full:
            filled.update((r, c, side) for side in range(4))
        else:
            filled.update((r, c, parts.index(part)) for part in detail.split(", "))
    return cells, filled


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    rotations = 0
    for round_number in range(1, 6):
        expect(semantic_text(page, f"Round {round_number} of 5")).to_be_visible()
        cells, target = read_grid(page, r'button "(Row (\d+), column (\d+) · ([^"\n]+))"', EN_PARTS, "full square", "outside")
        assert len(cells) == 81 and len(target) == 128
        kinds = [kind for _, kind in re.findall(r'button "Piece (\d+) · ([^·]+?) · available"', page.locator("body").aria_snapshot())]
        assert len(kinds) == 7
        solution = solve(kinds, 9, target)
        assert solution, (kinds, target)
        for index, (row, column, turns, flipped) in enumerate(solution[:1] if round_number == 1 else solution):
            if round_number == 1:
                focus_with_tab(page, button(page, cells[(1, 2)]))
                page.keyboard.press("Enter")
                press(page, cells[(9, 9)])
                expect(semantic_text(page, "Row 9, column 9 · outside the silhouette or overlapping")).to_be_visible()
            for _ in range(turns):
                press(page, "Turn 90 degrees")
                rotations += 1
            if flipped:
                press(page, "Flip piece")
            press(page, cells[(row, column)])
            expect(semantic_text(page, f"Row {row}, column {column} · fits")).to_be_visible()
            if round_number == 1:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(semantic_text(page, f"Row {row}, column {column} · fits")).to_be_visible()
                capture(page, button(page, "Place piece"), "preview-tangram-recovered-en", evidence)
            press(page, "Place piece")
            expect(semantic_text(page, f"Pieces placed · {index + 1}/7")).to_be_visible()
        press(page, "Check silhouette")
        result = "Part of the silhouette is uncovered" if round_number == 1 else "Silhouette completed"
        expect(page.get_by_role("heading", name=result, exact=True)).to_be_visible()
        if round_number == 1:
            expect(page.get_by_role("heading", name="One valid assembly", exact=True)).to_be_visible()
            capture(page, button(page, "Next round"), "preview-tangram-review-en", evidence)
        press(page, "Next round" if round_number < 5 else "See results")
    assert rotations > 0
    expect(semantic_text(page, "In-app score: 85/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-tangram-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    cells, target = read_grid(page, r'button "(Hàng (\d+), cột (\d+) · ([^"\n]+))"', VI_PARTS, "toàn bộ ô vuông", "ngoài hình")
    kinds = ["square", "small triangle", "small triangle"]
    solution = solve(kinds, 5, target)
    for row, col, rotations, _ in solution:
        for _ in range(rotations):
            press(page, "Xoay 90 độ")
        press(page, cells[(row, col)])
        press(page, "Đặt mảnh")
    press(page, "Kiểm tra hình")
    expect(page.get_by_role("heading", name="Đã phủ kín hình", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-tangram-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=SPA05",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: five independently solved silhouettes, exact 85/100 after partial coverage, rejected placement, recovered orientation and bilingual assembly.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-spatial-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-tangram")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPA05", title="Tangram", slug="tangram")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

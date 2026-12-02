"""Solve the rendered domino mosaic and recompute all score components."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


CELL = re.compile(r"\b([A-D][1-4]) · (Target [0-5]|No target) · (Empty|Pips [0-5])")
EDGE = re.compile(r"\b([A-D][1-4]) and ([A-D][1-4]) require (equal|different) pips")
TILE = re.compile(r'checkbox "Tile ([1-8]) · ([0-5]) and ([0-5])"')


def board(page):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    cells = {cell: (target, current) for cell, target, current in CELL.findall(snapshot)}
    edges = [(first, second, rule == "equal") for first, second, rule in EDGE.findall(snapshot)]
    tiles = {int(tile): (int(a), int(b)) for tile, a, b in TILE.findall(snapshot)}
    assert len(cells) == 16 and len(edges) == 24 and len(tiles) in [0, 8], snapshot
    return cells, edges, tiles


def solve(cells, edges, tiles):
    available = sorted(cells)
    targets = {
        cell: int(target[-1]) for cell, (target, _) in cells.items() if target != "No target"
    }
    neighbors = {cell: [] for cell in cells}
    for a, b, equal in edges:
        neighbors[a].append((b, equal))
        neighbors[b].append((a, equal))
    placed = {}

    def allowed(cell, value):
        return targets.get(cell, value) == value and all(
            (placed[other] == value) == equal for other, equal in neighbors[cell] if other in placed
        )

    def search(unused):
        if not unused:
            return []
        first = next(cell for cell in available if cell not in placed)
        for second, _ in neighbors[first]:
            if second in placed:
                continue
            equivalents = set()
            for tile in sorted(unused):
                natural = tiles[tile]
                for flip in [False, True] if natural[0] != natural[1] else [False]:
                    pair = natural[::-1] if flip else natural
                    if pair in equivalents or not allowed(first, pair[0]):
                        continue
                    equivalents.add(pair)
                    placed[first] = pair[0]
                    if allowed(second, pair[1]):
                        placed[second] = pair[1]
                        trail = search(unused - {tile})
                        if trail is not None:
                            return [(tile, first, second, flip), *trail]
                        del placed[second]
                    del placed[first]
        return None

    answer = search(set(tiles))
    assert answer, cells
    return answer


def expected_values(recipe, tiles):
    grid = {}
    for tile, first, second, flip in recipe:
        a, b = tiles[tile]
        grid[first], grid[second] = (b, a) if flip else (a, b)
    return grid


def count(values, cells, edges):
    anchors = {
        cell: int(target[-1]) for cell, (target, _) in cells.items() if target != "No target"
    }
    return sum(values[cell] == target for cell, target in anchors.items()) + sum(
        (values[a] == values[b]) == equal for a, b, equal in edges
    )


def select_tile(page, label):
    control = page.get_by_role("checkbox", name=label, exact=True)
    expect(control).to_be_visible()
    expect(control).to_be_enabled()
    control.scroll_into_view_if_needed()
    bounds = control.bounding_box()
    assert bounds, label
    page.mouse.click(bounds["x"] + bounds["width"] / 2, bounds["y"] + bounds["height"] / 2)
    expect(control).to_be_checked()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    aggregate = 0
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        cells, edges, tiles = board(page)
        recipe = solve(cells, edges, tiles)
        if index == 1:
            expect(button(page, "Check board")).to_be_disabled()
            capture(page, button(page, "Check board"), "preview-domino-logic-board-en", evidence)
            altered = None
            for position, (tile, first, second, flip) in enumerate(recipe):
                if tiles[tile][0] == tiles[tile][1]:
                    continue
                if flip:
                    first, second = second, first
                candidate = [(tile, first, second, True), *recipe[:position], *recipe[position + 1:]]
                if count(expected_values(candidate, tiles), cells, edges) < 28:
                    altered = candidate
                    break
            assert altered, (cells, recipe)
            recipe = altered
        for placed, (tile, first, second, flip) in enumerate(recipe, 1):
            a, b = tiles[tile]
            label = f"Tile {tile} · {a} and {b}"
            select_tile(page, label)
            if flip:
                press(page, "Flip domino")
                a, b = b, a
            expect(semantic_text(page, f"Place {a} first and {b} second.")).to_be_visible()
            press(page, f"{first} · {cells[first][0]} · Empty")
            prompt = f"First half on {first}. Place {b} in a touching empty square."
            expect(semantic_text(page, prompt)).to_be_visible()
            if index == 1 and placed == 1:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(semantic_text(page, prompt)).to_be_visible()
                expect(page.get_by_role("checkbox", name=label, exact=True)).to_be_checked()
                assert board(page)[0][first][1] == f"Pips {a}"
                capture(page, button(page, f"{second} · {cells[second][0]} · Empty"), "preview-domino-logic-recovered-en", evidence)
            press(page, f"{second} · {cells[second][0]} · Empty")
            expect(semantic_text(page, f"{placed}/8 tiles placed")).to_be_visible()
        press(page, "Check board")
        values = expected_values(recipe, tiles)
        matched = count(values, cells, edges)
        aggregate += matched
        expect(semantic_text(page, f"{matched}/28 clues satisfied")).to_be_visible()
        graded, _, _ = board(page)
        assert {cell: int(current[-1]) for cell, (_, current) in graded.items()} == values
        if index == 1:
            assert matched < 28
            capture(page, button(page, "Next round"), "preview-domino-logic-graded-en", evidence)
        press(page, "Next round" if index < 6 else "See results")
    score = (100 * aggregate + 84) // 168
    expect(semantic_text(page, f"In-app score: {score}/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-domino-logic-result-en", evidence)
    return f"{aggregate}/168 clues at {score}/100"


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    for index, (tile, first, second) in enumerate([
        ("Quân 1 · 0 và 2", "C1 · Không có đích · Trống", "C2 · Đích 2 · Trống"),
        ("Quân 2 · 1 và 0", "A1 · Đích 1 · Trống", "B1 · Không có đích · Trống"),
        ("Quân 3 · 2 và 1", "B2 · Không có đích · Trống", "A2 · Đích 1 · Trống"),
    ], 1):
        select_tile(page, tile)
        press(page, first)
        press(page, second)
        expect(semantic_text(page, f"Đã đặt {index}/3 quân")).to_be_visible()
    press(page, "Kiểm tra bàn")
    expect(semantic_text(page, "Khớp 10/10 manh mối")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-domino-logic-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                summary = None
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 1160}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=LOG18",
                    )
                    summary = run(page, evidence) or summary
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: {summary}, six independent mosaics, exact orientation recovery and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-domino-logic")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG18", title="Domino Logic", slug="domino-logic")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

"""Verify every valid rendered precedence order is eligible for full credit."""

import argparse
import functools
import itertools
import math
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


ITEM = r"Meteorite|Fossil|Seashell|Amber|Compass|Lens"
CLUE = re.compile(fr"({ITEM}) must come before ({ITEM})\.")
POSITION = re.compile(fr"Position (\d+) · ({ITEM})")


def read_board(page):
    view = page.locator("body").aria_snapshot()
    clues = tuple(CLUE.findall(view))
    ordered = sorted(POSITION.findall(view), key=lambda pair: int(pair[0]))
    assert clues and len(ordered) == 6, view
    return clues, tuple(item for _, item in ordered)


def matches(clues, order):
    return sum(order.index(before) < order.index(after) for before, after in clues)


def valid_orders(clues, order):
    solutions = [candidate for candidate in itertools.permutations(sorted(order))
                 if matches(clues, candidate) == len(clues)]
    assert 2 <= len(solutions) <= 14, (clues, solutions)
    return solutions


def move_into(page, order, target, evidence=None):
    order = list(order)
    for slot, item in enumerate(target):
        while order[slot] != item:
            previous = order.index(item)
            press(page, f"Move {item} up")
            order[previous], order[previous - 1] = order[previous - 1], order[previous]
            expect(page.get_by_role("heading", name=f"Position {previous} · {item}", exact=True)).to_be_visible()
            if evidence is not None:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                assert read_board(page)[1] == tuple(order)
                capture(page, button(page, "Check order"), "preview-order-puzzle-recovered-en", evidence)
                evidence = None
    assert read_board(page)[1] == tuple(target)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    total = correct = 0
    first_clues = None
    first_solution = None
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        expect(page.get_by_role("heading", name="Reorder the exhibits")).to_be_visible()
        clues, original = read_board(page)
        solutions = valid_orders(clues, original)
        assert matches(clues, original) < len(clues)
        if index == 1:
            first_clues, first_solution = clues, solutions[-1]
            capture(page, button(page, "Check order"), "preview-order-puzzle-board-en", evidence)
        target = original if index == 2 else solutions[-1]
        move_into(page, original, target, evidence=evidence if index == 1 else None)
        round_hits = matches(clues, target)
        correct += round_hits
        total += len(clues)
        press(page, "Check order")
        expect(page.get_by_role("heading", name=f"{round_hits} of {len(clues)} clues satisfied")).to_be_visible()
        if index == 2:
            assert "Violated · " in page.locator("body").aria_snapshot()
        press(page, "Next round" if index < 6 else "See results")
    expected = math.floor(100 * correct / total + .5)
    expect(semantic_text(page, f"In-app score: {expected}/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-order-puzzle-result-en", evidence)
    return first_clues, first_solution, correct, total, expected


def alternate(page, first_clues, previous):
    choose(page, "Advanced")
    press(page, "Start session")
    expect(page.get_by_role("heading", name="Reorder the exhibits")).to_be_visible()
    clues, order = read_board(page)
    assert clues == first_clues
    target = next(solution for solution in valid_orders(clues, order) if solution != previous)
    move_into(page, order, target)
    press(page, "Check order")
    expect(page.get_by_role("heading", name=f"{len(clues)} of {len(clues)} clues satisfied")).to_be_visible()


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Đưa Vỏ sò xuống")
    expect(page.get_by_role("heading", name="Vị trí 2 · Vỏ sò", exact=True)).to_be_visible()
    press(page, "Đưa Vỏ sò xuống")
    expect(page.get_by_role("heading", name="Vị trí 3 · Vỏ sò", exact=True)).to_be_visible()
    press(page, "Kiểm tra thứ tự")
    expect(page.get_by_role("heading", name="Thỏa 3/3 manh mối")).to_be_visible()
    expect(semantic_text(page, "Thứ tự của bạn thỏa mọi manh mối.")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-order-puzzle-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                standard, external, errors = start_page(
                    browser, url, viewport={"width": 1170, "height": 1150},
                    locale="en-US", entry="?game=LOG10",
                )
                clues, first, correct, total, expected = english(standard, evidence)
                assert not external and not errors, (external, errors)
                independent, external, errors = start_page(
                    browser, url, viewport={"width": 1170, "height": 1150},
                    locale="en-US", entry="?game=LOG10",
                )
                alternate(independent, clues, first)
                assert not external and not errors, (external, errors)
                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark", entry="?game=LOG10",
                )
                vietnamese(narrow, evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: {correct}/{total} clues at {expected}/100, two accepted orders, exact move recovery and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-order-puzzle")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG10", title="Order Puzzle", slug="order-puzzle")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

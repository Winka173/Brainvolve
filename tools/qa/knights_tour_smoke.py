"""Find tours from rendered board semantics and verify keyboard play and recovery."""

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


CELL = re.compile(r'\b([A-F][1-6]) · (Blocked|Open|Legal move|Knight here · visit \d+|Visited · step \d+)')


def read_board(page):
    view = " ".join(page.locator("body").aria_snapshot().split())
    cells = dict(CELL.findall(view))
    assert len(cells) == 36, view
    return cells


def tour(cells):
    start = next(square for square, state in cells.items() if state == "Knight here · visit 1")
    free = {square for square, state in cells.items() if state != "Blocked"}
    adjacency = {}
    for square in free:
        x, y = map(ord, square)
        adjacency[square] = {
            other for other in free
            if abs(x - ord(other[0])) * abs(y - ord(other[1])) == 2
        }
    impossible = set()

    def extend(current, remaining):
        if not remaining:
            return [current]
        state = (current, remaining)
        if state in impossible:
            return None
        legal = adjacency[current] & remaining
        for candidate in sorted(legal, key=lambda cell: (len(adjacency[cell] & remaining), cell)):
            tail = extend(candidate, remaining - {candidate})
            if tail is not None:
                return [current, *tail]
        impossible.add(state)
        return None

    path = extend(start, frozenset(free - {start}))
    assert path and len(path) == len(free) == 32, cells
    return path


def expect_visited(page, count, total):
    expect(semantic_text(page, f"Visited {count}/{total} squares")).to_be_visible()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 6):
        expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
        cells = read_board(page)
        path = tour(cells)
        if index == 1:
            capture(page, button(page, f"{path[1]} · Legal move"), "preview-knights-tour-board-en", evidence)
            target = button(page, f"{path[1]} · Legal move")
            focus_with_tab(page, target)
            page.keyboard.press("Enter")
            expect_visited(page, 2, 32)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect_visited(page, 2, 32)
            recovered = read_board(page)
            assert recovered[path[0]] == "Visited · step 1"
            assert recovered[path[1]] == "Knight here · visit 2"
            assert recovered[path[2]] == "Legal move"
            assert {name for name, state in cells.items() if state == "Blocked"} == {
                name for name, state in recovered.items() if state == "Blocked"
            }
            capture(page, button(page, "Undo last move"), "preview-knights-tour-recovered-en", evidence)
            press(page, "Undo last move")
            expect_visited(page, 1, 32)
            expect(semantic_text(page, "Moves taken · 1. Uninterrupted route · 31")).to_be_visible()
        for step, square in enumerate(path[1:], 2):
            press(page, f"{square} · Legal move")
            expect_visited(page, step, 32)
        score = 97 if index == 1 else 100
        expect(page.get_by_role("heading", name=f"Tour completed · {score}/100", exact=True)).to_be_visible()
        if index == 1:
            capture(page, button(page, "Next round"), "preview-knights-tour-graded-en", evidence)
        press(page, "Next round" if index < 5 else "See results")
    expect(semantic_text(page, "In-app score: 99/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-knights-tour-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    expect(button(page, "D3 · Nước hợp lệ")).to_be_visible()
    press(page, "D3 · Nước hợp lệ")
    expect(semantic_text(page, "Đã ghé 2/16 ô")).to_be_visible()
    capture(page, button(page, "Hoàn tác nước cuối"), "preview-knights-tour-practice-vi-dark", evidence)
    press(page, "Hoàn tác nước cuối")
    expect(semantic_text(page, "Đã ghé 1/16 ô")).to_be_visible()
    expect(semantic_text(page, "Đã đi 1 nước · Đường đi liền mạch 15 nước")).to_be_visible()


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 1100}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=LOG17",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: solved five rendered 32-square tours, exercised keyboard activation and restored the numbered trail, 99/100.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-knights-tour")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG17", title="Knight’s Tour", slug="knights-tour")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

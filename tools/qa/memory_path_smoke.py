"""Read the rendered route, verify replay mechanics and check the Android edition lock."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


STEP = re.compile(r"^Step (\d+) · Row (\d+), column (\d+)$")
BLOCK = re.compile(r"^Blocked · Row (\d+), column (\d+)$")


def coordinate(cell):
    return f"Row {cell[0]}, column {cell[1]}"


def distance(a, b):
    return abs(a[0] - b[0]) + abs(a[1] - b[1])


def read_route(page, count):
    cue = semantic_text(page, STEP)
    expect(cue).to_have_count(count)
    numbered = [tuple(map(int, STEP.fullmatch(label).groups())) for label in cue.all_text_contents()]
    assert sorted(index for index, _, _ in numbered) == list(range(1, count + 1))
    return [(row, col) for _, row, col in sorted(numbered)]


def alternate(expected, blocked):
    cells = [(row, col) for row in range(1, 5) for col in range(1, 5) if (row, col) not in blocked]

    def search(prefix):
        if len(prefix) == len(expected):
            return prefix if prefix != expected else None
        options = [cell for cell in cells if cell not in prefix and distance(cell, prefix[-1]) == 1]
        for cell in sorted(options, key=lambda cell: cell != expected[len(prefix)]):
            completion = search([*prefix, cell])
            if completion is not None:
                return completion
        return None

    return search(expected[:1])


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                entry = "?game=MEM09"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US", entry=entry,
                )
                press(page, "Start session")
                score_hits = 0
                for index in range(1, 5):
                    expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
                    expected = read_route(page, 5)
                    assert len(set(expected)) == 5 and all(
                        distance(a, b) == 1 for a, b in zip(expected, expected[1:])
                    )
                    blocks = semantic_text(page, BLOCK)
                    expect(blocks).to_have_count(2)
                    blocked = {tuple(map(int, BLOCK.fullmatch(label).groups())) for label in blocks.all_text_contents()}
                    assert not blocked.intersection(expected)
                    chosen = alternate(expected, blocked) if index == 1 else expected
                    assert chosen is not None
                    if index == 1:
                        capture(page, page.get_by_role("heading", name="Study the route"),
                                "preview-memory-path-study-en", evidence)
                    expect(semantic_text(page, "0 of 4 steps entered")).to_be_visible(timeout=10000)
                    expect(button(page, STEP)).to_have_count(1)
                    illegal = next((row, col) for row in range(1, 5) for col in range(1, 5)
                                   if (row, col) not in blocked and distance(chosen[0], (row, col)) > 1)
                    expect(button(page, coordinate(illegal))).to_be_disabled()
                    expect(button(page, "Check route")).to_be_disabled()
                    for position, cell in enumerate(chosen[1:], start=1):
                        press(page, coordinate(cell))
                        expect(semantic_text(page, f"{position} of 4 steps entered")).to_be_visible()
                        if index == 1 and position == 1:
                            page.reload(wait_until="domcontentloaded")
                            enable_semantics(page)
                            press(page, "Resume")
                            expect(semantic_text(page, "1 of 4 steps entered")).to_be_visible()
                            expect(button(page, f"Step 2 · {coordinate(cell)}")).to_be_visible()
                            capture(page, button(page, "Undo last step"), "preview-memory-path-recovered-en", evidence)
                            press(page, "Undo last step")
                            expect(semantic_text(page, "0 of 4 steps entered")).to_be_visible()
                            press(page, coordinate(cell))
                    press(page, "Check route")
                    hits = sum(a == b for a, b in zip(expected[1:], chosen[1:]))
                    score_hits += hits
                    expect(page.get_by_role("heading", name=f"{hits} of 4 steps correct", exact=True)).to_be_visible()
                    assert read_route(page, 5) == expected
                    press(page, "Next round" if index < 4 else "See results")
                score = (200 * score_hits + 16) // 32
                expect(semantic_text(page, f"In-app score: {score}/100")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "preview-memory-path-result-en", evidence)
                assert not external and not errors, (external, errors)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark", entry=entry,
                )
                press(narrow, "Thử một lượt tập")
                expect(semantic_text(narrow, "Bước 2 · Hàng 1, cột 2")).to_be_visible()
                capture(narrow, narrow.get_by_role("heading", name="Quan sát đường đi"),
                        "preview-memory-path-practice-vi-dark", evidence)
                expect(semantic_text(narrow, "Đã đi 0/4 bước")).to_be_visible(timeout=10000)
                for label in ["Hàng 1, cột 2", "Hàng 2, cột 2", "Hàng 3, cột 2", "Hàng 3, cột 3"]:
                    press(narrow, label)
                press(narrow, "Kiểm tra đường đi")
                expect(narrow.get_by_role("heading", name="Đúng 4/4 bước", exact=True)).to_be_visible()
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}, debug preview: {score_hits}/16 at {score}/100, exact partial route recovered, undo and Vietnamese practice verified.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-memory-path")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM09", title="Memory Path", slug="memory-path")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

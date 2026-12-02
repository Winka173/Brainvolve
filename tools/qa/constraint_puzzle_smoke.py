"""Solve rendered ordering constraints and exercise persistent tile swaps."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


CLAUSES = (
    (r"([A-F]) comes before ([A-F])\.", lambda a, b: a < b),
    (r"([A-F]) is immediately before ([A-F])\.", lambda a, b: a + 1 == b),
    (r"([A-F]) is next to ([A-F])\.", lambda a, b: abs(a - b) == 1),
    (r"([A-F]) and ([A-F]) have at least one tile between them\.", lambda a, b: abs(a - b) >= 2),
    (r"([A-F]) is somewhere between ([A-F]) and ([A-F])\.", lambda a, b, c: (b - a) * (c - a) < 0),
)
CLUE = re.compile("|".join(fr"(?P<op{index}>{pattern})" for index, (pattern, _) in enumerate(CLAUSES)))


def solve(page):
    snapshot = page.locator("body").aria_snapshot()
    parsed = []
    for sentence in CLUE.finditer(snapshot):
        index = int(sentence.lastgroup.removeprefix("op"))
        pattern, verify = CLAUSES[index]
        parsed.append((verify, re.fullmatch(pattern, sentence.group()).groups()))
    assert len(parsed) >= 3, snapshot
    solutions = [order for order in itertools.permutations("ABCDEF")
                 if all(verify(*(order.index(item) for item in args)) for verify, args in parsed)]
    assert len(solutions) == 1, snapshot
    return solutions[0]


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        expect(semantic_text(page, "0 of 6 tiles placed")).to_be_visible()
        check = button(page, "Check arrangement")
        expect(check).to_be_disabled()
        solution = solve(page)
        if index == 1:
            capture(page, page.get_by_role("heading", name="Arrange the tiles"),
                    "preview-constraint-puzzle-board-en", evidence)
        for slot, tile in enumerate(solution, start=1):
            choose(page, f"Tile {tile}")
            press(page, f"Slot {slot} · empty")
            expect(button(page, f"Slot {slot} · {tile}")).to_be_visible()
        if index == 1:
            first, second = solution[:2]
            choose(page, f"Tile {first}")
            press(page, f"Slot 2 · {second}")
            moved = button(page, f"Slot 2 · {first}")
            expect(moved).to_be_visible()
            expect(button(page, f"Slot 1 · {second}")).to_be_visible()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(moved).to_be_visible()
            expect(button(page, f"Slot 1 · {second}")).to_be_visible()
            assert solve(page) == solution
            capture(page, moved, "preview-constraint-puzzle-recovered-en", evidence)
        press(page, "Check arrangement")
        grade = f"{4 if index == 1 else 6} of 6 tiles correctly placed"
        expect(page.get_by_role("heading", name=grade, exact=True)).to_be_visible()
        if index == 1:
            assert "Violated ·" in page.locator("body").aria_snapshot()
        press(page, "Next round" if index < 6 else "See results")
    expect(semantic_text(page, "In-app score: 94/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-constraint-puzzle-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    for slot, tile in enumerate("ABCD", start=1):
        choose(page, f"Thẻ {tile}")
        press(page, f"Vị trí {slot} · trống")
    press(page, "Kiểm tra cách xếp")
    expect(page.get_by_role("heading", name="Đặt đúng 2/4 thẻ")).to_be_visible()
    review = page.locator("body").aria_snapshot()
    assert "Sai điều kiện · B đứng ngay trước A." in review, review
    capture(page, button(page, "Kết thúc luyện tập"), "preview-constraint-puzzle-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1180, "height": 1000}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=LOG07",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 34/36 at 94/100, unique rendered solution, durable swap and Vietnamese constraint feedback.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-constraint-puzzle")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG07", title="Constraint Puzzle", slug="constraint-puzzle")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

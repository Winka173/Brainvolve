"""Build circuits from rendered truth tables and verify every graded row."""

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


ROW = re.compile(r"A ([01]), B ([01]), C ([01]) · Target ([01])")
GRADE = re.compile(ROW.pattern + r" · Output ([01]) · (Match|Mismatch)")
OPERATIONS = {
    "AND": (0, 0, 0, 1),
    "OR": (0, 1, 1, 1),
    "XOR": (0, 1, 1, 0),
}
INPUTS = (0b10101010, 0b11001100, 0b11110000)


def table(page):
    view = page.locator("body").aria_snapshot()
    rows = ROW.findall(view)
    assert len(rows) == 8, view
    target = 0
    for a, b, c, value in rows:
        row = int(a) + 2 * int(b) + 4 * int(c)
        target |= int(value) << row
    return target


def candidates(signals):
    for first, left in enumerate(signals):
        yield (~left & 255), ("NOT", first, None)
        for second, right in enumerate(signals[:first + 1]):
            for name, truth_table in OPERATIONS.items():
                value = sum(
                    truth_table[2 * ((left >> row) & 1) + ((right >> row) & 1)] << row
                    for row in range(8)
                )
                yield value, (name, first, second)


def shortest(target):
    frontier = [(INPUTS, ())]
    seen = {frozenset(INPUTS)}
    for depth in range(1, 5):
        next_frontier = []
        for signals, recipe in frontier:
            for value, gate in candidates(signals):
                if value == target:
                    return (*recipe, gate)
                key = frozenset((*signals, value))
                if depth < 4 and key not in seen:
                    seen.add(key)
                    next_frontier.append(((*signals, value), (*recipe, gate)))
        frontier = next_frontier
    raise AssertionError(f"No circuit for table mask {target}")


def signal(index):
    return "ABC"[index] if index < 3 else f"G{index - 2}"


def wire(page, recipe):
    for index, (name, first, second) in enumerate(recipe, 1):
        press(page, f"Add {name}")
        press(page, signal(first))
        if second is not None:
            expect(semantic_text(page, f"Choose the second signal for {name}. First signal · {signal(first)}")).to_be_visible()
            press(page, signal(second))
        inputs = signal(first) if second is None else f"{signal(first)}, {signal(second)}"
        expect(semantic_text(page, f"G{index} = {name}({inputs})")).to_be_visible()
    press(page, "Connect output")
    press(page, f"G{len(recipe)}")


def grade(page, target, actual):
    press(page, "Check circuit")
    matches = 8 - (target ^ actual).bit_count()
    expect(semantic_text(page, f"{matches}/8 rows match")).to_be_visible()
    view = page.locator("body").aria_snapshot()
    rows = GRADE.findall(view)
    assert len(rows) == 8, view
    for a, b, c, desired, actual_bit, state in rows:
        row = int(a) + 2 * int(b) + 4 * int(c)
        assert int(desired) == (target >> row) & 1
        assert int(actual_bit) == (actual >> row) & 1
        assert state == ("Match" if desired == actual_bit else "Mismatch")
    return matches


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    total = 0
    for index in range(1, 9):
        expect(semantic_text(page, f"Round {index} of 8")).to_be_visible()
        target = table(page)
        recipe = shortest(target)
        assert len(recipe) == 4, (target, recipe)
        if index == 1:
            expect(button(page, "Check circuit")).to_be_disabled()
            capture(page, button(page, "Add AND"), "preview-logic-gates-board-en", evidence)
            press(page, "Add AND")
            press(page, "A")
            second_signal = "Choose the second signal for AND. First signal · A"
            expect(semantic_text(page, second_signal)).to_be_visible()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(semantic_text(page, second_signal)).to_be_visible()
            assert table(page) == target
            capture(page, button(page, "B"), "preview-logic-gates-recovered-en", evidence)
            press(page, "B")
            press(page, "Connect output")
            press(page, "G1")
            total += grade(page, target, INPUTS[0] & INPUTS[1])
            capture(page, button(page, "Next round"), "preview-logic-gates-graded-en", evidence)
        else:
            wire(page, recipe)
            total += grade(page, target, target)
        press(page, "Next round" if index < 8 else "See results")
    score = (100 * total + 32) // 64
    expect(semantic_text(page, f"In-app score: {score}/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-logic-gates-result-en", evidence)
    return f"{total}/64 rows at {score}/100"


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    for label in ["Thêm VÀ", "B", "A", "Thêm KHÔNG", "G1", "Nối đầu ra", "G2", "Kiểm tra mạch"]:
        press(page, label)
    expect(semantic_text(page, "Khớp 4/4 hàng")).to_be_visible()
    view = page.locator("body").aria_snapshot()
    assert "A 1, B 1 · Đích 0 · Đầu ra 0 · Khớp" in view, view
    capture(page, button(page, "Kết thúc luyện tập"), "preview-logic-gates-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                grade_summary = None
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 1150}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=LOG13",
                    )
                    grade_summary = run(page, evidence) or grade_summary
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: {grade_summary}, minimum four-gate solutions, recovered pending wire and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-logic-gates")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG13", title="Logic Gates", slug="logic-gates")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

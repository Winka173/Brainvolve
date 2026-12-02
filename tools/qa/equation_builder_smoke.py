"""Independently solve the displayed token pools using exact fractions."""

import argparse
import functools
import itertools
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


TILE = re.compile(r'button "(Tile (\d+) · (\d+|Add|Subtract|Multiply|Divide))"')


def load(page):
    rendered = page.locator("body").aria_snapshot()
    tokens = [(name, int(value) if value.isdigit() else value) for name, _, value in TILE.findall(rendered)]
    assert len(tokens) == 10, rendered
    return tokens


def evaluate(expression):
    terms = [Fraction(expression[0][1])]
    for i in range(1, len(expression), 2):
        operation, number = expression[i][1], Fraction(expression[i + 1][1])
        if operation == "Add":
            terms.append(number)
        elif operation == "Subtract":
            terms.append(-number)
        elif operation == "Multiply":
            terms[-1] *= number
        else:
            terms[-1] /= number
    return sum(terms)


def candidates(tokens):
    numbers = [item for item in tokens if isinstance(item[1], int)]
    operators = [item for item in tokens if isinstance(item[1], str)]
    unequal, equal = None, None
    for numeric in itertools.permutations(numbers):
        for arithmetic in itertools.permutations(operators):
            left = [numeric[0], arithmetic[0], numeric[1], arithmetic[1], numeric[2]]
            right = [numeric[3], arithmetic[2], numeric[4], arithmetic[3], numeric[5]]
            a, b = evaluate(left), evaluate(right)
            if a == b and equal is None:
                equal = (left + right, a, b)
            elif a != b and unequal is None:
                unequal = (left + right, a, b)
            if unequal and equal:
                return unequal, equal
    raise AssertionError(tokens)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for round_no in range(1, 7):
        expect(semantic_text(page, f"Round {round_no} of 6")).to_be_visible()
        tokens = load(page)
        wrong, right = candidates(tokens)
        arrangement, a, b = wrong if round_no == 1 else right
        for slot, (title, value) in enumerate(arrangement, 1):
            if round_no == slot == 1:
                focus_with_tab(page, button(page, title))
                page.keyboard.press("Enter")
                expect(button(page, f"Slot 1 · Number · {value}")).to_be_enabled()
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(button(page, f"Slot 1 · Number · {value}")).to_be_enabled()
                expect(semantic_text(page, "Choose an operator for the active slot.")).to_be_visible()
                expect(button(page, "Check equation")).to_be_disabled()
                page.mouse.move(10, 60)
                capture(page, button(page, "Check equation"), "preview-equation-builder-recovered-en", evidence)
            else:
                press(page, title)
            kind = "Number" if isinstance(value, int) else "Operator"
            expect(button(page, f"Slot {slot} · {kind} · {value}")).to_be_visible()
        press(page, "Check equation")
        expect(semantic_text(page, f"Left value · {a}. Right value · {b}.")).to_be_visible()
        if round_no == 1:
            assert a != b
            example = re.search(r"One valid equation is ([\d +×÷−]+) = ([\d +×÷−]+)\.", page.locator("body").aria_snapshot())
            assert example and all(item.strip() for item in example.groups())
            symbols = {"+": "Add", "−": "Subtract", "×": "Multiply", "÷": "Divide"}
            left, right = [
                [(None, int(token) if token.isdigit() else symbols[token]) for token in side.split()]
                for side in example.groups()
            ]
            assert evaluate(left) == evaluate(right)
            capture(page, button(page, "Next round"), "preview-equation-builder-review-en", evidence)
        else:
            assert a == b
        press(page, "Next round" if round_no < 6 else "See results")
    expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-equation-builder-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    for label in ("Thẻ 4 · 2", "Thẻ 2 · Cộng", "Thẻ 1 · 5", "Thẻ 3 · 8", "Thẻ 5 · Trừ", "Thẻ 6 · 1"):
        press(page, label)
    press(page, "Kiểm tra phương trình")
    expect(semantic_text(page, "Vế trái · 7. Vế phải · 7.")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-equation-builder-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=MAT06",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: six independently solved token pools, exact fractions, 83/100, keyboard, recovered slots and alternate bilingual solution.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-equation-builder")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT06", title="Equation Builder", slug="equation-builder")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

"""Evaluate expressions taken from the rendered screen and check grade recovery."""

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


ASSIGNMENT = re.compile(
    r"\bA = (True|False) B = (True|False) C = (True|False) "
    r"D = (True|False) E = (True|False) ((?:NOT )?\([A-Z ()]+\))(?=\n)"
)
TOKEN = re.compile(r"\(|\)|\b(?:AND|OR|XOR|IMPLIES|NOT|[A-E])\b")
TRUTH_TABLE = {
    "AND": (0, 0, 0, 1),
    "OR": (0, 1, 1, 1),
    "XOR": (0, 1, 1, 0),
    "IMPLIES": (1, 1, 0, 1),
}


def evaluate(expression, values):
    tokens = iter(TOKEN.findall(expression))

    def term():
        token = next(tokens)
        if token == "NOT":
            return 1 - term()
        if token != "(":
            return values[token]
        left = term()
        operator = next(tokens)
        right = term()
        assert next(tokens) == ")"
        return TRUTH_TABLE[operator][2 * left + right]

    result = term()
    assert next(tokens, None) is None, expression
    return result


def solve(page):
    view = page.locator("body").aria_snapshot()
    board = ASSIGNMENT.search(view)
    assert board, view
    *assignments, expression = board.groups()
    values = {key: label == "True" for key, label in zip("ABCDE", assignments)}
    return expression, values, evaluate(expression, values)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    outcomes = []
    for index in range(1, 11):
        expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
        expression, values, result = solve(page)
        outcomes.append(result)
        expected = str(bool(result))
        picked = str(not bool(result)) if index == 1 else expected
        if index == 1:
            capture(page, button(page, expected), "preview-boolean-challenge-board-en", evidence)
        press(page, picked)
        feedback = page.get_by_role("heading", name=f"Correct result · {expected}", exact=True)
        expect(feedback).to_be_visible()
        view = page.locator("body").aria_snapshot()
        assert f"{expression} = {expected}" in view, view
        if index == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(feedback).to_be_visible()
            assert solve(page) == (expression, values, result)
            assert f"You chose · {picked}" in page.locator("body").aria_snapshot()
            capture(page, button(page, "Next round"), "preview-boolean-challenge-recovered-en", evidence)
        press(page, "Next round" if index < 10 else "See results")
    assert sum(outcomes) == 5, outcomes
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-boolean-challenge-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    view = page.locator("body").aria_snapshot()
    assert "(A VÀ KHÔNG B)" in view and "A = Đúng" in view and "B = Sai" in view, view
    press(page, "Sai")
    expect(page.get_by_role("heading", name="Kết quả đúng · Đúng", exact=True)).to_be_visible()
    review = page.locator("body").aria_snapshot()
    assert "KHÔNG B = Đúng" in review, review
    capture(page, button(page, "Kết thúc luyện tập"), "preview-boolean-challenge-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 1040}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=LOG12",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 9/10 at 90/100, balanced rendered truth values, exact review recovery and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-boolean-challenge")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG12", title="Boolean Challenge", slug="boolean-challenge")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

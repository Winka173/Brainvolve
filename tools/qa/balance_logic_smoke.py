"""Independently solve the rendered pans and verify the recovered grade."""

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


SCALE = re.compile(r"Left · ([^.]+)\. Right · ([^.]+)\.")
TARGET = re.compile(r"^How much does ([A-D]) weigh\?$")
UNITS = re.compile(r"^([0-9]+) units?$")


def pan(term):
    expressions = []
    for piece in term.split(" + "):
        calibrated = UNITS.fullmatch(piece)
        if calibrated:
            expressions.append((None, int(calibrated[1])))
        else:
            symbol = re.fullmatch(r"(?:(\d+) × )?([A-D])", piece)
            assert symbol, piece
            expressions.append((symbol[2], int(symbol[1] or 1)))
    return expressions


def weight(terms, solution):
    return sum(count if symbol is None else count * solution[symbol] for symbol, count in terms)


def solve(page):
    view = page.locator("body").aria_snapshot()
    pairs = SCALE.findall(view)
    assert len(pairs) == 4, view
    pans = [(pan(left), pan(right)) for left, right in pairs]
    solutions = []
    for values in itertools.product(range(1, 10), repeat=4):
        assignment = dict(zip("ABCD", values))
        if all(weight(left, assignment) == weight(right, assignment) for left, right in pans):
            solutions.append(assignment)
    assert len(solutions) == 1, (view, solutions)
    return solutions[0]


def unit_label(value):
    return f"{value} unit" if value == 1 else f"{value} units"


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 9):
        expect(semantic_text(page, f"Round {index} of 8")).to_be_visible()
        question = page.get_by_role("heading", name=TARGET)
        expect(question).to_be_visible()
        target = TARGET.fullmatch(question.inner_text().strip())[1]
        options = page.get_by_role("button", name=UNITS)
        expect(options).to_have_count(5)
        solution = solve(page)
        answer = unit_label(solution[target])
        expect(button(page, answer)).to_be_enabled()
        choices = [node.get_attribute("aria-label") or node.inner_text().strip() for node in options.all()]
        assert len(set(choices)) == 5 and answer in choices
        if index == 1:
            capture(page, button(page, answer), "preview-balance-logic-board-en", evidence)
        picked = next(label for label in choices if label != answer) if index == 1 else answer
        press(page, picked)
        feedback = page.get_by_role("heading", name=f"{target} weighs {answer}", exact=True)
        expect(feedback).to_be_visible()
        if index == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(feedback).to_be_visible()
            assert solve(page) == solution
            assert f"You chose · {picked}" in page.locator("body").aria_snapshot()
            capture(page, button(page, "Next round"), "preview-balance-logic-recovered-en", evidence)
        press(page, "Next round" if index < 8 else "See results")
    expect(semantic_text(page, "In-app score: 88/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-balance-logic-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "4 đơn vị")
    expect(page.get_by_role("heading", name="B nặng 5 đơn vị", exact=True)).to_be_visible()
    review = page.locator("body").aria_snapshot()
    assert "Mỗi bên nặng 5 đơn vị." in review, review
    capture(page, button(page, "Kết thúc luyện tập"), "preview-balance-logic-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=LOG09",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 7/8 at 88/100, unique weight solution from rendered pans, exact review recovery and Vietnamese feedback.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-balance-logic")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG09", title="Balance Logic", slug="balance-logic")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

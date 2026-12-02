"""Find the unique missing operand in each rendered equation."""

import argparse
import ast
import functools
import operator
import re
import threading
from fractions import Fraction
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


OPERATORS = {ast.Add: operator.add, ast.Sub: operator.sub, ast.Mult: operator.mul, ast.Div: operator.truediv}


def evaluate(tree, value):
    if isinstance(tree, ast.Expression):
        return evaluate(tree.body, value)
    if isinstance(tree, ast.Constant) and type(tree.value) is int:
        return Fraction(tree.value)
    if isinstance(tree, ast.Name) and tree.id == "x":
        return Fraction(value)
    if isinstance(tree, ast.UnaryOp) and isinstance(tree.op, ast.USub):
        return -evaluate(tree.operand, value)
    if isinstance(tree, ast.BinOp) and type(tree.op) in OPERATORS:
        return OPERATORS[type(tree.op)](evaluate(tree.left, value), evaluate(tree.right, value))
    raise ValueError(ast.dump(tree))


def solve(page, span):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    exam = re.search(r"([0-9 ()+−×÷a-z]+?) equals (−?\d+)", snapshot)
    assert exam and exam[1].count("missing number") == 1, snapshot
    left = exam[1].strip().replace("missing number", "x").translate(str.maketrans("−×÷", "-*/"))
    tree = ast.parse(left, mode="eval")
    right = int(exam[2].replace("−", "-"))
    match = []
    for value in span:
        try:
            if evaluate(tree, value) == right:
                match.append(value)
        except ZeroDivisionError:
            pass
    assert len(match) == 1, (left, right, match)
    return left, right, match[0]


def display(value):
    return str(value).replace("-", "−")


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    negatives = 0
    for index in range(1, 13):
        expect(semantic_text(page, f"Round {index} of 12")).to_be_visible()
        formula = solve(page, range(-90, 91))
        answer = formula[2]
        negatives += answer < 0
        chosen = -99 if index == 1 else answer
        if index == 2 and chosen < 0:
            press(page, "Change sign")
            for digit in str(-chosen):
                press(page, digit)
        else:
            for key in str(chosen):
                page.keyboard.press(key)
        draft = page.get_by_role("group", name=f"Your number · {display(chosen)}", exact=True)
        expect(draft).to_be_visible()
        if index == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(draft).to_be_visible()
            assert solve(page, range(-90, 91)) == formula
            capture(page, button(page, "Check number"), "preview-missing-number-recovered-en", evidence)
            page.keyboard.press("Enter")
        else:
            press(page, "Check number")
        expect(semantic_text(page, f"Missing number · {display(answer)}")).to_be_visible()
        if index == 1:
            expect(semantic_text(page, "You entered −99.")).to_be_visible()
            capture(page, button(page, "Next round"), "preview-missing-number-review-en", evidence)
        press(page, "Next round" if index < 12 else "See results")
    assert negatives == 6
    expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-missing-number-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    for digit in ("7", "6"):
        press(page, digit)
        press(page, "Kiểm tra số")
        press(page, "Vòng tiếp theo")
    press(page, "Đổi dấu")
    press(page, "2")
    press(page, "Kiểm tra số")
    expect(semantic_text(page, "Số còn thiếu · −2")).to_be_visible()
    expect(semantic_text(page, "(6 + (−2)) × 3 = 12")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-missing-number-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 900}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MAT07",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 12 independent equation solutions, six negative operands, 92/100, rapid signed input, exact draft recovery and bilingual substitution.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-missing-number")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT07", title="Missing Number", slug="missing-number")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

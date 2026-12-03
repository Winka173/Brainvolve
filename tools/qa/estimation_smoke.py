"""Compare exact distances between the expression and all rendered estimates."""

import argparse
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
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page


OPERATIONS = {"+": operator.add, "−": operator.sub, "×": operator.mul, "÷": operator.truediv}


def exercise(page):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    expression = re.search(r"Estimate ([\d,]+) ([+−×÷]) ([\d,]+)", snapshot)
    options = re.findall(r'button "Estimate · ([\d,]+)"', snapshot)
    assert expression and len(set(options)) == 6, snapshot
    a, symbol, b = expression.groups()
    result = OPERATIONS[symbol](Fraction(a.replace(",", "")), Fraction(b.replace(",", "")))
    rank = sorted(options, key=lambda value: abs(result - int(value.replace(",", ""))))
    assert abs(result - int(rank[0].replace(",", ""))) < abs(result - int(rank[1].replace(",", "")))
    return symbol, result, rank


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    operators = set()
    for index in range(1, 11):
        expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
        symbol, result, options = exercise(page)
        operators.add(symbol)
        desired = options[0]
        choice = options[1] if index == 1 else desired
        if index == 1:
            focus_with_tab(page, button(page, f"Estimate · {choice}"))
            page.keyboard.press("Enter")
        else:
            press(page, f"Estimate · {choice}")
        expect(semantic_text(page, f"Closest estimate · {desired}")).to_be_visible()
        if result.denominator == 1:
            expect(semantic_text(page, f"Exact value · {result.numerator:,}")).to_be_visible()
        else:
            qualifier = "exactly" if 100 % result.denominator == 0 else "about"
            assert f"Exact value · {result.numerator}/{result.denominator} ({qualifier}" in page.locator("body").aria_snapshot()
        if index == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(button(page, f"Estimate · {choice} · Selected")).to_be_disabled()
            expect(button(page, f"Estimate · {desired} · Closest")).to_be_disabled()
            capture(page, button(page, "Next round"), "preview-estimation-recovered-en", evidence)
        if symbol == "÷":
            capture(page, button(page, "Next round" if index < 10 else "See results"), "preview-estimation-division-en", evidence)
        press(page, "Next round" if index < 10 else "See results")
    assert operators == set(OPERATIONS)
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-estimation-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Ước lượng · 800")
    expect(semantic_text(page, "Ước lượng gần nhất · 700")).to_be_visible()
    expect(semantic_text(page, "Giá trị chính xác · 712")).to_be_visible()
    capture(page, button(page, "Vòng tiếp theo"), "preview-estimation-practice-vi-dark", evidence)
    press(page, "Vòng tiếp theo")
    press(page, "Ước lượng · 4.200")
    expect(semantic_text(page, "Giá trị chính xác · 4.183")).to_be_visible()


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 980}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MAT11",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 10 independent closest estimates, all four operations, 90/100, exact rational division, keyboard recovery and Vietnamese grouping.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-estimation")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT11", title="Estimation", slug="estimation")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

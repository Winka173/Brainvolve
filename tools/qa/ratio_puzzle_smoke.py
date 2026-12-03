"""Verify ratio and metric conversion answers using only the rendered clues."""

import argparse
import functools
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


def rendered_text(page):
    return " ".join(page.locator("body").aria_snapshot().split())


def independently_solve(page):
    content = rendered_text(page)
    if "Complete the equivalent ratio" in content:
        a, b = map(int, re.search(r"Reference ratio · (\d+) to (\d+)", content).groups())
        c = int(re.search(r"New ratio · (\d+) to the missing value", content)[1])
        return "equivalent", [("Missing value", Fraction(b * c, a))]
    if "Split the total in this ratio" in content:
        a, b = map(int, re.search(r"Reference ratio · (\d+) to (\d+)", content).groups())
        total = int(re.search(r"Total · (\d+)", content)[1])
        return "split", [("First share", Fraction(total * a, a + b)), ("Second share", Fraction(total * b, a + b))]
    a, b = map(int, re.search(r"Map scale · (\d+) to (\d+)", content).groups())
    if "Convert the map length to real distance" in content:
        given = int(re.search(r"Map length · (\d+) cm", content)[1])
        return "distance", [("Real distance in meters", Fraction(given * b, a * 100))]
    given = int(re.search(r"Real distance · (\d+) m", content)[1])
    return "length", [("Map length in centimeters", Fraction(100 * given * a, b))]


def type_number(page, label, value):
    for key in value:
        page.keyboard.press(key)
    expect(button(page, f"{label} · {value}")).to_be_visible()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    forms = set()
    parts = 0
    fractional = 0
    for round_index in range(1, 9):
        expect(semantic_text(page, f"Round {round_index} of 8")).to_be_visible()
        form, answers = independently_solve(page)
        forms.add(form)
        entered = []
        for index, (label, expected) in enumerate(answers):
            parts += 1
            fractional += expected.denominator > 1
            press(page, f"{label} · empty")
            if round_index == 1 and index == 0:
                type_number(page, label, "15/")
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(button(page, f"{label} · 15/")).to_be_enabled()
                capture(page, button(page, f"{label} · 15/"), "preview-ratio-puzzle-recovered-en", evidence)
                press(page, f"{label} · 15/")
                page.keyboard.press("Delete")
                expect(button(page, f"{label} · empty")).to_be_visible()
                value = "1" if expected != 1 else "2"
            else:
                value = str(expected)
            type_number(page, label, value)
            entered.append((label, str(expected), value))
        press(page, "Check proportion")
        next_label = "Next round" if round_index < 8 else "See results"
        expect(button(page, next_label)).to_be_enabled()
        review = rendered_text(page)
        for label, expected, value in entered:
            assert f"{label} · exact answer {expected}. You entered {value}." in review, review
        if round_index == 1:
            capture(page, button(page, next_label), "preview-ratio-puzzle-review-en", evidence)
        press(page, next_label)
    assert forms == {"equivalent", "split", "distance", "length"} and fractional >= 4
    expect(semantic_text(page, "In-app score: 88/100")).to_be_visible()
    assert f"Correct entries · {parts - 1}/{parts}" in rendered_text(page)
    capture(page, button(page, "Set up a new session"), "preview-ratio-puzzle-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Giá trị còn thiếu · trống")
    type_number(page, "Giá trị còn thiếu", "30/4")
    press(page, "Kiểm tra tỉ lệ")
    expect(button(page, "Vòng tiếp theo")).to_be_enabled()
    assert "Giá trị còn thiếu · đáp án chính xác 15/2. Bạn nhập 30/4." in rendered_text(page)
    capture(page, button(page, "Vòng tiếp theo"), "preview-ratio-puzzle-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=MAT18",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: eight independently solved problems across all four forms, exact rational scoring at 88/100, recovered unfinished fraction and bilingual review.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-ratio-puzzle")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT18", title="Ratio Puzzle", slug="ratio-puzzle")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

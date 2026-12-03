"""Grade every rendered percentage exercise with independently rounded decimals."""

import argparse
import functools
import re
import threading
from decimal import Decimal, ROUND_HALF_UP
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


QUESTIONS = (
    ("portion", r"What is (\d+)% of (\d+)\?", lambda p, whole: whole * p / 100),
    ("increase", r"What is (\d+) after a (\d+)% increase\?", lambda a, p: a * (100 + p) / 100),
    ("decrease", r"What is (\d+) after a (\d+)% decrease\?", lambda a, p: a * (100 - p) / 100),
    ("rate", r"What percentage is (\d+) of (\d+)\?", lambda part, whole: part * 100 / whole),
    ("beforeIncrease", r"The value is (\d+) after a (\d+)% increase\. What was the original value\?", lambda a, p: a * 100 / (100 + p)),
    ("beforeDecrease", r"The value is (\d+) after a (\d+)% decrease\. What was the original value\?", lambda a, p: a * 100 / (100 - p)),
)


def shown(page):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    for name, pattern, calculate in QUESTIONS:
        line = re.search(pattern, snapshot)
        if line:
            raw = calculate(*(Decimal(n) for n in line.groups()))
            value = raw.quantize(Decimal(".01"), rounding=ROUND_HALF_UP)
            return name, line[0], raw, format(value, "f")
    raise AssertionError(snapshot)


def entered(page, value):
    return page.get_by_role("group", name=re.compile(rf"Your answer · {re.escape(value)}(?![0-9.])"))


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    seen = set()
    checked_midpoint = False
    for index in range(1, 13):
        expect(semantic_text(page, f"Round {index} of 12")).to_be_visible()
        form, title, raw, expected = shown(page)
        seen.add(form)
        suffix = "%" if form == "rate" else ""
        desired = str(int(Decimal(expected))) if expected.endswith(".00") else expected
        draft = "0.01" if index == 1 else desired
        for key in draft:
            page.keyboard.press(key)
        expect(entered(page, draft + suffix)).to_be_visible()
        if index == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            assert shown(page)[1] == title
            expect(entered(page, draft + suffix)).to_be_visible()
            capture(page, button(page, "Check answer"), "preview-percentage-challenge-recovered-en", evidence)
            page.keyboard.press("Enter")
        else:
            press(page, "Check answer")
        expect(semantic_text(page, f"Answer · {desired}{suffix}")).to_be_visible()
        if raw * 100 % 1 == Decimal(".5"):
            checked_midpoint = True
            capture(page, button(page, "Next round" if index < 12 else "See results"), "preview-percentage-challenge-midpoint-en", evidence)
        press(page, "Next round" if index < 12 else "See results")
    assert seen == {item[0] for item in QUESTIONS}
    assert checked_midpoint
    expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-percentage-challenge-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "1")
    press(page, "8")
    press(page, "Kiểm tra đáp án")
    press(page, "Vòng tiếp theo")
    press(page, "3")
    press(page, "Dấu thập phân")
    press(page, "1")
    press(page, "3")
    press(page, "Kiểm tra đáp án")
    expect(semantic_text(page, "Đáp án · 3,13%")).to_be_visible()
    expect(semantic_text(page, "1 ÷ 32 × 100 = 25/8")).to_be_visible()
    capture(page, button(page, "Vòng tiếp theo"), "preview-percentage-challenge-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 970}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MAT10",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 12 independently rounded exercises across six forms, 92/100, exact midpoint, rapid decimal draft recovery, and Vietnamese decimal comma.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-percentage-challenge")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT10", title="Percentage Challenge", slug="percentage-challenge")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

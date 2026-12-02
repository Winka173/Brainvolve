"""Use only the rendered operands to grade the quotient and remainder."""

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


def operands(page):
    snapshot = page.locator("body").aria_snapshot()
    expression = re.search(r"Divide (\d+) by (\d+)", snapshot)
    assert expression and int(expression[2]) > 0, snapshot
    return int(expression[1]), int(expression[2])


def enter(page, field, value, *, keyboard=False):
    for digit in str(value):
        if keyboard:
            page.keyboard.press(digit)
        else:
            press(page, digit)
    expect(button(page, f"{field} · {value}")).to_be_visible()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    remainders = 0
    zero_quotients = 0
    for index in range(1, 13):
        expect(semantic_text(page, f"Round {index} of 12")).to_be_visible()
        dividend, divisor = operands(page)
        q, r = divmod(dividend, divisor)
        remainders += r > 0
        zero_quotients += q == 0
        expect(button(page, "Check answer")).to_be_disabled()
        enter(page, "Quotient", q, keyboard=index == 1)
        expect(button(page, "Check answer")).to_be_disabled()
        if index == 1:
            page.keyboard.press("r")
            expect(button(page, "Remainder · Blank")).to_be_disabled()
            enter(page, "Remainder", r + 1, keyboard=True)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            assert operands(page) == (dividend, divisor)
            expect(button(page, f"Quotient · {q}")).to_be_enabled()
            expect(button(page, f"Remainder · {r + 1}")).to_be_disabled()
            capture(page, button(page, "Check answer"), "preview-division-master-draft-en", evidence)
            page.keyboard.press("Enter")
        else:
            press(page, "Remainder · Blank")
            enter(page, "Remainder", r)
            press(page, "Check answer")
        expect(semantic_text(page, f"Quotient · {q}. Remainder · {r}.")).to_be_visible()
        expect(semantic_text(page, f"{dividend} = {divisor} × {q} + {r}")).to_be_visible()
        if q == 0:
            capture(page, button(page, "Next round" if index < 12 else "See results"), "preview-division-master-zero-en", evidence)
        press(page, "Next round" if index < 12 else "See results")
    assert remainders == 8 and zero_quotients == 1
    expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
    expect(semantic_text(page, "Exact answers · 11/12. Quotients · 12/12. Skipped · 0. Remainders · 11/12.")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-division-master-result-en", evidence)
    press(page, "Set up a new session")
    choose(page, "Starter")
    press(page, "Start session")
    expect(semantic_text(page, "Round 1 of 8")).to_be_visible()
    dividend, divisor = operands(page)
    q, r = divmod(dividend, divisor)
    assert r == 0
    expect(button(page, "Remainder · Blank")).to_have_count(0)
    enter(page, "Quotient", q)
    press(page, "Check answer")
    expect(semantic_text(page, f"Quotient · {q}.")).to_be_visible()


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "6")
    press(page, "Kiểm tra đáp án")
    press(page, "Vòng tiếp theo")
    press(page, "6")
    press(page, "Số dư · Chưa nhập")
    press(page, "7")
    press(page, "Kiểm tra đáp án")
    expect(semantic_text(page, "Thương · 6. Số dư · 1.")).to_be_visible()
    expect(semantic_text(page, "Nhập 0 nếu chia hết. Số dư phải nhỏ hơn 7.")).to_be_visible()
    capture(page, button(page, "Vòng tiếp theo"), "preview-division-master-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 920}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MAT04",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 12 independent quotient-remainder pairs, zero quotient, ordinary division, 92/100, exact recovery of both drafts and bilingual feedback.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-division-master")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT04", title="Division Master", slug="division-master")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

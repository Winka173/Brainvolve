"""Apply each rendered step in order and check exact running totals."""

import argparse
import functools
import operator
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


STEPS = {
    "Add": ("+", operator.add),
    "Subtract": ("−", operator.sub),
    "Multiply by": ("×", operator.mul),
    "Divide by": ("÷", operator.floordiv),
}
CUE = re.compile(r'heading "(Add|Subtract|Multiply by|Divide by) (\d+)"')


def signed(value):
    return str(value).replace("-", "−")


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    negative = 0
    for index in range(1, 11):
        expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
        opener = page.get_by_role("heading", name=re.compile(r"^Start with −?\d+$"))
        expect(opener).to_be_visible()
        heading = opener.text_content() or opener.get_attribute("aria-label")
        current = int(re.search(r"−?\d+", heading)[0].replace("−", "-"))
        details = []
        for step in range(1, 6):
            press(page, "Next operation")
            expect(semantic_text(page, f"Step {step} of 5")).to_be_visible()
            snapshot = page.locator("body").aria_snapshot()
            matches = CUE.findall(snapshot)
            assert len(matches) == 1 and "Start with " not in snapshot, snapshot
            operation, amount = matches[0]
            symbol, calculation = STEPS[operation]
            amount = int(amount)
            if symbol == "÷":
                assert current % amount == 0
            value = calculation(current, amount)
            details.append(f"Step {step} · {signed(current)} {symbol} {amount} = {signed(value)}")
            current = value
            if index == 1 and step == 2:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(page.get_by_role("heading", name=f"{operation} {amount}", exact=True)).to_be_visible()
                assert "Start with " not in page.locator("body").aria_snapshot()
                capture(page, button(page, "Next operation"), "preview-mental-arithmetic-recovered-en", evidence)
        press(page, "Enter final answer")
        expect(page.get_by_role("heading", name="What is the final value?", exact=True)).to_be_visible()
        assert not CUE.search(page.locator("body").aria_snapshot())
        used = 0 if index == 1 else current
        negative += current < 0
        for key in str(used):
            page.keyboard.press(key)
        expect(page.get_by_role("group", name=re.compile(rf"Your answer · {signed(used)}(?!\d)"))).to_be_visible()
        press(page, "Check answer")
        expect(page.get_by_role("heading", name=f"Final value · {signed(current)}", exact=True)).to_be_visible()
        for detail in details:
            expect(semantic_text(page, detail)).to_be_visible()
        if index == 1:
            capture(page, button(page, "Next round"), "preview-mental-arithmetic-review-en", evidence)
        press(page, "Next round" if index < 10 else "See results")
    assert negative == 5
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-mental-arithmetic-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    for _ in range(3):
        press(page, "Phép tính tiếp theo")
    press(page, "Nhập đáp án cuối")
    press(page, "1")
    press(page, "8")
    press(page, "Kiểm tra đáp án")
    expect(semantic_text(page, "Bước 3 · 36 ÷ 2 = 18")).to_be_visible()
    capture(page, button(page, "Vòng tiếp theo"), "preview-mental-arithmetic-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 950}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MAT13",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 50 independently evaluated steps, 10 chains, five negative totals, 90/100, exact cue recovery and bilingual arithmetic review.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-mental-arithmetic")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT13", title="Mental Arithmetic", slug="mental-arithmetic")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

"""Grade fictional amounts from the rendered facts using exact cents."""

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


def text(page):
    return " ".join(page.locator("body").aria_snapshot().split())


def cents(content, name):
    number = re.search(rf"{name} · ([\d,]+\.\d\d) USD", content)[1]
    return int(Fraction(number.replace(",", "")) * 100)


def exact_answer(content):
    if "Remaining budget" in content:
        costs = [cents(content, label) for label in ["Transit", "Food", "Supplies"]]
        return "budget", Fraction(cents(content, "Budget") - sum(costs))
    if "Simple interest earned" in content:
        rate = int(re.search(r"Annual rate · (\d+)%", content)[1])
        months = int(re.search(r"Duration · (\d+) months", content)[1])
        return "interest", Fraction(cents(content, "Starting deposit") * rate * months, 1200)
    price = cents(content, "List price")
    rate = int(re.search(r"Discount · (\d+)%", content)[1])
    sale = Fraction(price) - Fraction(price * rate, 100)
    if "Price after discount and fee" in content:
        return "checkout", sale + cents(content, "Fixed delivery fee")
    assert "Final price after discount" in content, content
    return "discount", sale


def money(value, *, grouping=False):
    major, minor = divmod(value, 100)
    first = f"{major:,}" if grouping else str(major)
    return f"{first}.{minor:02}"


def draft(page, value, label="Amount entered"):
    return page.get_by_role("group", name=re.compile(rf"{label} · {re.escape(value)}(?!\d)"))


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    forms = set()
    midpoint = False
    for round_number in range(1, 11):
        expect(semantic_text(page, f"Round {round_number} of 10")).to_be_visible()
        form, exact = exact_answer(text(page))
        forms.add(form)
        rounded = int(exact + Fraction(1, 2))
        value = money(rounded) if round_number != 1 else "0.01" if rounded != 1 else "0.02"
        for key in value:
            page.keyboard.press(key)
        expect(draft(page, value)).to_be_visible()
        if round_number == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(draft(page, value)).to_be_visible()
            capture(page, button(page, "Check amount"), "preview-financial-math-recovered-en", evidence)
        press(page, "Check amount")
        expect(page.get_by_role("heading", name=f"Answer · {money(rounded, grouping=True)} USD", exact=True)).to_be_visible()
        assert f"Exact amount before rounding · {exact / 100} USD." in text(page), text(page)
        next_label = "Next round" if round_number < 10 else "See results"
        if not midpoint and exact.denominator == 2:
            midpoint = True
            capture(page, button(page, next_label), "preview-financial-math-midpoint-en", evidence)
        press(page, next_label)
    assert forms == {"discount", "budget", "interest", "checkout"} and midpoint
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-financial-math-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    assert "Giá niêm yết · 19,99 USD" in text(page)
    for key in "10,00":
        page.keyboard.press(key)
    expect(draft(page, "10,00", "Số tiền đã nhập")).to_be_visible()
    press(page, "Kiểm tra số tiền")
    expect(page.get_by_role("heading", name="Đáp án · 10,00 USD", exact=True)).to_be_visible()
    assert "Số tiền chính xác trước khi làm tròn · 1999/200 USD." in text(page)
    capture(page, button(page, "Vòng tiếp theo"), "preview-financial-math-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=MAT20",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: ten independently solved fictional USD calculations across four forms, 90/100, exact half-cent rounding, saved decimal draft and Vietnamese decimal comma.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-financial-math")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT20", title="Financial Math", slug="financial-math")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

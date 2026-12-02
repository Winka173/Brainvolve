"""Verify grouped digits, exact string entry and the Number Recall edition lock."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


DIGITS = re.compile(r"^Digits ([0-9, ]+)$")


def read_cue(page):
    cue = semantic_text(page, DIGITS)
    expect(cue).to_be_visible()
    chunks = [group.replace(" ", "") for group in DIGITS.fullmatch(cue.inner_text())[1].split(",")]
    assert len(chunks) == 2 and all(2 <= len(chunk) <= 3 for chunk in chunks)
    return "".join(chunks), " · ".join(chunks)


def enter(page, digits, button_label):
    field = page.get_by_role("textbox")
    expect(field).to_be_visible()
    field.focus()
    page.keyboard.insert_text(digits)
    expect(field).to_have_value(digits)
    press(page, button_label)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                entry = "?game=MEM05"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US", entry=entry,
                )
                press(page, "Start session")
                total = 0
                leading_zero = False
                for index in range(1, 6):
                    expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
                    digits, grouped = read_cue(page)
                    total += len(digits)
                    leading_zero |= digits.startswith("0")
                    expect(page.get_by_role("textbox")).to_have_count(0)
                    if index == 1:
                        capture(page, page.get_by_role("heading", name="Remember these digits"),
                                "preview-number-recall-exposure-en", evidence)
                    expect(page.get_by_role("textbox")).to_be_visible(timeout=9500)
                    expect(semantic_text(page, DIGITS)).to_have_count(0)
                    if index == 1:
                        page.reload(wait_until="domcontentloaded")
                        enable_semantics(page)
                        press(page, "Resume")
                        expect(semantic_text(page, DIGITS)).to_have_count(0)
                    expected = digits
                    if index == 1:
                        expected = digits[:-1] + str((int(digits[-1]) + 1) % 10)
                    enter(page, expected, "Check digits")
                    hits = len(digits) - (index == 1)
                    grade = f"{hits} of {len(digits)} digits correct"
                    expect(page.get_by_role("heading", name=grade, exact=True)).to_be_visible()
                    expect(semantic_text(page, f"Correct digits · {grouped}")).to_be_visible()
                    if index == 1:
                        page.reload(wait_until="domcontentloaded")
                        enable_semantics(page)
                        press(page, "Resume")
                        expect(page.get_by_role("heading", name=grade, exact=True)).to_be_visible()
                        expect(semantic_text(page, f"Correct digits · {grouped}")).to_be_visible()
                        capture(page, button(page, "Next round"), "preview-number-recall-recovered-en", evidence)
                    press(page, "Next round" if index < 5 else "See results")
                assert leading_zero
                score = (200 * (total - 1) + total) // (2 * total)
                expect(semantic_text(page, f"In-app score: {score}/100")).to_be_visible()
                expect(semantic_text(page, f"{total - 1} of {total} digits correct · 4 of 5 exact rounds")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "preview-number-recall-result-en", evidence)
                assert not external and not errors, (external, errors)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark", entry=entry,
                )
                press(narrow, "Thử một lượt tập")
                expect(semantic_text(narrow, "Các chữ số 0 4, 7 2")).to_be_visible()
                expect(narrow.get_by_role("textbox")).to_be_visible(timeout=10500)
                enter(narrow, "0472", "Kiểm tra chữ số")
                expect(semantic_text(narrow, "Dãy bạn nhập · 04 · 72")).to_be_visible()
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "preview-number-recall-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}, debug preview: preserved a leading zero, scored {total - 1}/{total} digits, resumed hidden and graded states and verified 0472 in Vietnamese.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-number-recall")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM05", title="Number Recall", slug="number-recall")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

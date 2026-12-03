"""Grade the rendered number and factor choices using an independent sieve."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page


def sieve(limit):
    values = set(range(2, limit + 1))
    for factor in range(2, limit + 1):
        if factor in values:
            values.difference_update(range(factor * factor, limit + 1, factor))
    return values


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    primes = sieve(241)
    seen = 0
    for stage in range(1, 9):
        expect(semantic_text(page, f"Round {stage} of 8")).to_be_visible()
        snapshot = page.locator("body").aria_snapshot()
        values = {int(value) for value in re.findall(r'button "Number (\d+)"', snapshot)}
        composite = int(re.search(r'heading "Find a factor of (\d+)"', snapshot)[1])
        options = [int(value) for value in re.findall(r'checkbox "Factor candidate (\d+)"', snapshot)]
        assert len(values) == 16 and len(options) == 6 and composite in values - primes, snapshot
        expected = sorted(values & primes)
        proved = [value for value in options if (composite // value) * value == composite]
        rejected = [value for value in options if value not in proved]
        seen += len(expected)
        if stage == 1:
            wrong_mark = min(values - primes)
            correct_mark = expected[0]
            missed = expected[-1]
            wrong_factor = rejected[0]
            focus_with_tab(page, button(page, f"Number {correct_mark}"))
            page.keyboard.press("Enter")
            press(page, f"Number {wrong_mark}")
            choose(page, f"Factor candidate {wrong_factor}")
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(page.get_by_role("checkbox", name=f"Factor candidate {wrong_factor}", exact=True)).to_be_checked()
            for value in (correct_mark, wrong_mark):
                expect(button(page, f"Number {value} · marked")).to_be_visible()
            capture(page, button(page, "Check board"), "preview-prime-hunter-recovered-en", evidence)
            for value in expected[1:-1]:
                press(page, f"Number {value}")
            press(page, "Check board")
            expect(button(page, "Next round")).to_be_enabled()
            review = " ".join(page.locator("body").aria_snapshot().split())
            assert f"Missed prime · {missed}" in review and f"Marked in error · {wrong_mark}" in review, review
            assert f"{composite} ÷ {wrong_factor} leaves remainder {composite % wrong_factor}" in review
            capture(page, button(page, "Next round"), "preview-prime-hunter-review-en", evidence)
        else:
            for value in expected:
                press(page, f"Number {value}")
            divisor = proved[-1]
            choose(page, f"Factor candidate {divisor}")
            press(page, "Check board")
            expect(page.get_by_role("heading", name=f"{composite} = {divisor} × {composite // divisor}", exact=True)).to_be_visible()
        press(page, "Next round" if stage < 8 else "See results")
    numerator, denominator = seen - 1 + 7, seen + 1 + 8
    score = (200 * numerator + denominator) // (2 * denominator)
    expect(semantic_text(page, f"In-app score: {score}/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-prime-hunter-result-en", evidence)
    return score, seen


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Số 1")
    press(page, "Số 2")
    choose(page, "Thử ước 7")
    press(page, "Kiểm tra bảng")
    expect(page.get_by_role("heading", name="21 = 7 × 3", exact=True)).to_be_visible()
    assert "Số 1 không phải số nguyên tố hay hợp số." in page.locator("body").aria_snapshot()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-prime-hunter-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(browser, url, viewport={"width": 1150, "height": 980}, locale="en-US", entry="?game=MAT16")
                score, seen = english(page, evidence)
                assert not external and not errors, (external, errors)
                page, external, errors = start_page(browser, url, viewport={"width": 393, "height": 824}, locale="vi-VN", color_scheme="dark", entry="?game=MAT16")
                vietnamese(page, evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 128 rendered numbers, {seen - 1}/{seen} primes, one extra mark, 7/8 factor proofs, {score}/100, keyboard and exact draft recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-prime-hunter")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT16", title="Prime Hunter", slug="prime-hunter")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

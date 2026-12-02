"""Solve the code from visible clues and verify duplicate-aware feedback."""

import argparse
from collections import Counter
import functools
import itertools
import math
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


ROW = re.compile(
    r'- group "Exact · (\d+) Misplaced · (\d+)":\n'
    r'\s*- heading "(Clue|Guess) (\d+) · ((?:[A-F] ){2,4}[A-F])"'
)


def score(guess, secret):
    exact = sum(a == b for a, b in zip(guess, secret))
    common = sum((Counter(guess) & Counter(secret)).values())
    return exact, common - exact


def rows(page):
    snapshot = page.locator("body").aria_snapshot()
    parsed = [(kind, int(index), guess.replace(" ", ""), (int(exact), int(misplaced)))
              for exact, misplaced, kind, index, guess in ROW.findall(snapshot)]
    assert parsed, snapshot
    return parsed


def add(page, code, start=0):
    for position, symbol in enumerate(code[start:], start=start + 1):
        press(page, f"Add {symbol}")
        draft = "Current guess · " + " ".join(code[:position])
        expect(page.get_by_text(draft, exact=False).first).to_be_visible()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    build = page.get_by_role("heading", name="Build a guess", exact=True)
    expect(build).to_be_visible()
    opening = rows(page)
    assert all(kind == "Clue" for kind, _, _, _ in opening)
    alphabet = "ABCDEF"
    legal = ["".join(code) for code in itertools.product(alphabet, repeat=5)]
    candidates = [code for code in legal
                  if all(score(guess, code) == feedback for _, _, guess, feedback in opening)]
    assert 2 <= len(candidates) <= 10, candidates
    probe = next(code for code in legal
                 if len(set(code)) == 1 and code not in candidates and
                 not any(code == guess for _, _, guess, _ in opening))
    capture(page, build, "preview-code-breaker-board-en", evidence)
    add(page, probe[:2])
    page.reload(wait_until="domcontentloaded")
    enable_semantics(page)
    press(page, "Resume")
    expect(page.get_by_text("Current guess · " + " ".join(probe[:2]), exact=False).first).to_be_visible()
    assert rows(page) == opening
    capture(page, button(page, "Remove last symbol"), "preview-code-breaker-recovered-en", evidence)
    add(page, probe, start=2)
    press(page, "Submit guess")
    attempts = 1
    expect(semantic_text(page, "9 guesses remaining")).to_be_visible()
    while attempts < 10:
        _, number, guessed, feedback = rows(page)[-1]
        assert attempts == number
        candidates = [code for code in candidates if score(guessed, code) == feedback]
        assert candidates
        next_guess = min(candidates, key=lambda guess: max(Counter(
            score(guess, possible) for possible in candidates if guess != possible
        ).values(), default=0))
        add(page, next_guess)
        press(page, "Submit guess")
        attempts += 1
        won = page.get_by_role("heading", name="Code cracked", exact=True)
        active = semantic_text(page, f"{10 - attempts} guesses remaining")
        expect(won.or_(active)).to_be_visible()
        if won.count():
            break
    else:
        raise AssertionError("The independent solver ran out of attempts.")
    report = rows(page)
    answer = report[-1][2]
    assert report[-1][3] == (5, 0)
    for _, _, candidate, feedback in report:
        assert score(candidate, answer) == feedback
    expected = 100 - math.floor(60 * (attempts - 1) / 9 + .5)
    press(page, "See results")
    expect(semantic_text(page, f"In-app score: {expected}/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-code-breaker-result-en", evidence)
    return attempts, expected


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Thêm B")
    expect(button(page, "Thêm B")).to_be_disabled()
    press(page, "Thêm A")
    press(page, "Thêm D")
    expect(button(page, "Gửi lượt đoán")).to_be_disabled()
    press(page, "Xóa ký hiệu cuối")
    press(page, "Thêm C")
    press(page, "Gửi lượt đoán")
    expect(page.get_by_role("heading", name="Đã giải mật mã", exact=True)).to_be_visible()
    review = page.locator("body").aria_snapshot()
    assert "Mật mã · B A C" in review and "Đúng vị trí · 3" in review, review
    capture(page, button(page, "Kết thúc luyện tập"), "preview-code-breaker-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                standard, external, errors = start_page(
                    browser, url, viewport={"width": 1190, "height": 1140}, locale="en-US",
                    entry="?game=LOG08",
                )
                attempts, expected = english(standard, evidence)
                assert not external and not errors, (external, errors)
                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark", entry="?game=LOG08",
                )
                vietnamese(narrow, evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: {attempts} attempts, {expected}/100, exact draft recovery and independent duplicate-aware feedback.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-code-breaker")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG08", title="Code Breaker", slug="code-breaker")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

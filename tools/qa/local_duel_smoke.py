"""Play a real two-player Quick Addition duel on one device and check scores and the winner."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT
from web_smoke import open_mode, QuietHandler, button, capture, enable_semantics, observe_errors, press

EQUATION = re.compile(r"Calculate (\d+) plus (\d+)")


def back(page):
    page.get_by_role("button", name=re.compile("^Back")).first.click()


def play_addition(page, misses):
    """Answer all 12 questions, the first [misses] of them wrongly."""
    seen = []
    press(page, "Start session")
    equation = page.get_by_role("heading", name=EQUATION)
    field = page.get_by_role("textbox", name="Your answer", exact=True)
    for index in range(12):
        expect(page.get_by_text(f"Round {index + 1} of 12", exact=True).first).to_be_visible()
        expect(equation).to_be_visible()
        a, b = map(int, EQUATION.search(equation.aria_snapshot()).groups())
        seen.append((a, b))
        expect(field).to_be_focused()
        page.keyboard.type(str(a + b + (1 if index < misses else 0)))
        page.keyboard.press("Enter")
        press(page, "See results" if index == 11 else "Next round")
    score = round(100 * (12 - misses) / 12)
    expect(page.get_by_text(f"{score} / 100", exact=True).first).to_be_visible()
    return seen, score


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                context = browser.new_context(viewport={"width": 1100, "height": 1000}, locale="en-US",
                                              service_workers="block")
                external, errors = [], []
                context.route("http*://**/*", lambda r: r.continue_() if r.request.url.startswith(url)
                              else (external.append(r.request.url), r.abort()))
                page = context.new_page()
                observe_errors(page, errors)
                page.goto(url, wait_until="domcontentloaded")
                enable_semantics(page)
                # Leave a Free Play session unfinished on a different puzzle.
                press(page, "Play Quick Addition")
                press(page, "Start session")
                expect(page.get_by_text("Round 1 of 12", exact=True)).to_be_visible()
                equation = page.get_by_role("heading", name=EQUATION)
                a, b = map(int, EQUATION.search(equation.aria_snapshot()).groups())
                page.keyboard.type(str(a + b))
                page.keyboard.press("Enter")
                page.wait_for_timeout(500)
                back(page)
                open_mode(page, "Local Duel")
                page.get_by_role("button", name=re.compile("^Quick Addition")).first.click()
                expect(page.get_by_text("Player 1's turn", exact=True).first).to_be_visible()
                press(page, "Player 1: play")
                expect(page.get_by_text("Unfinished Quick Addition session", exact=True)).to_be_visible()
                page.wait_for_timeout(300)
                capture(page, button(page, "Discard and play"), "web-seeded-unfinished-en", evidence)
                press(page, "Discard and play")
                first, score1 = play_addition(page, 0)
                back(page)
                expect(page.get_by_text(f"Player 1: {score1}/100", exact=True).first).to_be_visible()
                expect(page.get_by_text("Player 2's turn", exact=True).first).to_be_visible()
                press(page, "Player 2: play")
                second, score2 = play_addition(page, 3)
                assert first == second, "both players must get the same questions"
                back(page)
                expect(page.get_by_text(f"Player 2: {score2}/100", exact=True).first).to_be_visible()
                expect(page.get_by_text("Player 1 wins", exact=True).first).to_be_visible()
                assert button(page, "Player 3: play").count() == 0
                page.wait_for_timeout(500)
                capture(page, page.get_by_text("Player 1 wins", exact=True).first, "web-local-duel-en", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: an unfinished Free Play session raised the discard prompt; a Quick Addition duel gave both players the same twelve sums; "
                      f"Player 1 scored {score1}, Player 2 {score2} after three deliberate misses, and the duel "
                      "named Player 1 the winner with no third turn.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "web")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-local-duel")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

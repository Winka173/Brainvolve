"""Teach the arithmetic advisor through real scored Chrome gameplay."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from quick_addition_smoke import EQUATION, solve
from settings_smoke import click
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


def finish_deck(page, rounds, *, solve_questions):
    equation = page.get_by_role("heading", name=EQUATION)
    field = page.get_by_role("textbox", name="Your answer", exact=True)
    for number in range(1, rounds + 1):
        expect(page.get_by_text(f"Round {number} of {rounds}", exact=True)).to_be_visible()
        if solve_questions:
            expect(field).to_be_focused()
            page.keyboard.type(solve(equation.aria_snapshot()))
            page.keyboard.press("Enter")
        else:
            press(page, "Skip this question")
        press(page, "See results" if number == rounds else "Next round")
    expect(page.get_by_text(f"{100 if solve_questions else 0} / 100", exact=True)).to_be_visible()


def run(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US",
                )
                press(page, "Play Quick Addition")
                press(page, "Start session")
                for deck in range(3):
                    finish_deck(page, 12, solve_questions=True)
                    if deck < 2:
                        press(page, "Play another session")
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Play Quick Addition")
                starter = page.get_by_role("checkbox", name="Starter", exact=True)
                standard = page.get_by_role("checkbox", name="Standard", exact=True)
                expect(starter).to_be_checked()
                suggestion = button(page, "Use suggested difficulty")
                page.mouse.move(0, 0)
                expect(suggestion).to_be_enabled()
                page.wait_for_timeout(250)
                capture(page, suggestion, "web-addition-promotion-en", evidence)
                press(page, "Use suggested difficulty")
                expect(standard).to_be_checked()
                click(page, starter)
                expect(starter).to_be_checked()
                press(page, "Use suggested difficulty")
                press(page, "Start session")
                for deck in range(2):
                    finish_deck(page, 16, solve_questions=False)
                    if deck == 0:
                        press(page, "Play another session")
                press(page, "Change difficulty")
                expect(standard).to_be_checked()
                reason = page.get_by_role("group", name=re.compile(r"half or fewer.*Try Starter"))
                expect(reason).to_be_visible()
                page.mouse.move(0, 0)
                page.wait_for_timeout(250)
                capture(page, suggestion, "web-addition-recovery-en", evidence)
                press(page, "Use suggested difficulty")
                expect(starter).to_be_checked()
                press(page, "Start session")
                expect(page.get_by_text("Round 1 of 12", exact=True)).to_be_visible()
                assert not external and not errors, (external, errors)
                print("Chrome: 36 correct Starter answers earned an opt-in Standard suggestion after reload. Manual override worked. 32 skips at Standard earned a Starter recovery suggestion and opened its 12-round deck.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--evidence", default="build/audit-evidence")
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    run(Path(args.build).resolve(), evidence)


if __name__ == "__main__":
    main()

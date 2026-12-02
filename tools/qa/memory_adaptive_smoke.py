"""Earn a Memory Grid difficulty recommendation through real browser input."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


def exercise(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1160, "height": 820}, locale="en-US"
                )
                press(page, "Play Memory Grid")
                pace = page.get_by_role("switch", name=re.compile("Self-paced preview"))
                expect(pace).to_be_enabled()
                pace.click()
                apply = "Use this self-paced difficulty"
                for sample in range(1, 4):
                    expect(button(page, apply)).to_have_count(0)
                    press(page, "Start session")
                    for round_number in range(1, 6):
                        expect(page.get_by_text(f"Round {round_number} of 5", exact=True)).to_be_visible()
                        marks = page.get_by_text(re.compile(r"^Row \d, column \d, marked$"))
                        expect(marks).to_have_count(3)
                        visible = marks.all_text_contents()
                        press(page, "Hide marks")
                        for mark in visible:
                            press(page, mark.removesuffix(", marked"))
                        press(page, "Check answer")
                        press(page, "See results" if round_number == 5 else "Next round")
                    expect(page.get_by_text("500 / 500", exact=True)).to_be_visible()
                    if sample < 3:
                        press(page, "Play again")

                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Play Memory Grid")
                suggestion = button(page, apply)
                expect(suggestion).to_be_visible()
                capture(page, suggestion, "web-memory-difficulty-recommendation-en", evidence)
                starter = page.get_by_role("checkbox", name="Starter", exact=True)
                standard = page.get_by_role("checkbox", name="Standard", exact=True)
                expect(starter).to_be_checked()
                expect(standard).not_to_be_checked()
                press(page, apply)
                expect(standard).to_be_checked()
                expect(pace).to_be_checked()
                press(page, "Start session")
                marks = page.get_by_text(re.compile(r"^Row \d, column \d, marked$"))
                expect(marks).to_have_count(5)
                capture(page, button(page, "Hide marks"), "web-memory-difficulty-standard-en", evidence)
                assert not external and not errors, (external, errors)
                print("Chrome: three real 500/500 starter sessions earned an opt-in recommendation. After reload it opened a self-paced standard session with five marks.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--evidence", default="build/audit-evidence")
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    exercise(Path(args.build).resolve(), evidence)


if __name__ == "__main__":
    main()

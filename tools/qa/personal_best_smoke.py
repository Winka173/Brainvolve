"""Beat and then miss a Quick Addition personal best, and filter Skill Focus to one skill."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from local_duel_smoke import back, play_addition
from object_recall_smoke import ROOT
from web_smoke import open_mode, QuietHandler, capture, enable_semantics, observe_errors, press

FREE = ["Memory Grid", "Logic Grid", "Color Conflict", "Quick Addition", "Mental Rotation", "Reaction Tap",
        "Word Builder", "Water Sort", "Pattern Matrix", "Dual Task", "Anagram"]


def tile(page, name):
    return page.get_by_role("button", name=re.compile("^" + re.escape(name) + r"\b")).first


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                context = browser.new_context(viewport={"width": 1100, "height": 1600}, locale="en-US",
                                              service_workers="block")
                external, errors = [], []
                context.route("http*://**/*", lambda r: r.continue_() if r.request.url.startswith(url)
                              else (external.append(r.request.url), r.abort()))
                page = context.new_page()
                observe_errors(page, errors)
                page.goto(url, wait_until="domcontentloaded")
                enable_semantics(page)

                open_mode(page, "Personal Best")
                expect(tile(page, "Quick Addition")).to_have_accessible_name(re.compile("No result yet"))
                tile(page, "Quick Addition").click()
                play_addition(page, 2)
                back(page)
                expect(page.get_by_text("New personal best in Quick Addition: 83/100", exact=True).first).to_be_visible()
                expect(tile(page, "Quick Addition")).to_have_accessible_name(re.compile("Best: 83/100"))
                page.wait_for_timeout(300)
                capture(page, page.get_by_text("New personal best in Quick Addition: 83/100", exact=True).first,
                        "web-personal-best-en", evidence)
                tile(page, "Quick Addition").click()
                play_addition(page, 4)
                back(page)
                expect(page.get_by_text("No new record in Quick Addition this time", exact=True).first).to_be_visible()
                expect(tile(page, "Quick Addition")).to_have_accessible_name(re.compile("Best: 83/100"))
                back(page)

                open_mode(page, "Skill Focus")
                page.get_by_role("checkbox", name="Language", exact=True).or_(
                    page.get_by_role("button", name="Language", exact=True)).first.click()
                expect(tile(page, "Word Builder")).to_be_visible()
                shown = [n for n in FREE if tile(page, n).count()]
                assert shown == ["Word Builder", "Anagram"], shown
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: a real Quick Addition run set a new 83/100 personal best, a 67/100 "
                      "rerun kept it, and Skill Focus on Language listed only Word Builder and Anagram.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "web")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-personal-best")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

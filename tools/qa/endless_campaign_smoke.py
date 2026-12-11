"""Finish a real Endless deck, then check Campaign chapter states in the same profile."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from local_duel_smoke import back, play_addition
from object_recall_smoke import ROOT
from web_smoke import QuietHandler, capture, enable_semantics, observe_errors, open_mode


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                context = browser.new_context(viewport={"width": 1100, "height": 1500}, locale="en-US",
                                              service_workers="block")
                external, errors = [], []
                context.route("http*://**/*", lambda r: r.continue_() if r.request.url.startswith(url)
                              else (external.append(r.request.url), r.abort()))
                page = context.new_page()
                observe_errors(page, errors)
                page.goto(url, wait_until="domcontentloaded")
                enable_semantics(page)

                open_mode(page, "Endless")
                for authored in ["Word Builder", "Anagram"]:
                    assert page.get_by_role("button", name=re.compile("^" + authored)).count() == 0
                page.get_by_role("button", name=re.compile("^Quick Addition")).first.click()
                expect(page.get_by_text("Ready for deck 1", exact=True).first).to_be_visible()
                page.get_by_role("button", name="Play deck 1", exact=True).click()
                first, _ = play_addition(page, 0)
                back(page)
                expect(page.get_by_text("1 deck finished · average 100%", exact=True).first).to_be_visible()
                page.get_by_role("button", name="Play deck 2", exact=True).click()
                expect(page.get_by_role("heading", name=re.compile(r"Calculate \d+ plus \d+")).or_(
                    page.get_by_role("button", name="Start session", exact=True)).first).to_be_visible()
                back(page)
                page.wait_for_timeout(300)
                capture(page, page.get_by_text("1 deck finished · average 100%", exact=True).first,
                        "web-endless-en", evidence)
                back(page)
                back(page)

                open_mode(page, "Campaign")
                chapter1 = page.get_by_text(re.compile(r"^Chapter 1: Memory"))
                expect(chapter1.first).to_be_attached()
                text = " ".join(page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
                    .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())"""))
                assert re.search(r"Chapter 1: Memory\s*0 of 3 games cleared", text), text[:400]
                locked = sorted(set(re.findall(r"Chapter (\d+): [A-Za-z ]+?\s*Locked", text)), key=int)
                assert locked == [str(n) for n in range(2, 11)], locked
                page.wait_for_timeout(300)
                capture(page, chapter1.first, "web-campaign-en", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: Endless left out word-list games, finished a real Quick Addition "
                      "deck at 100% and offered deck 2; Campaign then showed chapter 1 open at 0 of 3 and chapters "
                      "2 to 10 locked, so the math result did not skip ahead.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "web")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-endless-campaign")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

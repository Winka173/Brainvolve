"""Open Quick Training, Deep Training and Brain Marathon from the Modes hub and check their plans."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from local_duel_smoke import back
from object_recall_smoke import ROOT
from web_smoke import QuietHandler, capture, enable_semantics, observe_errors, open_mode

SKILLS = ["Memory", "Logic", "Attention", "Math", "Spatial reasoning", "Processing speed", "Language",
          "Problem solving", "Pattern recognition", "Multitasking"]
STEP = re.compile(r"^(\d+)\. (.+?) (" + "|".join(map(re.escape, SKILLS)) + r")$")


def steps(page):
    names = page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim().replace(/\\s+/g, ' '))""")
    found = {}
    for name in names:
        if m := STEP.match(name):
            found[int(m.group(1))] = (m.group(2), m.group(3))
    return [found[i] for i in sorted(found)]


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

                open_mode(page, "Quick Training")
                expect(page.get_by_text("0 of 2 games done", exact=True).first).to_be_visible()
                quick = steps(page)
                assert len(quick) == 2 and quick[0][1] != quick[1][1], quick
                page.wait_for_timeout(400)
                capture(page, page.get_by_text("0 of 2 games done", exact=True).first, "web-quick-training-en", evidence)
                page.get_by_role("button", name=f"Play {quick[0][0]}", exact=True).click()
                expect(page.get_by_role("heading", name=quick[0][0], exact=True)).to_be_visible()
                back(page)
                expect(page.get_by_text("0 of 2 games done", exact=True).first).to_be_visible()
                # The saved plan survives closing the app.
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                open_mode(page, "Quick Training")
                expect(page.get_by_text("0 of 2 games done", exact=True).first).to_be_visible()
                assert steps(page) == quick, (steps(page), quick)
                back(page)

                open_mode(page, "Deep Training")
                expect(page.get_by_text("0 of 6 games done", exact=True).first).to_be_visible()
                deep = steps(page)
                assert len(deep) == 6 and len({g for g, _ in deep}) == 6, deep
                assert all(deep[i][1] != deep[i - 1][1] for i in range(1, 6)), deep
                back(page)

                open_mode(page, "Brain Marathon")
                expect(page.get_by_text("0 of 10 games done", exact=True).first).to_be_visible()
                marathon = steps(page)
                assert [s for _, s in marathon] == SKILLS, marathon
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: Quick Training planned {quick[0][0]} and {quick[1][0]} from "
                      "different skills, opened the first and kept the plan after a reload; Deep Training planned six games with no skill twice "
                      "in a row; Brain Marathon planned one game for each of the ten skills in order.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "web")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-modes")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

"""Open Zen and Time Attack from home and check their game lists and the pace Color Conflict starts on."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT
from web_smoke import open_mode, QuietHandler, capture, enable_semantics, observe_errors, press

# Free games derived from the catalog doc's rules: Reaction Tap is timed only;
# Color Conflict, Reaction Tap and Dual Task are the free games with deadlines.
TIME_ATTACK = ["Color Conflict", "Reaction Tap", "Dual Task"]


def page_for(browser, url, *, locale, scheme, viewport):
    context = browser.new_context(viewport=viewport, locale=locale, color_scheme=scheme,
                                  service_workers="block")
    external, errors = [], []

    def route(r):
        if r.request.url.startswith(url):
            r.continue_()
        else:
            external.append(r.request.url)
            r.abort()

    context.route("http*://**/*", route)
    page = context.new_page()
    observe_errors(page, errors)
    page.goto(url, wait_until="domcontentloaded")
    enable_semantics(page)
    return page, external, errors


def listed(page, names):
    return [n for n in names if page.get_by_role("button", name=re.compile("^" + re.escape(n))).count()]


def timed_switch(page, label):
    switch = page.get_by_role("switch", name=re.compile("^" + re.escape(label)))
    expect(switch.first).to_be_attached()
    return switch.first.get_attribute("aria-checked")


def english(browser, url, evidence):
    page, external, errors = page_for(browser, url, locale="en-US", scheme="light",
                                      viewport={"width": 1100, "height": 1300})
    open_mode(page, "Time Attack")
    expect(page.get_by_role("heading", name="Time Attack", exact=True)).to_be_visible()
    candidates = TIME_ATTACK + ["Memory Grid", "Logic Grid", "Quick Addition", "Word Builder", "Water Sort"]
    expect(page.get_by_role("button", name=re.compile("^Dual Task"))).to_be_attached()
    shown = listed(page, candidates)
    assert shown == TIME_ATTACK, shown
    capture(page, page.get_by_role("button", name=re.compile("^Color Conflict")), "web-time-attack-en", evidence)
    page.get_by_role("button", name=re.compile("^Color Conflict")).first.click()
    assert timed_switch(page, "Timed responses") == "true"
    page.get_by_role("button", name=re.compile("^Back")).first.click()
    expect(page.get_by_role("heading", name="Time Attack", exact=True)).to_be_visible()
    page.wait_for_timeout(400)
    page.get_by_role("button", name=re.compile("^Back")).first.click()
    expect(page.get_by_role("heading", name="Modes", exact=True)).to_be_visible()
    page.wait_for_timeout(400)
    open_mode(page, "Zen")
    expect(page.get_by_role("heading", name="Zen", exact=True)).to_be_visible()
    expect(page.get_by_role("button", name=re.compile("^Logic Grid"))).to_be_attached()
    page.wait_for_timeout(400)
    assert page.get_by_role("button", name=re.compile("^Reaction Tap")).count() == 0
    page.get_by_role("button", name=re.compile("^Color Conflict")).first.click()
    assert timed_switch(page, "Timed responses") == "false"
    assert not external and not errors, (external, errors)
    page.context.close()


def vietnamese(browser, url, evidence):
    page, external, errors = page_for(browser, url, locale="vi-VN", scheme="dark",
                                      viewport={"width": 393, "height": 824})
    open_mode(page, "Thư thái")
    expect(page.get_by_role("heading", name="Thư thái", exact=True)).to_be_visible()
    page.wait_for_timeout(500)
    capture(page, page.get_by_role("heading", name="Thư thái", exact=True), "web-zen-vi-dark", evidence)
    assert not external and not errors, (external, errors)
    page.context.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "web")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-pace-modes")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    handler = functools.partial(QuietHandler, directory=str(args.build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                english(browser, url, args.evidence)
                vietnamese(browser, url, args.evidence)
                print(f"Chrome {browser.version}: Time Attack listed exactly Color Conflict, Reaction Tap and Dual Task "
                      "and opened Color Conflict on its timed pace; Zen omitted Reaction Tap and opened Color "
                      "Conflict self-paced; Vietnamese dark Zen rendered; no external requests.")
        finally:
            server.shutdown()


if __name__ == "__main__":
    main()

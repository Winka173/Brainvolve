"""Open Daily Challenge on fixed local dates and check the shared puzzle, launch and status."""

import argparse
import datetime as dt
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT
from web_smoke import QuietHandler, button, capture, enable_semantics, observe_errors, press


def expected_seed(date):
    """Version 2 seed from the documented formula, computed independently."""
    day = (dt.date(date.year, date.month, date.day) - dt.date(1970, 1, 1)).days
    return (day * 2654435761 + 2 * 40503) % 1000000000 + 1


def expected_weekly(date):
    """Version 2 weekly seed; weeks start on Monday 29 December 1969."""
    day = (dt.date(date.year, date.month, date.day) - dt.date(1970, 1, 1)).days
    week = (day + 3) // 7
    return (week * 2246822519 + 2 * 3266489917) % 1000000000 + 1


def numbers(page, prefix):
    text = " ".join(page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())"""))
    return [int(n) for n in re.findall(prefix + r"(\d+)", text)]


def open_challenge(browser, url, when, *, locale, scheme, viewport):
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
    page.clock.set_fixed_time(when)
    page.goto(url, wait_until="domcontentloaded")
    enable_semantics(page)
    return page, external, errors


def card(page, number_prefix):
    text = " ".join(page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())"""))
    return int(re.search(number_prefix + r"(\d+)", text).group(1))


def status(page, label):
    return page.get_by_text(re.compile(re.escape(label))).first


def english(browser, url, evidence):
    when = dt.datetime(2026, 12, 11, 9, 0)
    page, external, errors = open_challenge(browser, url, when, locale="en-US", scheme="light",
                                            viewport={"width": 1100, "height": 900})
    press(page, "Daily Challenge")
    expect(status(page, "Not played yet today")).to_be_visible()
    number = card(page, "Puzzle number ")
    assert number == expected_seed(when), (number, expected_seed(when))
    expect(status(page, "Not played yet this week")).to_be_attached()
    found = numbers(page, "Puzzle number ")
    assert found[:1] == [number] and expected_weekly(when) in found, (found, expected_weekly(when))
    headings = page.get_by_role("heading").all_text_contents()
    title = next(h.strip() for h in headings if h.strip() and h.strip() != "Daily Challenge")
    assert "\n" not in title and "Puzzle" not in title, title
    page.wait_for_timeout(800)
    capture(page, button(page, "Play today's challenge"), "web-daily-challenge-en", evidence)
    press(page, "Play today's challenge")
    expect(page.get_by_role("heading", name=title, exact=True)).to_be_visible()
    expect(page.get_by_role("heading", name="Daily Challenge", exact=True)).to_have_count(0)
    page.go_back()
    if status(page, "Not played yet today").count() == 0:
        press(page, "Back")
    expect(status(page, "Not played yet today")).to_be_visible()
    page.context.close()

    later = dt.datetime(2026, 12, 11, 23, 50)
    page, external2, errors2 = open_challenge(browser, url, later, locale="en-US", scheme="light",
                                              viewport={"width": 1100, "height": 900})
    press(page, "Daily Challenge")
    expect(status(page, "Not played yet today")).to_be_visible()
    assert card(page, "Puzzle number ") == number
    page.context.close()

    tomorrow = dt.datetime(2026, 12, 12, 0, 10)
    page, external3, errors3 = open_challenge(browser, url, tomorrow, locale="en-US", scheme="light",
                                              viewport={"width": 1100, "height": 900})
    press(page, "Daily Challenge")
    expect(status(page, "Not played yet today")).to_be_visible()
    next_number = card(page, "Puzzle number ")
    assert next_number == expected_seed(tomorrow) and next_number != number
    assert expected_weekly(tomorrow) in numbers(page, "Puzzle number ")
    page.context.close()

    monday = dt.datetime(2026, 12, 14, 8, 0)
    page, external4, errors4 = open_challenge(browser, url, monday, locale="en-US", scheme="light",
                                              viewport={"width": 1100, "height": 900})
    press(page, "Daily Challenge")
    expect(status(page, "Not played yet today")).to_be_visible()
    found = numbers(page, "Puzzle number ")
    assert expected_weekly(monday) in found and expected_weekly(tomorrow) not in found, found
    external3 += external4
    errors3 += errors4
    page.context.close()
    issues = external + errors + external2 + errors2 + external3 + errors3
    assert not issues, issues
    return title, number


def vietnamese(browser, url, evidence):
    when = dt.datetime(2026, 12, 11, 20, 0)
    page, external, errors = open_challenge(browser, url, when, locale="vi-VN", scheme="dark",
                                            viewport={"width": 393, "height": 824})
    press(page, "Thử thách hằng ngày")
    expect(status(page, "Hôm nay chưa chơi")).to_be_visible()
    assert card(page, "Câu đố số ") == expected_seed(when)
    page.wait_for_timeout(800)
    capture(page, button(page, "Chơi thử thách hôm nay"), "web-daily-challenge-vi-dark", evidence)
    assert not external and not errors, (external, errors)
    page.context.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "web")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-daily-challenge")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    handler = functools.partial(QuietHandler, directory=str(args.build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                title, number = english(browser, url, args.evidence)
                vietnamese(browser, url, args.evidence)
                print(f"Chrome {browser.version}: 11 December 2026 showed {title}, puzzle {number}, matching the "
                      "independent seed formulas at 09:00 and 23:50; 12 December changed the daily puzzle and "
                      "Monday 14 December the weekly one; Play opened "
                      "the game and the status stayed unplayed; Vietnamese dark matched too.")
        finally:
            server.shutdown()


if __name__ == "__main__":
    main()

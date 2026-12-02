"""Solve from the rendered safety pairs and verify the restored ferry load."""

import argparse
import functools
import itertools
import re
import threading
from collections import deque
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


SAFETY_PAIR = re.compile(r"Keep apart · ([A-Za-z]+) and ([A-Za-z]+)")
CAPACITY = re.compile(r"Ferry at (?:Near|Far) bank · Seats \d/(\d)")


def read_board(page):
    view = " ".join(page.locator("body").aria_snapshot().split())
    pairs = [frozenset(pair) for pair in SAFETY_PAIR.findall(view)]
    passengers = frozenset().union(*pairs)
    seats = CAPACITY.search(view)
    assert len(passengers) == 6 and seats, view
    return passengers, pairs, int(seats[1])


def shortest(passengers, pairs, capacity):
    queue = deque([(frozenset(), False, [])])
    seen = {(frozenset(), False)}
    while queue:
        at_far, ferry_far, prior = queue.popleft()
        if at_far == passengers and ferry_far:
            return prior
        departure = at_far if ferry_far else passengers - at_far
        for size in range(capacity + 1):
            for cargo in itertools.combinations(sorted(departure), size):
                unattended = departure.difference(cargo)
                if any(pair <= unattended for pair in pairs):
                    continue
                next_far = at_far.difference(cargo) if ferry_far else at_far.union(cargo)
                key = (next_far, not ferry_far)
                if key not in seen:
                    seen.add(key)
                    queue.append((*key, [*prior, cargo]))
    raise AssertionError((passengers, pairs, capacity))


def toggle(page, name, checked):
    control = page.get_by_role("checkbox", name=name, exact=True)
    expect(control).to_be_visible()
    expect(control).to_be_enabled()
    control.scroll_into_view_if_needed()
    bounds = control.bounding_box()
    assert bounds, name
    page.mouse.click(bounds["x"] + bounds["width"] / 2, bounds["y"] + bounds["height"] / 2)
    if checked:
        expect(control).to_be_checked()
    else:
        expect(control).not_to_be_checked()


def wait_ferry(page, far, loaded=0):
    bank = "Far bank" if far else "Near bank"
    expect(semantic_text(page, f"Ferry at {bank} · Seats {loaded}/2")).to_be_visible()


def crossing(page, cargo, far, preloaded=False):
    for name in cargo[int(preloaded):]:
        toggle(page, name, True)
    press(page, "Cross with selected passengers" if cargo else "Cross with no passengers")
    wait_ferry(page, not far)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 5):
        expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
        board = read_board(page)
        route = shortest(*board)
        assert len(route) == 9 and route[0]
        if index == 1:
            expect(button(page, "Cross with no passengers")).to_be_disabled()
            capture(page, button(page, "Cross with no passengers"), "preview-river-crossing-board-en", evidence)
            toggle(page, route[0][0], True)
            wait_ferry(page, False, 1)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            wait_ferry(page, False, 1)
            assert read_board(page) == board
            expect(page.get_by_role("checkbox", name=route[0][0], exact=True)).to_be_checked()
            capture(page, button(page, "Undo last trip"), "preview-river-crossing-recovered-en", evidence)
            crossing(page, route[0], False, preloaded=True)
            press(page, "Undo last trip")
            wait_ferry(page, False)
            expect(semantic_text(page, "Trips taken · 1. Shortest route · 9")).to_be_visible()
        for step, cargo in enumerate(route):
            crossing(page, cargo, bool(step % 2))
        grade = 90 if index == 1 else 100
        expect(page.get_by_role("heading", name=f"Everyone arrived · {grade}/100", exact=True)).to_be_visible()
        if index == 1:
            expect(semantic_text(page, "Trips taken · 10. Shortest route · 9")).to_be_visible()
            capture(page, button(page, "Next round"), "preview-river-crossing-graded-en", evidence)
        press(page, "Next round" if index < 4 else "See results")
    expect(semantic_text(page, "In-app score: 98/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-river-crossing-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    toggle(page, "Rêu", True)
    expect(button(page, "Chở khách đã chọn qua sông")).to_be_disabled()
    expect(semantic_text(page, "Không thể để Cỏ Ba Lá và Dương Xỉ ở lại cùng nhau mà thiếu người lái.")).to_be_visible()
    capture(page, button(page, "Chở khách đã chọn qua sông"), "preview-river-crossing-practice-vi-dark", evidence)
    toggle(page, "Rêu", False)
    toggle(page, "Cỏ Ba Lá", True)
    press(page, "Chở khách đã chọn qua sông")
    expect(semantic_text(page, "Phà ở Bờ xa · Đã chọn 0/1 chỗ")).to_be_visible()


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 1140}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=LOG16",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: four nine-trip routes, restored passenger and bank, retained undo effort, 98/100 and Vietnamese safety.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-river-crossing")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG16", title="River Crossing", slug="river-crossing")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

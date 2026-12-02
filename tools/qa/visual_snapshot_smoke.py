"""Reconstruct rendered scenes and verify exact pose grading and recovery."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


POSE = re.compile(r"(Arrow|Boat|Key|Leaf|Kite|Rocket|Pencil) · (Row [1-5], column [1-5]) · facing (up|right|down|left)")
DIRECTIONS = ("up", "right", "down", "left")


def choose(page, title):
    control = page.get_by_role("checkbox", name=title, exact=True)
    expect(control).to_be_visible()
    expect(control).to_be_enabled()
    control.scroll_into_view_if_needed()
    rect = control.bounding_box()
    page.mouse.click(rect["x"] + rect["width"] / 2, rect["y"] + rect["height"] / 2)
    expect(control).to_be_checked()


def english(page, evidence):
    choose(page, "Standard")
    press(page, "Start session")
    for index in range(1, 6):
        expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
        hide = button(page, "Hide the scene")
        expect(hide).to_be_enabled()
        snapshot = page.locator("body").aria_snapshot()
        seen = sorted(POSE.findall(snapshot))
        assert len(seen) == 5 and len({coord for _, coord, _ in seen}) == 5, snapshot
        if index == 1:
            capture(page, hide, "preview-visual-snapshot-study-en", evidence)
        press(page, "Hide the scene")
        expect(button(page, "Rebuild the scene")).to_be_disabled()
        assert not POSE.findall(page.locator("body").aria_snapshot())
        press(page, "Rebuild the scene")
        expect(button(page, "Check scene")).to_be_disabled()
        prior_label = None
        for position, (name, coordinate, expected) in enumerate(reversed(seen), start=1):
            choose(page, name)
            if prior_label:
                expect(button(page, prior_label)).to_be_disabled()
            destination = coordinate
            if index == position == 1:
                reserved = {coord for _, coord, _ in seen}
                destination = next(f"Row {r}, column {c}" for r in range(1, 5) for c in range(1, 5)
                                   if f"Row {r}, column {c}" not in reserved)
            press(page, destination)
            expect(button(page, f"{name} · {destination} · facing up")).to_be_visible()
            turns = (DIRECTIONS.index(expected) + (index == position == 1)) % 4
            for turn in range(1, turns + 1):
                press(page, "Rotate right")
                expect(button(page, f"{name} · {destination} · facing {DIRECTIONS[turn]}")).to_be_visible()
            applied = DIRECTIONS[turns]
            if index == position == 1:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(semantic_text(page, "1 of 5 objects placed")).to_be_visible()
                current = button(page, f"{name} · {destination} · facing {applied}")
                capture(page, current, "preview-visual-snapshot-recovered-en", evidence)
                choose(page, name)
                press(page, coordinate)
                expect(current).to_have_count(0)
            prior_label = f"{name} · {coordinate} · facing {applied}"
            expect(button(page, prior_label)).to_be_visible()
        press(page, "Check scene")
        grade = f"{4 if index == 1 else 5} of 5 objects in the exact pose"
        expect(page.get_by_role("heading", name=grade, exact=True)).to_be_visible()
        press(page, "Next round" if index < 5 else "See results")
    expect(semantic_text(page, "In-app score: 96/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-visual-snapshot-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Ẩn bố cục")
    press(page, "Dựng lại bố cục")
    press(page, "Hàng 1, cột 2")
    press(page, "Xoay phải")
    choose(page, "Chìa khóa")
    press(page, "Hàng 3, cột 2")
    press(page, "Kiểm tra bố cục")
    expect(page.get_by_role("heading", name="Đúng cả ô và hướng cho 1/2 vật")).to_be_visible()
    review = page.locator("body").aria_snapshot()
    assert "Chìa khóa · Bạn đặt: Hàng 3, cột 2, hướng lên. Ban đầu: Hàng 3, cột 2, hướng trái." in review, review
    capture(page, button(page, "Kết thúc luyện tập"), "preview-visual-snapshot-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 850}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MEM17",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 24/25 exact poses, position and rotation recovery, relocation, collision rejection and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-visual-snapshot")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM17", title="Visual Snapshot", slug="visual-snapshot")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

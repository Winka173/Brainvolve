"""Read rendered zone glyphs, then verify hidden response and review states."""

import argparse
import functools
import re
import threading
import time
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page


ZONES = (
    "Top left", "Top right", "Bottom left", "Bottom right",
    "Top", "Left", "Right", "Bottom",
)
GLYPH = r"(Circle|Square|Triangle|Diamond) · (Outline|Stripes|Dots|Solid)"
DISPLAY = re.compile(r"(" + "|".join(ZONES) + r") · " + GLYPH)


def board(page, expected_zones, expected_matches):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    center = re.search(r"Center reference · " + GLYPH, snapshot, flags=re.I)
    cells = {name: (shape, texture) for name, shape, texture in DISPLAY.findall(snapshot)}
    assert center and len(cells) == expected_zones, snapshot
    target = tuple(value.capitalize() for value in center.groups())
    matches = [zone for zone, glyph in cells.items() if glyph == target]
    assert len(matches) == expected_matches, (target, cells)
    return cells, matches


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for round_no in range(1, 11):
        expect(semantic_text(page, f"Round {round_no} of 10")).to_be_visible()
        press(page, "Show zones")
        expect(button(page, "Hide zones and answer")).to_be_visible()
        cells, matches = board(page, 8, 2)
        if round_no == 1:
            capture(page, button(page, "Hide zones and answer"), "preview-peripheral-focus-study-en", evidence)
        press(page, "Hide zones and answer")
        expect(button(page, "Check zones")).to_be_enabled()
        assert not DISPLAY.search(page.locator("body").aria_snapshot())
        if round_no == 1:
            decoy = next(zone for zone in cells if zone not in matches)
            focus_with_tab(page, button(page, decoy))
            page.keyboard.press("Enter")
            expect(button(page, f"{decoy} · Selected")).to_be_enabled()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(button(page, f"{decoy} · Selected")).to_be_enabled()
            assert not DISPLAY.search(page.locator("body").aria_snapshot())
            capture(page, button(page, "Check zones"), "preview-peripheral-focus-recovered-en", evidence)
            choices = [matches[0]]
        else:
            choices = matches
        for zone in choices:
            press(page, zone)
            expect(button(page, f"{zone} · Selected")).to_be_enabled()
        press(page, "Check zones")
        phrase = "Review the missed and extra zones." if round_no == 1 else "You located every matching signal."
        expect(semantic_text(page, phrase)).to_be_visible()
        if round_no == 1:
            snapshot = page.locator("body").aria_snapshot()
            for zone, status in [(decoy, "Extra mark"), (matches[0], "Found"), (matches[1], "Missed signal")]:
                shape, texture = cells[zone]
                assert f"{zone} · {shape} · {texture} · {status}" in snapshot, snapshot
            capture(page, button(page, "Next round"), "preview-peripheral-focus-review-en", evidence)
        press(page, "Next round" if round_no < 10 else "See results")
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    expect(semantic_text(page, "Exact panels · 9/10. Signals found · 19. Missed · 1. Extra marks · 1.")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-peripheral-focus-result-en", evidence)


def timed(page, evidence):
    choose(page, "Timed")
    press(page, "Start session")
    expect(semantic_text(page, "The zones stay visible for 5.3 seconds.")).to_be_visible()
    press(page, "Show zones")
    page.wait_for_timeout(850)
    cells, matches = board(page, 4, 1)
    page.wait_for_timeout(700)
    press(page, "Pause")
    expect(button(page, "Resume")).to_be_visible()
    page.reload(wait_until="domcontentloaded")
    enable_semantics(page)
    page.wait_for_timeout(2000)
    assert not DISPLAY.search(page.locator("body").aria_snapshot())
    resumed = time.monotonic()
    press(page, "Resume")
    page.wait_for_timeout(300)
    assert board(page, 4, 1) == (cells, matches)
    expect(button(page, "Check zones")).to_be_enabled(timeout=5000)
    elapsed = time.monotonic() - resumed
    assert 2.4 <= elapsed <= 4.8, elapsed
    assert not DISPLAY.search(page.locator("body").aria_snapshot())
    press(page, matches[0])
    press(page, "Check zones")
    expect(semantic_text(page, "You located every matching signal.")).to_be_visible()
    print(f"Resumed zones hid after {elapsed:.2f}s.")


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Hiện các vùng")
    press(page, "Ẩn các vùng và trả lời")
    press(page, "Bên trái")
    press(page, "Bên phải")
    press(page, "Kiểm tra các vùng")
    expect(semantic_text(page, "Xem lại vùng đã bỏ lỡ và vùng chọn thừa.")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-peripheral-focus-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1000}, "light", english),
                    ("en-US", {"width": 1150, "height": 1000}, "light", timed),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=ATT13",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: ten independent zone sets, 90/100 with 19 hits, exact markers and timed recovery, no hidden cue leaks, Vietnamese review.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-attention-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-peripheral-focus")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="ATT13", title="Peripheral Focus", slug="peripheral-focus")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

"""Identify rare signals from rendered cards and observe the continuous stream."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


TARGET = "Triangle with two dots"


def current(page, index, total):
    expect(page.get_by_role("group", name=f"Cue {index} of {total}", exact=True)).to_be_visible(timeout=4600)
    snapshot = page.locator("body").aria_snapshot()
    cue = re.search(r'Now showing · ([^"\n]+)', snapshot)
    assert cue and f"Watch for · {TARGET}" in snapshot, snapshot
    return cue[1].strip()


def stepped(page, evidence):
    press(page, "Start session")
    counts = {"detected": 0, "missed": 0, "alarms": 0}
    for block in (1, 2):
        expect(page.get_by_role("heading", name=f"Stream {block} of 2", exact=True)).to_be_visible()
        press(page, "Start stream")
        signals = []
        for index in range(1, 15):
            cue = current(page, index, 14)
            if cue == TARGET:
                signals.append(index)
                if counts["missed"] == 0:
                    counts["missed"] += 1
                else:
                    press(page, "Mark signal")
                    counts["detected"] += 1
            elif block == index == 1:
                page.keyboard.press("d")
                expect(button(page, "Marked")).to_be_disabled()
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                assert current(page, index, 14) == cue
                expect(button(page, "Marked")).to_be_disabled()
                capture(page, button(page, "Next cue"), "preview-signal-watch-recovered-en", evidence)
                counts["alarms"] += 1
            press(page, "Next cue")
        assert len(signals) == 2 and 2 <= signals[0] <= signals[1] - 3 <= 10, signals
        press(page, "Next stream" if block == 1 else "See results")
    assert counts == {"detected": 3, "missed": 1, "alarms": 1}
    expect(semantic_text(page, "In-app score: 75/100")).to_be_visible()
    expect(semantic_text(page, "Detected · 3. Missed · 1. False alarms · 1.")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-signal-watch-result-en", evidence)


def timed(page, evidence):
    choose(page, "Continuous stream")
    press(page, "Start session")
    press(page, "Start stream")
    opening = current(page, 1, 14)
    expect(button(page, "Next cue")).to_have_count(0)
    page.wait_for_timeout(450)
    press(page, "Pause")
    expect(button(page, "Resume")).to_be_visible()
    page.reload(wait_until="domcontentloaded")
    enable_semantics(page)
    page.wait_for_timeout(2400)
    expect(button(page, "Mark signal")).to_have_count(0)
    resumed = time.monotonic()
    press(page, "Resume")
    assert current(page, 1, 14) == opening
    signals = 0
    for index in range(2, 15):
        cue = current(page, index, 14)
        if index == 2:
            elapsed = time.monotonic() - resumed
            assert 0.85 <= elapsed <= 2.1, elapsed
            print(f"Resumed opening cue advanced after {elapsed:.2f}s.")
        if cue == TARGET:
            signals += 1
            if signals == 1:
                capture(page, button(page, "Mark signal"), "preview-signal-watch-live-en", evidence)
                press(page, "Mark signal")
                expect(button(page, "Marked")).to_be_disabled()
    assert signals == 2
    expect(semantic_text(page, "Detected · 1. Missed · 1. False alarms · 0.")).to_be_visible(timeout=5000)
    capture(page, button(page, "Next stream"), "preview-signal-watch-continuous-review-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Bắt đầu luồng")
    press(page, "Đánh dấu")
    press(page, "Tín hiệu tiếp theo")
    press(page, "Đánh dấu")
    for _ in range(3):
        press(page, "Tín hiệu tiếp theo")
    expect(semantic_text(page, "Đã phát hiện · 1. Bỏ lỡ · 0. Báo nhầm · 1.")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-signal-watch-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 890}, "light", stepped),
                    ("en-US", {"width": 1150, "height": 890}, "light", timed),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=ATT11",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 28 stepped and 14 continuous cues, rare target spacing, 75/100, exact marked cue recovery, automatic progress and Vietnamese review.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-attention-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-signal-watch")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="ATT11", title="Signal Watch", slug="signal-watch")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

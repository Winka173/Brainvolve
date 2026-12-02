"""Identify the center of each rendered arrow row and verify interference."""

import argparse
import functools
import re
import threading
import time
from collections import Counter
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


ARROW = re.compile(r'(Center arrow|Arrow \d+) · (Left|Right|Up|Down)')


def board(page, size):
    snapshot = page.locator("body").aria_snapshot()
    row = ARROW.findall(snapshot)
    assert len(row) == size and row[size // 2][0] == "Center arrow", snapshot
    center = row[size // 2][1]
    remaining = [direction for index, (_, direction) in enumerate(row) if index != size // 2]
    assert len(set(remaining)) == 1, row
    return center, remaining[0]


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    counts = Counter()
    missed = False
    for row in range(1, 17):
        expect(semantic_text(page, f"Round {row} of 16")).to_be_visible()
        press(page, "Show arrows")
        expect(button(page, "Up")).to_be_enabled()
        center, flanks = board(page, 9)
        aligned = center == flanks
        counts[(center, aligned)] += 1
        mistake = not aligned and not missed
        if mistake:
            capture(page, button(page, center), "preview-ignore-noise-conflicting-en", evidence)
            page.keyboard.press("Arrow" + flanks)
            missed = True
        else:
            press(page, center)
        expect(page.get_by_role("heading", name=f"Center direction · {center}", exact=True)).to_be_visible()
        if mistake:
            phrase = f"You chose {flanks}."
            expect(semantic_text(page, phrase)).to_be_visible()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            assert board(page, 9) == (center, flanks)
            expect(semantic_text(page, phrase)).to_be_visible()
            capture(page, button(page, "Next round"), "preview-ignore-noise-recovered-en", evidence)
        press(page, "Next round" if row < 16 else "See results")
    assert counts == {(d, a): 2 for d in ("Left", "Right", "Up", "Down") for a in (True, False)}
    expect(semantic_text(page, "In-app score: 94/100")).to_be_visible()
    expect(semantic_text(page, "Same direction · 8/8. Opposite direction · 7/8. Timeouts · 0.")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-ignore-noise-result-en", evidence)


def timed(page, evidence):
    choose(page, "Timed")
    press(page, "Start session")
    expect(semantic_text(page, "Choose within 4.4 seconds after the arrows appear.")).to_be_visible()
    press(page, "Show arrows")
    expect(button(page, "Left")).to_be_enabled()
    shown = board(page, 5)
    page.wait_for_timeout(1300)
    press(page, "Pause")
    expect(button(page, "Resume")).to_be_visible()
    page.reload(wait_until="domcontentloaded")
    enable_semantics(page)
    page.wait_for_timeout(3000)
    assert not ARROW.search(page.locator("body").aria_snapshot())
    start = time.monotonic()
    press(page, "Resume")
    expect(button(page, "Left")).to_be_enabled()
    assert board(page, 5) == shown
    expect(semantic_text(page, "Time expired.")).to_be_visible(timeout=4000)
    expect(page.get_by_role("heading", name=f"Center direction · {shown[0]}", exact=True)).to_be_visible()
    elapsed = time.monotonic() - start
    assert 1.7 <= elapsed <= 3.95, elapsed
    expect(button(page, "Left")).to_have_count(0)
    capture(page, button(page, "Next round"), "preview-ignore-noise-timeout-en", evidence)
    print(f"Resumed cue expired after {elapsed:.2f}s.")


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Hiện mũi tên")
    press(page, "Trái")
    press(page, "Vòng tiếp theo")
    press(page, "Hiện mũi tên")
    press(page, "Trái")
    expect(semantic_text(page, "Các mũi tên xung quanh chỉ hướng ngược lại.")).to_be_visible()
    expect(page.get_by_role("heading", name="Hướng ở giữa · Phải", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-ignore-noise-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 880}, "light", english),
                    ("en-US", {"width": 1150, "height": 880}, "light", timed),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=ATT09",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 16 rendered arrow rows, 8/8 aligned and 7/8 opposed at 94/100, keyboard, exact review recovery, timed expiry and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-attention-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-ignore-noise")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="ATT09", title="Ignore the Noise", slug="ignore-noise")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

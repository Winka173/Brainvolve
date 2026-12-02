"""Independently grade live symbol rows, deadlines and recovered marks."""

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


GLYPH = r"(?:Ring|Triangle|Square|Diamond|Cross|Arch) with (?:a dot|two staggered dashes|a diagonal slash)"
SYMBOL = re.compile(r'checkbox "(Symbol (\d+) · (' + GLYPH + r'))"')
TARGET = re.compile(r'Target symbol" \[level=2\] - text: (' + GLYPH + r')')


def scan(page, count):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    target = TARGET.search(snapshot)
    symbols = [(label, index, glyph) for label, index, glyph in SYMBOL.findall(snapshot)]
    assert target and len(symbols) == count, snapshot
    return [(label, index, glyph == target[1]) for label, index, glyph in symbols]


def select(page, label):
    control = page.get_by_role("checkbox", name=label, exact=True)
    expect(control).to_be_visible()
    expect(control).to_be_enabled()
    bounds = control.bounding_box()
    assert bounds, label
    page.mouse.click(bounds["x"] + bounds["width"] / 2, bounds["y"] + bounds["height"] / 2)
    expect(control).to_be_checked()
    return control


def row_heading(page, row, total):
    return page.get_by_role("heading", name=f"Row {row} of {total}", exact=True)


def english(page, evidence):
    choose(page, "Self-paced rows")
    choose(page, "Standard")
    press(page, "Start session")
    hits = missed = mistaken = blank = 0
    injected = False
    for panel in range(1, 6):
        expect(semantic_text(page, f"Round {panel} of 5")).to_be_visible()
        press(page, "Begin scanning")
        for index in range(1, 6):
            expect(row_heading(page, index, 5)).to_be_visible()
            symbols = scan(page, 8)
            labels = [item[0] for item in symbols if item[2]]
            picked = labels[:]
            if not labels:
                blank += 1
            if labels and not injected and len(labels) >= 2:
                injected = True
                picked[-1] = next(item[0] for item in symbols if not item[2])
                capture(page, button(page, "Next row"), "preview-symbol-scanner-line-en", evidence)
                selected = select(page, picked[0])
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(row_heading(page, index, 5)).to_be_visible()
                assert scan(page, 8) == symbols
                expect(selected).to_be_checked()
                capture(page, button(page, "Next row"), "preview-symbol-scanner-recovered-en", evidence)
                remainder = picked[1:]
            else:
                remainder = picked
            for label in remainder:
                select(page, label)
            hits += len(set(picked) & set(labels))
            missed += len(set(labels) - set(picked))
            mistaken += len(set(picked) - set(labels))
            press(page, "Next row" if index < 5 else "Finish scanning")
        expect(page.get_by_role("heading", name="Review the scanned rows", exact=True)).to_be_visible()
        if panel == 1:
            snapshot = " ".join(page.locator("body").aria_snapshot().split())
            assert "Target missed" in snapshot and "Wrong mark" in snapshot, snapshot
            capture(page, button(page, "Next round"), "preview-symbol-scanner-review-en", evidence)
        press(page, "Next round" if panel < 5 else "See results")
    assert (hits, missed, mistaken, blank) == (39, 1, 1, 5)
    expect(semantic_text(page, "39 found · 1 missed · 1 wrong mark")).to_be_visible()
    expect(semantic_text(page, "In-app score: 98/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-symbol-scanner-result-en", evidence)


def timed(page, evidence):
    choose(page, "Timed rows")
    press(page, "Start session")
    expect(semantic_text(page, "Each row closes after 7.5 seconds.")).to_be_visible()
    press(page, "Begin scanning")
    expect(row_heading(page, 1, 4)).to_be_visible()
    first = scan(page, 6)[0][0]
    chosen = select(page, first)
    page.wait_for_timeout(2600)
    press(page, "Pause")
    expect(button(page, "Resume")).to_be_visible()
    page.reload(wait_until="domcontentloaded")
    enable_semantics(page)
    press(page, "Resume")
    expect(row_heading(page, 1, 4)).to_be_visible()
    expect(chosen).to_be_checked()
    started = time.monotonic()
    capture(page, button(page, "Next row"), "preview-symbol-scanner-timed-en", evidence)
    expect(row_heading(page, 2, 4)).to_be_visible(timeout=6500)
    remaining = time.monotonic() - started
    assert 2.0 <= remaining <= 6.5, remaining
    return remaining


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Bắt đầu quét")
    expect(page.get_by_role("heading", name="Hàng 1/2", exact=True)).to_be_visible()
    select(page, "Ký hiệu 1 · Vòng tròn có một chấm")
    select(page, "Ký hiệu 4 · Vòng tròn có một chấm")
    press(page, "Hàng tiếp theo")
    expect(page.get_by_role("heading", name="Hàng 2/2", exact=True)).to_be_visible()
    press(page, "Kết thúc quét")
    expect(page.get_by_role("heading", name="Xem lại các hàng đã quét", exact=True)).to_be_visible()
    view = " ".join(page.locator("body").aria_snapshot().split())
    assert "Ký hiệu 4 · Vòng tròn có một chấm · Tìm đúng mục tiêu" in view, view
    capture(page, button(page, "Kết thúc luyện tập"), "preview-symbol-scanner-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                elapsed = None
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 1230}, "light", english),
                    ("en-US", {"width": 1260, "height": 1050}, "light", timed),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=ATT06",
                    )
                    elapsed = run(page, evidence) or elapsed
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 39 matches, one wrong and one missed at 98/100. Timed row recovered then auto-advanced after {elapsed:.2f}s. Vietnamese blank row passed.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-attention-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-symbol-scanner")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="ATT06", title="Symbol Scanner", slug="symbol-scanner")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

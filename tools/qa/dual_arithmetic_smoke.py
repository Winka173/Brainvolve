"""Keep both running totals independently from the announced starts and choose each new total."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from color_rush_smoke import announced
from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page

def starts(page, lang):
    pattern = r"^A starts at (\d+), B starts at (\d+)$" if lang == "en" else r"^A bắt đầu từ (\d+), B bắt đầu từ (\d+)$"
    for t in page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
            .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())"""):
        if m := re.match(pattern, t):
            return [int(m.group(1)), int(m.group(2))]
    raise AssertionError("no starts")


def step(page, lang):
    prefix = "Total " if lang == "en" else "Tổng "
    text = announced(page, prefix)
    sep = " changes by " if lang == "en" else " thay đổi "
    stream, change = text.split(sep)
    return text, "AB".index(stream), int(change)


def options(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent).filter(t => /^\d+\. /.test(t))""")


def pick(page, value):
    labels = options(page)
    index = next(i for i, l in enumerate(labels) if l.split(". ", 1)[1] == str(value))
    return index, labels


def english(page, evidence):
    choose(page, "Advanced")
    choose(page, "Timed")
    press(page, "Start session")
    for block in range(1, 4):
        expect(page.get_by_role("heading", name=f"Block {block} of 3", exact=True)).to_be_visible()
        press(page, "Start block")
        totals = starts(page, "en")
        for position in range(1, 15):
            expect(semantic_text(page, f"Item {position} of 14")).to_be_visible()
            value, stream, change = step(page, "en")
            totals[stream] += change
            answer, labels = pick(page, totals[stream])
            if block == 1 and position == 3:
                expect(semantic_text(page, "Item 4 of 14")).to_be_visible(timeout=6000)
                continue
            if block == 1 and position == 5:
                answer = (answer + 1) % len(labels)
            if block == 1 and position == 7:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(semantic_text(page, "Item 7 of 14")).to_be_visible()
                assert step(page, "en")[0] == value
                capture(page, button(page, labels[0]), "preview-dual-arithmetic-recovered-en", evidence)
            if block == 2 and position <= 5:
                page.keyboard.press(str(answer + 1))
            else:
                press(page, labels[answer])
            if block == 2 and position == 6:
                capture(page, page.get_by_text(re.compile(r"^Item \d+ of 14$")).first, "preview-dual-arithmetic-item-en", evidence)
        if block == 1:
            expect(semantic_text(page, "12 correct · 1 wrong · 1 missed")).to_be_visible()
        press(page, "Next block" if block < 3 else "See results")
    expect(semantic_text(page, "In-app score: 95/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-dual-arithmetic-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Bắt đầu lượt")
    totals = starts(page, "vi")
    for position in range(1, 4):
        expect(semantic_text(page, f"Mục {position}/3")).to_be_visible()
        _, stream, change = step(page, "vi")
        totals[stream] += change
        answer, labels = pick(page, totals[stream])
        press(page, labels[answer])
    expect(semantic_text(page, "3 đúng · 0 sai · 0 bỏ lỡ")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-dual-arithmetic-practice-vi-dark", evidence)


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
                    ("vi-VN", {"width": 393, "height": 1000}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MUL06",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: forty-two timed Advanced steps answered from two independently kept "
                      "running totals, one timeout and one deliberate miss, mid-block reload, keyboard answers "
                      "and 95/100.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-multitask-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-dual-arithmetic")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MUL06", title="Dual Arithmetic", slug="dual-arithmetic")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

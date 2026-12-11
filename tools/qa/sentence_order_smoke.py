"""Rebuild each announced sentence from the authored accepted orders, read independently from the content file."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page

CONTENT = ROOT / "lib" / "games" / "language" / "sentence_order_content.dart"


def sentences(name):
    source = CONTENT.read_text(encoding="utf-8")
    block = re.search(name + r" = '''\n(.*?)'''", source, re.S).group(1)
    return [[[p.strip() for p in order.split("/")] for order in line.split("||")]
            for line in block.splitlines() if line.strip()]


SENTENCES = {"en": sentences("englishSentences"), "vi": sentences("vietnameseSentences")}


def offered(page, lang):
    labels = page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())""")
    for orders in SENTENCES[lang]:
        pieces = set(orders[0])
        shown = [l for l in labels if l in pieces]
        if len(shown) == len(pieces):
            return orders, shown
    raise AssertionError(("no sentence", labels))


def build(page, lang, wrong=False, keyboard=False, on_tap=None):
    orders, shown = offered(page, lang)
    target = list(reversed(orders[0])) if wrong else orders[-1]
    for i, piece in enumerate(target):
        if keyboard and i == 0:
            focus_with_tab(page, button(page, piece))
            page.keyboard.press("Enter")
        else:
            press(page, piece)
        expect(button(page, piece)).to_have_count(0)
        if on_tap:
            on_tap(i + 1)
    return orders


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    press(page, "English")
    expect(button(page, "Check sentence")).to_be_attached()
    for index in range(1, 11):
        expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
        expect(button(page, "Check sentence")).to_be_attached()
        if index == 1:
            def recover(taps):
                if taps == 2:
                    page.wait_for_timeout(400)
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    capture(page, button(page, "Take back last"), "preview-sentence-order-recovered-en", evidence)
            build(page, "en", wrong=True, on_tap=recover)
            press(page, "Check sentence")
            expect(page.get_by_role("heading", name="Not this one", exact=True)).to_be_visible()
        else:
            build(page, "en", keyboard=index == 2)
            press(page, "Check sentence")
            expect(page.get_by_role("heading", name="Correct", exact=True)).to_be_visible()
            if index == 2:
                capture(page, button(page, "Next round"), "preview-sentence-order-correct-en", evidence)
        press(page, "Next round" if index < 10 else "See results")
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-sentence-order-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Tiếng Việt")
    expect(button(page, "Kiểm tra câu")).to_be_attached()
    build(page, "vi")
    press(page, "Kiểm tra câu")
    expect(page.get_by_role("heading", name="Chính xác", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-sentence-order-practice-vi-dark", evidence)


def chrome(build_dir, evidence):
    handler = functools.partial(QuietHandler, directory=str(build_dir))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1100}, "light", english),
                    ("vi-VN", {"width": 393, "height": 1100}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=LAN06",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: ten announced Advanced English sentences rebuilt in the last accepted "
                      "order read independently from the content file, 90/100 after one deliberately reversed "
                      "sentence, keyboard tap and recovery; Vietnamese practice rebuilt from the Vietnamese list.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-language-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-sentence-order")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LAN06", title="Sentence Order", slug="sentence-order")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

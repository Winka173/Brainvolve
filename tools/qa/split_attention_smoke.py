"""Answer each announced pair of zones against each zone's own target, through timed blocks."""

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

NAMES = {"en": ["1. Left", "2. Right", "3. Neither", "4. Both"],
         "vi": ["1. Trái", "2. Phải", "3. Không vùng nào", "4. Cả hai"]}


def targets(page, lang):
    pattern = r"^Left watches (.+), right watches (.+)$" if lang == "en" else r"^Trái tìm (.+), phải tìm (.+)$"
    for t in page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
            .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())"""):
        if m := re.match(pattern, t):
            return m.groups()
    raise AssertionError("no targets")


def read(page, lang):
    prefix = "Left zone " if lang == "en" else "Vùng trái "
    text = announced(page, prefix)
    sep = ", right zone " if lang == "en" else ", vùng phải "
    left, right = text.split(sep)
    want_left, want_right = targets(page, lang)
    hit_left, hit_right = left == want_left, right == want_right
    answer = 3 if hit_left and hit_right else 0 if hit_left else 1 if hit_right else 2
    return text, answer


def english(page, evidence):
    choose(page, "Advanced")
    choose(page, "Timed")
    press(page, "Start session")
    for block in range(1, 4):
        expect(page.get_by_role("heading", name=f"Block {block} of 3", exact=True)).to_be_visible()
        press(page, "Start block")
        for position in range(1, 17):
            expect(semantic_text(page, f"Item {position} of 16")).to_be_visible()
            value, answer = read(page, "en")
            if block == 1 and position == 3:
                expect(semantic_text(page, "Item 4 of 16")).to_be_visible(timeout=5000)
                continue
            if block == 1 and position == 5:
                answer = (answer + 1) % 4
            if block == 1 and position == 7:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(semantic_text(page, "Item 7 of 16")).to_be_visible()
                assert read(page, "en")[0] == value
                capture(page, button(page, NAMES["en"][0]), "preview-split-attention-recovered-en", evidence)
            if block == 2 and position <= 5:
                page.keyboard.press(str(answer + 1))
            else:
                press(page, NAMES["en"][answer])
            if block == 2 and position == 6:
                capture(page, page.get_by_text(re.compile(r"^Item \d+ of 16$")).first, "preview-split-attention-item-en", evidence)
        if block == 1:
            expect(semantic_text(page, "14 correct · 1 wrong · 1 missed")).to_be_visible()
        press(page, "Next block" if block < 3 else "See results")
    expect(semantic_text(page, "In-app score: 96/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-split-attention-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Bắt đầu lượt")
    for position in range(1, 4):
        expect(semantic_text(page, f"Mục {position}/3")).to_be_visible()
        _, answer = read(page, "vi")
        press(page, NAMES["vi"][answer])
    expect(semantic_text(page, "3 đúng · 0 sai · 0 bỏ lỡ")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-split-attention-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=MUL02",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: forty-eight timed Advanced item pairs judged against each zone's "
                      "announced target, one timeout and one deliberate miss, mid-block reload, keyboard answers "
                      "and 96/100.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-multitask-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-split-attention")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MUL02", title="Split Attention", slug="split-attention")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

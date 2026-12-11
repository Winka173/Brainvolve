"""Answer each announced number by the rule its own cue names, through every switch."""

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

def read(page):
    text = announced(page, "Rule: ")
    rule, number = re.fullmatch(r"(size|parity)\. Number (\d+)\.", text).groups()
    number = int(number)
    answer = (0 if number <= 4 else 1) if rule == "size" else (0 if number % 2 else 1)
    return text, answer


def options(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent).filter(t => /^\\d+\\. /.test(t))""")


def english(page, evidence):
    choose(page, "Advanced")
    choose(page, "Timed")
    press(page, "Start session")
    for block in range(1, 4):
        expect(page.get_by_role("heading", name=f"Block {block} of 3", exact=True)).to_be_visible()
        press(page, "Start block")
        for position in range(1, 21):
            expect(semantic_text(page, f"Item {position} of 20")).to_be_visible()
            value, bin_ = read(page)
            labels = options(page)
            if block == 1 and position == 3:
                expect(semantic_text(page, "Item 4 of 20")).to_be_visible(timeout=5000)
                continue
            if block == 1 and position == 5:
                bin_ = (bin_ + 1) % len(labels)
            if block == 1 and position == 7:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(semantic_text(page, "Item 7 of 20")).to_be_visible()
                assert read(page)[0] == value
                capture(page, button(page, labels[0]), "preview-reflex-switch-recovered-en", evidence)
            if block == 2 and position <= 5:
                page.keyboard.press(str(bin_ + 1))
            else:
                press(page, labels[bin_])
            if block == 2 and position == 6:
                capture(page, page.get_by_text(re.compile(r"^Item \d+ of 20$")).first, "preview-reflex-switch-item-en", evidence)
        if block == 1:
            expect(semantic_text(page, "18 correct · 1 wrong · 1 missed")).to_be_visible()
        press(page, "Next block" if block < 3 else "See results")
    expect(semantic_text(page, "In-app score: 97/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-reflex-switch-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Bắt đầu lượt")
    for position in range(1, 5):
        expect(semantic_text(page, f"Mục {position}/4")).to_be_visible()
        rule, number = re.fullmatch(r"(độ lớn|chẵn lẻ)\. Số (\d+)\.", announced(page, "Luật: ")).groups()
        number = int(number)
        first = number <= 4 if rule == "độ lớn" else number % 2 == 1
        press(page, "1. Nhỏ · Lẻ" if first else "2. Lớn · Chẵn")
    expect(semantic_text(page, "4 đúng · 0 sai · 0 bỏ lỡ")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-reflex-switch-practice-vi-dark", evidence)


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
                    ("vi-VN", {"width": 393, "height": 900}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=SPD10",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: sixty timed Advanced numbers answered by each announced cue through ten "
                      "switches per block, one timeout and one deliberate miss, mid-block reload, keyboard answers "
                      "and 97/100.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-speed-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-reflex-switch")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPD10", title="Reflex Switch", slug="reflex-switch")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

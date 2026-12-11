"""Classify announced tokens under the timed window, including a pause, a timeout and keyboard answers."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page

NAMES = ["amber circle", "green triangle", "blue square", "rose diamond"]


def announced(page, prefix):
    """Text of the innermost semantics node that starts with [prefix]."""
    script = """prefix => {
        const texts = [...document.querySelectorAll('flt-semantics')]
            .map(node => node.getAttribute('aria-label') || node.textContent)
            .filter(text => text.startsWith(prefix));
        return texts.length ? texts[texts.length - 1] : null;
    }"""
    page.wait_for_function(script, arg=prefix)
    return page.evaluate(script, prefix)[len(prefix):]


def token(page):
    return announced(page, "Token: ")


def item_number(page):
    text = page.get_by_text(re.compile(r"^Item \d+ of \d+$")).and_(page.locator("flt-semantics span"))
    return tuple(map(int, re.findall(r"\d+", text.inner_text())))


def answer(page, name, keyboard=False):
    index = NAMES.index(name)
    before = item_number(page)
    if keyboard:
        page.keyboard.press(str(index + 1))
    else:
        press(page, f"{index + 1}. {name}")
    return before


def english(page, evidence):
    choose(page, "Advanced")
    choose(page, "Timed")
    press(page, "Start session")
    for block in range(1, 4):
        expect(page.get_by_role("heading", name=f"Block {block} of 3", exact=True)).to_be_visible()
        press(page, "Start block")
        for position in range(1, 21):
            expect(semantic_text(page, f"Item {position} of 20")).to_be_visible()
            name = token(page)
            if block == 1 and position == 3:
                expect(semantic_text(page, "Item 4 of 20")).to_be_visible(timeout=5000)
                continue
            if block == 1 and position == 5:
                name = NAMES[(NAMES.index(name) + 1) % 4]
            if block == 1 and position == 7:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(semantic_text(page, "Item 7 of 20")).to_be_visible()
                assert token(page) == name
                capture(page, button(page, f"1. {NAMES[0]}"), "preview-color-rush-recovered-en", evidence)
            answer(page, name, keyboard=block == 2 and position <= 5)
            if block == 2 and position == 2:
                capture(page, button(page, f"1. {NAMES[0]}"), "preview-color-rush-token-en", evidence)
        if block == 1:
            expect(semantic_text(page, "18 correct · 1 wrong · 1 missed")).to_be_visible()
        press(page, "Next block" if block < 3 else "See results")
    expect(semantic_text(page, "In-app score: 97/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-color-rush-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Bắt đầu lượt")
    names = ["tròn vàng", "tam giác xanh lá"]
    for position in range(1, 5):
        expect(semantic_text(page, f"Mục {position}/4")).to_be_visible()
        name = announced(page, "Thẻ: ")
        press(page, f"{names.index(name) + 1}. {name}")
    expect(semantic_text(page, "4 đúng · 0 sai · 0 bỏ lỡ")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-color-rush-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=SPD03",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: sixty timed Advanced tokens classified from their announced "
                      "category, one timeout and one deliberate miss, mid-block reload without losing the window, "
                      "keyboard answers and 97/100.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-speed-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-color-rush")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPD03", title="Color Rush", slug="color-rush")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

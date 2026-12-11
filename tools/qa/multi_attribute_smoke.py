"""Infer each feature's cycle from the announced row and pick the one card that fits the gap."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page


import itertools
import re as _re

CARD = {"en": r"(\d) (amber|green|blue|rose) (circle|triangle|square|diamond)s?",
        "vi": r"(\d) (hình tròn|hình tam giác|hình vuông|hình thoi) (vàng|xanh lá|xanh dương|hồng)"}
PREFIX = {"en": ("Card 1: ", "hidden token"), "vi": ("Thẻ 1: ", "thẻ bị ẩn")}


def card(text, lang):
    found = _re.search(CARD[lang], text).groups()
    if lang == "en":
        n, colour, shape = found
    else:
        n, shape, colour = found
    return (shape, colour, n)


def implied(values, gap):
    answers = set()
    for p in range(1, 4):
        classes = {}
        ok = True
        for i, v in enumerate(values):
            if i == gap:
                continue
            if classes.setdefault(i % p, v) != v:
                ok = False
        if ok:
            answers.add(classes.get(gap % p))
    assert len(answers) == 1 and None not in answers, (values, answers)
    return answers.pop()


def options(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent).filter(t => /^(Option|Phương án) \d+\. /.test(t))""")


def solve(page, lang="en"):
    prefix, blank = PREFIX[lang]
    text = prefix + announced(page, prefix)
    parts = [part.split(": ", 1)[1] for part in text.split("; ")]
    gap = parts.index(blank)
    cards = [None if p == blank else card(p, lang) for p in parts]
    want = tuple(implied([c[k] if c else None for c in cards], gap) for k in range(3))
    labels = options(page)
    good = [label for label in labels if card(label.split(". ", 1)[1], lang) == want]
    assert len(good) == 1, (text, labels, want)
    return text, good[0], [label for label in labels if label != good[0]]


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 13):
        expect(semantic_text(page, f"Round {index} of 12")).to_be_visible()
        row, answer, others = solve(page)
        choice = others[0] if index == 1 else answer
        if index == 2:
            focus_with_tab(page, button(page, choice))
            page.keyboard.press("Enter")
        else:
            press(page, choice)
        heading = "That token breaks the pattern" if index == 1 else "Pattern complete"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
            capture(page, button(page, "Next round"), "preview-multi-attribute-recovered-en", evidence)
        if index == 3:
            capture(page, button(page, "Next round"), "preview-multi-attribute-correct-en", evidence)
        press(page, "Next round" if index < 12 else "See results")
    expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-multi-attribute-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    _, answer, _ = solve(page, "vi")
    press(page, answer)
    expect(page.get_by_role("heading", name="Đã hoàn thành mẫu", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-multi-attribute-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1100}, "light", english),
                    ("vi-VN", {"width": 393, "height": 900}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=PAT15",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: twelve announced Advanced rows solved by inferring each feature's cycle around "
                      "a hidden card anywhere in the row, 92/100 after one deliberate miss, keyboard choice and recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-pattern-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-multi-attribute")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PAT15", title="Multi-Attribute Pattern", slug="multi-attribute")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

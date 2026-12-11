"""Enumerate every rule consistent with the announced cards and pick the one card all of them accept."""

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
PREFIX = {"en": ("Follow the rule: ", "Break the rule: "), "vi": ("Theo quy tắc: ", "Không theo quy tắc: ")}


def card(text, lang):
    found = _re.search(CARD[lang], text).groups()
    if lang == "en":
        n, colour, shape = found
    else:
        n, shape, colour = found
    return frozenset({"n" + n, "c" + colour, "s" + shape})


def rules(features, grammar):
    out = [(frozenset([f]), False) for f in features]
    if grammar >= 2:
        out += [(frozenset(p), False) for p in itertools.combinations(features, 2) if p[0][0] != p[1][0]]
    if grammar >= 3:
        out += [(frozenset(p), True) for p in itertools.combinations(features, 2)]
    return out


def holds(rule, labels):
    return any(f in labels for f in rule[0]) if rule[1] else all(f in labels for f in rule[0])


def options(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent).filter(t => /^(Option|Phương án) \d+\. /.test(t))""")


def solve(page, lang="en", grammar=3):
    follow_word, break_word = PREFIX[lang]
    text = follow_word + announced(page, follow_word)
    follow_text, break_text = text[len(follow_word):].split(". " + break_word)
    follow = [card(t, lang) for t in follow_text.split("; ")]
    breaks = [card(t, lang) for t in break_text.rstrip(".").split("; ")]
    labels = options(page)
    cards = [card(label.split(". ", 1)[1], lang) for label in labels]
    features = sorted({f for c in follow + breaks + cards for f in c} | {"n1", "n2", "n3"})
    consistent = [r for r in rules(features, grammar)
                  if all(holds(r, c) for c in follow) and not any(holds(r, c) for c in breaks)]
    good = [label for label, c in zip(labels, cards) if consistent and all(holds(r, c) for r in consistent)]
    assert len(good) == 1, (text, labels, len(consistent))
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
            capture(page, button(page, "Next round"), "preview-hidden-rule-recovered-en", evidence)
        if index == 3:
            capture(page, button(page, "Next round"), "preview-hidden-rule-correct-en", evidence)
        press(page, "Next round" if index < 12 else "See results")
    expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-hidden-rule-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    _, answer, _ = solve(page, "vi", 1)
    press(page, answer)
    expect(page.get_by_role("heading", name="Đã hoàn thành mẫu", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-hidden-rule-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=PAT12",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: twelve announced Advanced rule sets solved by enumerating every consistent "
                      "rule in the grammar, 92/100 after one deliberate miss, keyboard choice and recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-pattern-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-hidden-rule")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PAT12", title="Hidden Rule", slug="hidden-rule")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

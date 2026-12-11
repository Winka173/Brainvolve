"""Find every rule consistent with the announced examples, apply it to the last grid and pick the match."""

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

WORDS = {"en": ("Example 1: ", r"Example \d+: (.+?) becomes (.+?)\.", r"Last grid: (.+?)\.$"),
         "vi": ("Ví dụ 1: ", r"Ví dụ \d+: (.+?) thành (.+?)\.", r"Lưới cuối: (.+?)\.$")}


def parse(text):
    return tuple(tuple(row.split(", ")) for row in text.split("; "))


def fall(line, empty, to_end):
    filled = [v for v in line if v != empty]
    gap = [empty] * (len(line) - len(filled))
    return gap + filled if to_end else filled + gap


def ops(empty):
    def turn(m):
        return tuple(tuple(m[r][c] for r in reversed(range(len(m)))) for c in range(len(m)))
    def half(m):
        return tuple(tuple(reversed(row)) for row in reversed(m))
    def across(m):
        return tuple(tuple(reversed(row)) for row in m)
    def down(m):
        return tuple(reversed(m))
    def shift_right(m):
        return tuple((row[-1],) + row[:-1] for row in m)
    def shift_down(m):
        return (m[-1],) + m[:-1]
    def fall_down(m):
        cols = [fall([row[c] for row in m], empty, True) for c in range(len(m))]
        return tuple(tuple(col[r] for col in cols) for r in range(len(m)))
    def fall_left(m):
        return tuple(tuple(fall(list(row), empty, False)) for row in m)
    return [turn, half, across, down, shift_right, shift_down, fall_down, fall_left]


def options(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent).filter(t => /^(Option|Phương án) \d+\. /.test(t))""")


def solve(page, lang="en", depth=2, geometric_only=False):
    prefix, example_re, test_re = WORDS[lang]
    text = prefix + announced(page, prefix)
    pairs = [(parse(i), parse(o)) for i, o in _re.findall(example_re, text)]
    test = parse(_re.search(test_re, text).group(1))
    empty = "empty" if lang == "en" else "trống"
    catalog = ops(empty)[:4] if geometric_only else ops(empty)
    answers = set()
    for size in range(1, depth + 1):
        for seq in itertools.product(catalog, repeat=size):
            def apply(m):
                for f in seq:
                    m = f(m)
                return m
            if all(apply(i) == o for i, o in pairs):
                answers.add(apply(test))
    assert len(answers) == 1, (text, len(answers))
    want = "; ".join(", ".join(row) for row in answers.pop())
    labels = options(page)
    good = [label for label in labels if label.split(". ", 1)[1] == want]
    assert len(good) == 1, (text, labels)
    return text, good[0], [label for label in labels if label != good[0]]


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 11):
        expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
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
            capture(page, button(page, "Next round"), "preview-grid-transformation-recovered-en", evidence)
        if index == 3:
            capture(page, button(page, "Next round"), "preview-grid-transformation-correct-en", evidence)
        press(page, "Next round" if index < 10 else "See results")
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-grid-transformation-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    _, answer, _ = solve(page, "vi", 1, True)
    press(page, answer)
    expect(page.get_by_role("heading", name="Đã hoàn thành mẫu", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-grid-transformation-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=PAT11",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: ten announced Advanced grid puzzles solved by enumerating every one- and "
                      "two-step rule consistent with the examples, 90/100 after one deliberate miss, keyboard choice and recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-pattern-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-grid-transformation")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PAT11", title="Grid Transformation", slug="grid-transformation")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

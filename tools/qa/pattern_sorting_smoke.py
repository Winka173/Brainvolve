"""Sort the announced cards by the one feature that splits them evenly, tapping each card into its group."""

import argparse
import functools
import re
import threading
from collections import Counter
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page

LANG = {
    "en": (r"^Card (\d+): (\d) (\w+) (\w+?)s?, (not sorted|group \d)$", "not sorted", "group {}", False),
    "vi": (r"^Thẻ (\d+): (\d) (hình tròn|hình tam giác|hình vuông|hình thoi) (vàng|xanh lá|xanh dương|hồng), (chưa xếp|nhóm \d)$",
           "chưa xếp", "nhóm {}", True),
}


def cards(page, lang):
    pattern, *_ = LANG[lang]
    labels = page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent)""")
    found = []
    for label in labels:
        match = re.match(pattern, label)
        if match:
            found.append(match.groups())
    return sorted(found, key=lambda g: int(g[0]))


def plan(page, lang, groups):
    pattern, unsorted, group_word, shape_first = LANG[lang]
    rows = cards(page, lang)
    features = []
    for _, count, a, b, _ in rows:
        shape, colour = (a, b) if shape_first else (b, a)
        features.append((shape, colour, count))
    even = [k for k in range(3)
            if len(Counter(f[k] for f in features)) == groups
            and all(n * groups == len(features) for n in Counter(f[k] for f in features).values())]
    assert len(even) == 1, (features, even)
    order = []
    for f in features:
        if f[even[0]] not in order:
            order.append(f[even[0]])
    return rows, [order.index(f[even[0]]) + 1 for f in features]


def sort(page, lang, groups, wrong=False, keyboard=False, on_tap=None):
    _, unsorted, group_word, _ = LANG[lang]
    rows, targets = plan(page, lang, groups)
    taps = 0
    for (index, count, a, b, _), target in zip(rows, targets):
        if wrong and index == "1":
            target = target % groups + 1
        for label in range(target):
            current = unsorted if label == 0 else group_word.format(label)
            name = f"{'Card' if lang == 'en' else 'Thẻ'} {index}: {count} {a} {b}{'' if lang == 'vi' or count == '1' else 's'}, {current}"
            if keyboard:
                focus_with_tab(page, button(page, name))
                page.keyboard.press("Enter")
                keyboard = False
            else:
                press(page, name)
            taps += 1
            following = group_word.format(label + 1)
            word = 'Card' if lang == 'en' else 'Thẻ'
            plural = '' if lang == 'vi' or count == '1' else 's'
            expect(button(page, f"{word} {index}: {count} {a} {b}{plural}, {following}")).to_have_count(1)
            if on_tap:
                on_tap(taps)
    after = cards(page, lang)
    assert all(row[4] != unsorted for row in after), (targets, after)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        groups = 4
        expect(page.get_by_role("heading", name=f"Sort the cards into {groups} equal groups", exact=True)).to_be_visible()
        if index == 1:
            def recover(taps):
                if taps == 5:
                    page.wait_for_timeout(400)
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    capture(page, button(page, "Check groups"), "preview-pattern-sorting-recovered-en", evidence)
            sort(page, "en", groups, wrong=True, on_tap=recover)
        else:
            sort(page, "en", groups, keyboard=index == 2)
        press(page, "Check groups")
        heading = "Those groups don't match" if index == 1 else "Groups are right"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 2:
            capture(page, button(page, "Next round"), "preview-pattern-sorting-correct-en", evidence)
        press(page, "Next round" if index < 6 else "See results")
    expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-pattern-sorting-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    sort(page, "vi", 2)
    press(page, "Kiểm tra nhóm")
    expect(page.get_by_role("heading", name="Các nhóm đã đúng", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-pattern-sorting-practice-vi-dark", evidence)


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
                    ("vi-VN", {"width": 393, "height": 1000}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=PAT13",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: six announced Advanced sets of twelve cards sorted into four groups by "
                      "the one evenly splitting feature, 83/100 after one deliberately misplaced card, keyboard tap and "
                      "exact recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-pattern-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-pattern-sorting")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PAT13", title="Pattern Sorting", slug="pattern-sorting")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

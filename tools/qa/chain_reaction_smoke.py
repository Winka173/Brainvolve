"""Simulate every arrow arrangement of each announced chain board and turn the arrows to one that sets off all."""

import argparse
import functools
import itertools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page

STEPS = [(-1, 0), (0, 1), (1, 0), (0, -1)]
LANG = {
    "en": (r"^Element ([A-Z]) at row (\d+), column (\d+), points (up|right|down|left), (spark|turnable|fixed)$",
           ["up", "right", "down", "left"], "turnable",
           "Element {} at row {}, column {}, points {}, {}"),
    "vi": (r"^Phần tử ([A-Z]) ở hàng (\d+), cột (\d+), chỉ (lên|phải|xuống|trái), (tia lửa|xoay được|cố định)$",
           ["lên", "phải", "xuống", "trái"], "xoay được",
           "Phần tử {} ở hàng {}, cột {}, chỉ {}, {}"),
}


def board(page, lang):
    pattern, words, *_ = LANG[lang]
    found = {}
    for text in page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
            .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())"""):
        m = re.match(pattern, text)
        if m:
            found[m.group(1)] = ((int(m.group(2)) - 1, int(m.group(3)) - 1), words.index(m.group(4)), m.group(5), text)
    return [found[k] for k in sorted(found)]


def fired(cells, arrows, size):
    at = {cell: i for i, cell in enumerate(cells)}
    seen, current = {0}, 0
    while True:
        dr, dc = STEPS[arrows[current]]
        r, c = cells[current]
        hit = None
        while True:
            r, c = r + dr, c + dc
            if not (0 <= r < size and 0 <= c < size):
                break
            if (r, c) in at:
                hit = at[(r, c)]
                break
        if hit is None or hit in seen:
            return len(seen)
        seen.add(hit)
        current = hit


def solve(elements, size, turnable_word):
    cells = [e[0] for e in elements]
    free = [i for i, e in enumerate(elements) if e[2] == turnable_word]
    for combo in itertools.product(range(4), repeat=len(free)):
        arrows = [e[1] for e in elements]
        for i, d in zip(free, combo):
            arrows[i] = d
        if fired(cells, arrows, size) == len(cells):
            return arrows
    raise AssertionError("no arrangement")


def turn_to(page, lang, target, keyboard=False, on_tap=None):
    taps = 0
    for i, want in enumerate(target):
        while True:
            elements = board(page, lang)
            if elements[i][1] == want:
                break
            label = elements[i][3]
            if keyboard:
                focus_with_tab(page, button(page, label))
                page.keyboard.press("Enter")
                keyboard = False
            else:
                press(page, label)
            expect(button(page, label)).to_have_count(0)
            taps += 1
            if on_tap:
                on_tap(taps)


def english(page, evidence, size=6):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 6):
        expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
        elements = board(page, "en")
        target = solve(elements, size, "turnable")
        if index == 1:
            def recover(taps):
                if taps == 1:
                    page.wait_for_timeout(400)
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    capture(page, button(page, "Fire the spark"), "preview-chain-reaction-recovered-en", evidence)
            # Turn one turnable arrow a quarter on purpose, leaving the chain short.
            free = next(i for i, e in enumerate(elements) if e[2] == "turnable")
            wrong = [e[1] for e in elements]
            for _ in range(4):
                wrong[free] = (wrong[free] + 1) % 4
                if fired([e[0] for e in elements], wrong, size) < len(elements):
                    break
            turn_to(page, "en", wrong, on_tap=recover)
            press(page, "Fire the spark")
            expect(page.get_by_role("heading", name=re.compile(r"^Only \d+ of \d+ went off$"))).to_be_visible()
        else:
            turn_to(page, "en", target, keyboard=index == 2)
            press(page, "Fire the spark")
            expect(page.get_by_role("heading", name="Every element went off", exact=True)).to_be_visible()
            if index == 2:
                capture(page, button(page, "Next round"), "preview-chain-reaction-correct-en", evidence)
        press(page, "Next round" if index < 5 else "See results")
    expect(semantic_text(page, "In-app score: 80/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-chain-reaction-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    elements = board(page, "vi")
    turn_to(page, "vi", solve(elements, 3, "xoay được"))
    press(page, "Kích hoạt tia lửa")
    expect(page.get_by_role("heading", name="Mọi phần tử đã kích hoạt", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-chain-reaction-practice-vi-dark", evidence)


def chrome(build_dir, evidence):
    handler = functools.partial(QuietHandler, directory=str(build_dir))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1300}, "light", english),
                    ("vi-VN", {"width": 393, "height": 1200}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=PRB14",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: five announced eight-element Advanced boards solved by simulating "
                      "every arrow arrangement, 80/100 after one deliberately short chain, keyboard turn and exact "
                      "recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-problem-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-chain-reaction")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PRB14", title="Chain Reaction", slug="chain-reaction")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

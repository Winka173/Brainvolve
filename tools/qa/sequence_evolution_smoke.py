"""Track every announced marker across three steps, extend its move and colour cycle, and pick step 4."""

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


import re as _re

MARKER = {"en": (r"(amber|green|blue|rose) (circle|triangle|square|diamond) in slot (\d+)", False, "Step 1: ", r"Step \d+: (.+?)\.(?= Step|$)"),
          "vi": (r"(hình tròn|hình tam giác|hình vuông|hình thoi) (vàng|xanh lá|xanh dương|hồng) ở ô (\d+)", True, "Bước 1: ", r"Bước \d+: (.+?)\.(?= Bước|$)")}


def state(text, lang):
    pattern, shape_first, *_ = MARKER[lang]
    out = {}
    for a, b, slot in _re.findall(pattern, text):
        shape, colour = (a, b) if shape_first else (b, a)
        out[shape] = (int(slot), colour)
    return out


def options(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent).filter(t => /^(Option|Phương án) \d+\. /.test(t))""")


def solve(page, lang="en", slots=8):
    _, _, prefix, step_re = MARKER[lang]
    text = prefix + announced(page, prefix)
    steps = [state(chunk, lang) for chunk in _re.findall(step_re, text)]
    assert len(steps) == 3, text
    want = {}
    for shape in steps[0]:
        (s0, c0), (s1, c1), (s2, c2) = (step[shape] for step in steps)
        move = (s1 - s0) % slots
        assert (s2 - s1) % slots == move and c2 == c0, text
        want[shape] = ((s2 - 1 + move) % slots + 1, c1)
    labels = options(page)
    good = [label for label in labels if state(label, lang) == want]
    assert len(good) == 1, (text, labels)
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
            capture(page, button(page, "Next round"), "preview-sequence-evolution-recovered-en", evidence)
        if index == 3:
            capture(page, button(page, "Next round"), "preview-sequence-evolution-correct-en", evidence)
        press(page, "Next round" if index < 12 else "See results")
    expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-sequence-evolution-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    _, answer, _ = solve(page, "vi", 6)
    press(page, answer)
    expect(page.get_by_role("heading", name="Đã hoàn thành mẫu", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-sequence-evolution-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=PAT14",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: twelve announced Advanced sequences of three markers extended one step from "
                      "their moves and colour cycles, 92/100 after one deliberate miss, keyboard choice and recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-pattern-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-sequence-evolution")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PAT14", title="Sequence Evolution", slug="sequence-evolution")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

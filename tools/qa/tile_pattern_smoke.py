"""Pick the tile whose edges match every announced neighbour edge of the gap."""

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

WORDS = {"en": ("Gap at row ", r"top (.+?), right (.+?), bottom (.+?), left (.+?)\.$", "border, anything fits",
                r"^(Option \d+)\. Top (.+?), right (.+?), bottom (.+?), left (.+?)$"),
         "vi": ("Chỗ trống ở hàng ", r"trên (.+?), phải (.+?), dưới (.+?), trái (.+?)\.$", "mép sàn, cạnh nào cũng được",
                r"^(Phương án \d+)\. Trên (.+?), phải (.+?), dưới (.+?), trái (.+?)$")}


def options(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent).filter(t => /^(Option|Phương án) \d+\. /.test(t))""")


def solve(page, lang="en"):
    prefix, need_re, border, option_re = WORDS[lang]
    text = announced(page, prefix)
    needs = _re.search(need_re, text).groups()
    labels = options(page)
    good = []
    for label in labels:
        edges = _re.match(option_re, label).groups()[1:]
        if all(need == border or need == edge for need, edge in zip(needs, edges)):
            good.append(label)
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
            capture(page, button(page, "Next round"), "preview-tile-pattern-recovered-en", evidence)
        if index == 3:
            capture(page, button(page, "Next round"), "preview-tile-pattern-correct-en", evidence)
        press(page, "Next round" if index < 12 else "See results")
    expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-tile-pattern-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    _, answer, _ = solve(page, "vi")
    press(page, answer)
    expect(page.get_by_role("heading", name="Đã hoàn thành mẫu", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-tile-pattern-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=PAT09",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: twelve announced Advanced floors each had exactly one tile matching every "
                      "neighbour edge, 92/100 after one deliberate miss, keyboard choice and recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-pattern-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-tile-pattern")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PAT09", title="Tile Pattern", slug="tile-pattern")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

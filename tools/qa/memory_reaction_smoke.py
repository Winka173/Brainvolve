"""React to each announced arrow while remembering its symbol independently, then answer each recall question."""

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

LANG = {
    "en": (r"^Arrow (left|right) with (.+)$", r"^Which symbol came (?:with the last arrow|(\d+) arrows back)\?$", ["left", "right"]),
    "vi": (r"^Mũi tên (trái|phải) với (.+)$", r"^Ký hiệu nào đi kèm mũi tên cách đây (\d+) lượt\?$", ["trái", "phải"]),
}


def texts(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())""")


def read(page, lang):
    react_re, recall_re, sides = LANG[lang]
    for t in texts(page):
        if m := re.match(react_re, t):
            return t, ("react", sides.index(m.group(1)), m.group(2))
        if m := re.match(recall_re, t):
            return t, ("recall", int(m.group(1) or 1), None)
    raise AssertionError("no cue")


def options(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent).filter(t => /^\\d+\\. /.test(t))""")


def answer_for(page, cue, seen):
    kind, value, symbol = cue
    labels = options(page)
    if kind == "react":
        seen.append(symbol)
        return value, labels
    target = seen[-value]
    seen.clear()
    return next(i for i, l in enumerate(labels) if l.split(". ", 1)[1] == target), labels


def english(page, evidence):
    choose(page, "Advanced")
    choose(page, "Timed")
    press(page, "Start session")
    for block in range(1, 4):
        expect(page.get_by_role("heading", name=f"Block {block} of 3", exact=True)).to_be_visible()
        press(page, "Start block")
        seen = []
        for position in range(1, 21):
            expect(semantic_text(page, f"Item {position} of 20")).to_be_visible()
            value, cue = read(page, "en")
            answer, labels = answer_for(page, cue, seen)
            if block == 1 and position == 3:
                expect(semantic_text(page, "Item 4 of 20")).to_be_visible(timeout=5000)
                continue
            if block == 1 and position == 5:
                # Position 5 is a recall question; answer it wrongly on purpose.
                assert cue[0] == "recall", cue
                answer = (answer + 1) % len(labels)
            if block == 1 and position == 7:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(semantic_text(page, "Item 7 of 20")).to_be_visible()
                assert read(page, "en")[0] == value
                capture(page, button(page, labels[0]), "preview-memory-reaction-recovered-en", evidence)
            if block == 2 and position <= 5:
                page.keyboard.press(str(answer + 1))
            else:
                press(page, labels[answer])
            if block == 2 and position == 5:
                capture(page, page.get_by_text(re.compile(r"^Item \d+ of 20$")).first, "preview-memory-reaction-item-en", evidence)
        if block == 1:
            expect(semantic_text(page, "18 correct · 1 wrong · 1 missed")).to_be_visible()
        press(page, "Next block" if block < 3 else "See results")
    expect(semantic_text(page, "In-app score: 97/100")).to_be_visible()
    expect(semantic_text(page, "Reactions 47 of 48 · recall 11 of 12")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-memory-reaction-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Bắt đầu lượt")
    seen = []
    for position in range(1, 4):
        expect(semantic_text(page, f"Mục {position}/3")).to_be_visible()
        _, cue = read(page, "vi")
        answer, labels = answer_for(page, cue, seen)
        press(page, labels[answer])
    expect(semantic_text(page, "3 đúng · 0 sai · 0 bỏ lỡ")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-memory-reaction-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=MUL08",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: forty-eight timed Advanced arrows and twelve recall questions answered "
                      "from an independent symbol memory, one timeout and one deliberate recall miss, mid-block "
                      "reload, keyboard answers, 97/100 with reaction and recall scored separately.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-multitask-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-memory-reaction")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MUL08", title="Memory & Reaction", slug="memory-reaction")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

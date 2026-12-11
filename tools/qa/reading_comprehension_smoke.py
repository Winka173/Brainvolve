"""Answer each announced passage question from the authored answers, read independently from the content file."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page

CONTENT = ROOT / "lib" / "games" / "language" / "reading_comprehension_content.dart"


def facts(name):
    source = CONTENT.read_text(encoding="utf-8")
    block = re.search(name + r" = '''\n(.*?)'''", source, re.S).group(1)
    out = {}
    for line in block.splitlines():
        if "|" in line:
            word, answer = (part.strip() for part in line.split("|")[:2])
            assert word not in out, word
            out[word] = answer
    return out


FACTS = {"en": facts("englishInferences"), "vi": facts("vietnameseInferences")}


def options(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim()).filter(t => /^\\d+\\. /.test(t))""")


def question(page, lang):
    prefix = "Word: " if lang == "en" else "Từ: "
    page.get_by_text(re.compile('^' + prefix)).first.wait_for()
    labels = options(page)
    choices = [l.split(". ", 1)[1] for l in labels]
    texts = page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())""")
    word = next(t[len(prefix):] for t in texts if t.startswith(prefix))
    same = [i for i, c in enumerate(choices) if c == FACTS[lang][word]]
    assert len(same) == 1, (word, choices)
    return word, same[0], labels


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    press(page, "English")
    for index in range(1, 11):
        expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
        word, answer, labels = question(page, "en")
        if index == 1:
            answer = (answer + 1) % len(labels)
        if index == 3:
            page.wait_for_timeout(400)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(semantic_text(page, "Round 3 of 10")).to_be_visible()
            assert question(page, "en")[0] == word
            capture(page, button(page, labels[0]), "preview-reading-comprehension-recovered-en", evidence)
        if index == 2:
            focus_with_tab(page, button(page, labels[answer]))
            page.keyboard.press("Enter")
        else:
            press(page, labels[answer])
        heading = "Not this one" if index == 1 else "Correct"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 4:
            capture(page, button(page, "Next round"), "preview-reading-comprehension-correct-en", evidence)
        press(page, "Next round" if index < 10 else "See results")
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-reading-comprehension-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Tiếng Việt")
    _, answer, labels = question(page, "vi")
    press(page, labels[answer])
    capture(page, button(page, "Kết thúc luyện tập"), "preview-reading-comprehension-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=LAN09",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: ten announced Advanced English inference questions answered from answers read "
                      "independently from the content file, 90/100 after one deliberate miss, keyboard choice and "
                      "recovery; Vietnamese practice answered from the Vietnamese answers.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-language-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-reading-comprehension")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LAN09", title="Reading Comprehension", slug="reading-comprehension")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

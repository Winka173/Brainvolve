"""Complete each announced rhythm row by checking every measure against the repeating-group grammar."""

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


def choices(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent).filter(t => /^\\d+\\. /.test(t))""")


def solve(page, prefix="Measure 1: ", blank="hidden token", max_unit=3):
    text = "Measure 1: " + announced(page, prefix) if prefix == "Measure 1: " else prefix + announced(page, prefix)
    parts = [part.split(": ", 1)[1] for part in text.split("; ")]
    labels = choices(page)
    fits = []
    for label in labels:
        filled = [label.split(". ", 1)[1] if part == blank else part for part in parts]
        if any(all(filled[i] == filled[i % p] for i in range(len(filled)))
               for p in range(1, max_unit + 1) if 2 * p <= len(filled)):
            fits.append(label)
    assert len(fits) == 1, (parts, labels, fits)
    return text, fits[0], [label for label in labels if label != fits[0]]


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
            capture(page, button(page, "Next round"), "preview-rhythm-pattern-recovered-en", evidence)
        if index == 3:
            capture(page, button(page, "Next round"), "preview-rhythm-pattern-correct-en", evidence)
        press(page, "Next round" if index < 12 else "See results")
    expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-rhythm-pattern-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    _, answer, _ = solve(page, "Ô nhịp 1: ", "thẻ bị ẩn", 2)
    press(page, answer)
    expect(page.get_by_role("heading", name="Đã hoàn thành mẫu", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-rhythm-pattern-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=PAT04",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: twelve announced Advanced rhythm rows each had exactly one completing "
                      "measure under the grammar, 92/100 after one deliberate miss, keyboard choice and recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-pattern-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-rhythm-pattern")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PAT04", title="Rhythm Pattern", slug="rhythm-pattern")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

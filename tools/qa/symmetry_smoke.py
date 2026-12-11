"""Find the option that makes the announced figure symmetric, checked by independent reflection."""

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


AXES = {"vertical line": "v", "horizontal line": "h", "diagonal from top left to bottom right": "d",
        "đường thẳng đứng": "v", "đường nằm ngang": "h", "đường chéo từ trên trái xuống dưới phải": "d"}


def cells(text):
    return {tuple(int(v) - 1 for v in item.split("-")) for item in text.split()} if text else set()


def options(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent).filter(t => /\. (Adds cells|Thêm các ô): /.test(t))""")


def solve(page, prefix="Mirror line: ", size_hint=None):
    text = announced(page, prefix)
    axis_name, shown = text.split(". ", 1)
    shown = cells(shown.split(": ", 1)[1])
    axis = AXES[axis_name]
    labels = options(page)
    good = []
    for label in labels:
        filled = shown | cells(label.split(": ", 1)[1])
        n = max(max(r, c) for r, c in filled) + 1
        n = max(n, size_hint or 0)
        n = 6 if n > 4 else 4
        mirror = {"v": lambda r, c: (r, n - 1 - c), "h": lambda r, c: (n - 1 - r, c), "d": lambda r, c: (c, r)}[axis]
        if all(mirror(r, c) in filled for r, c in filled):
            good.append(label)
    assert len(good) == 1, (text, labels, good)
    return text, good[0], [label for label in labels if label != good[0]]


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 13):
        expect(semantic_text(page, f"Round {index} of 12")).to_be_visible()
        row, answer, others = solve(page, size_hint=6)
        choice = others[0] if index == 1 else answer
        if index == 2:
            focus_with_tab(page, button(page, choice))
            page.keyboard.press("Enter")
        else:
            press(page, choice)
        heading = "Not a mirror image" if index == 1 else "Perfect mirror image"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
            capture(page, button(page, "Next round"), "preview-symmetry-recovered-en", evidence)
        if index == 3:
            capture(page, button(page, "Next round"), "preview-symmetry-correct-en", evidence)
        press(page, "Next round" if index < 12 else "See results")
    expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-symmetry-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    _, answer, _ = solve(page, "Trục: ", 4)
    press(page, answer)
    expect(page.get_by_role("heading", name="Đối xứng hoàn hảo", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-symmetry-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=PAT05",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: twelve announced Advanced figures on three kinds of axis each had exactly one "
                      "completing option by independent reflection, 92/100 after one deliberate miss, keyboard choice and recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-pattern-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-symmetry")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PAT05", title="Symmetry", slug="symmetry")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

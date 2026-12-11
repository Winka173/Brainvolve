"""Fill each announced wallpaper gap by checking every patch against the two-way repeating grammar."""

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


def options(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent).filter(t => /\. (Top left to bottom right|Từ trên trái đến dưới phải): /.test(t))""")


def solve(page, prefix="Row 1: ", blank="hidden token", period=3):
    text = prefix + announced(page, prefix)
    rows = [part.split(": ", 1)[1].split(", ") for part in text.split("; ")]
    n = len(rows)
    holes = [(r, c) for r in range(n) for c in range(n) if rows[r][c] == blank]
    labels = options(page)
    good = []
    for label in labels:
        patch = label.split(": ", 1)[1].split(", ")
        grid = [row[:] for row in rows]
        for (r, c), value in zip(sorted(holes), patch):
            grid[r][c] = value
        if any(all(grid[r][c] == grid[r % py][c % px] for r in range(n) for c in range(n))
               for py in range(1, period + 1) for px in range(1, period + 1) if 2 * py <= n and 2 * px <= n):
            good.append(label)
    assert len(good) == 1, (text, labels, good)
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
            capture(page, button(page, "Next round"), "preview-pattern-completion-recovered-en", evidence)
        if index == 3:
            capture(page, button(page, "Next round"), "preview-pattern-completion-correct-en", evidence)
        press(page, "Next round" if index < 12 else "See results")
    expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-pattern-completion-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    _, answer, _ = solve(page, "Hàng 1: ", "thẻ bị ẩn", 2)
    press(page, answer)
    expect(page.get_by_role("heading", name="Đã hoàn thành mẫu", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-pattern-completion-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=PAT06",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: twelve announced Advanced wallpapers each had exactly one fitting patch "
                      "under the two-way grammar, 92/100 after one deliberate miss, keyboard choice and recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-pattern-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-pattern-completion")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PAT06", title="Pattern Completion", slug="pattern-completion")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

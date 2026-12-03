"""Read exact rational equivalences from the fraction and decimal labels."""

import argparse
import functools
import re
import threading
from fractions import Fraction
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page


NUMBER = r"\d+(?:(?: \d+)?/\d+|[.,]\d+)?"
CARD = re.compile(rf'button "(Card (\d+) · ({NUMBER}))"')


def exact(expression):
    return sum(Fraction(part.replace(",", ".")) for part in expression.split())


def panel(page):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    target = re.search(rf"Target · ({NUMBER})", snapshot)
    cards = CARD.findall(snapshot)
    assert target and len(cards) == 10, snapshot
    return target[1], [(label, value) for label, _, value in cards]


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 9):
        expect(semantic_text(page, f"Round {index} of 8")).to_be_visible()
        target, cards = panel(page)
        entire = exact(target)
        approved = [label for label, value in cards if exact(value) == entire]
        near = [label for label, value in cards if "." in value and exact(value) != entire]
        assert len(approved) == 3 and len(near) == 1
        assert any("." in value and exact(value) == entire for _, value in cards)
        if index == 1:
            focus_with_tab(page, button(page, near[0]))
            page.keyboard.press("Enter")
            expect(button(page, f"{near[0]} · Selected")).to_be_enabled()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(button(page, f"{near[0]} · Selected")).to_be_enabled()
            capture(page, button(page, "Check matches"), "preview-fraction-match-recovered-en", evidence)
        for choice in approved[1:] if index == 1 else approved:
            press(page, choice)
        press(page, "Check matches")
        if index == 1:
            expect(button(page, f"{near[0]} · Extra selection")).to_be_disabled()
            expect(button(page, f"{approved[0]} · Missed equivalent")).to_be_disabled()
            page.mouse.move(15, 60)
            capture(page, button(page, "Next round"), "preview-fraction-match-review-en", evidence)
        else:
            expect(semantic_text(page, "You found all the equivalent values.")).to_be_visible()
        press(page, "Next round" if index < 8 else "See results")
    expect(semantic_text(page, "In-app score: 88/100")).to_be_visible()
    expect(semantic_text(page, "Exact boards · 7/8. Equivalents found · 23. Missed · 1. Extra selections · 1.")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-fraction-match-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Thẻ 3 · 1,5")
    press(page, "Thẻ 2 · 7/4")
    press(page, "Kiểm tra các thẻ khớp")
    expect(button(page, "Thẻ 3 · 1,5 · Tương đương đã chọn")).to_be_disabled()
    expect(button(page, "Thẻ 1 · 6/4 · Bỏ lỡ giá trị tương đương")).to_be_disabled()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-fraction-match-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1030}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MAT09",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: eight independent exact rational sets, 88/100, near-decimal recovery, keyboard, and Vietnamese decimal comma.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-fraction-match")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT09", title="Fraction Match", slug="fraction-match")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

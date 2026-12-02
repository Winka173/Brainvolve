"""Evaluate displayed compound predicates without accessing the generator."""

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


SHAPES = r"Circle|Square|Triangle|Diamond"
TEXTURES = r"Outline|Stripes|Dots|Solid"
CARD = re.compile(rf'button "(Card (\d+) · ({SHAPES}) · ({TEXTURES}) · Quantity (\d))"')
RULES = {
    "Match both traits": lambda score: score == 2,
    "Match at least one trait": lambda score: score >= 1,
    "Match exactly one trait": lambda score: score == 1,
}


def expected_cards(page, card_count):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    mode = next(rule for rule in RULES if f'heading "{rule}"' in snapshot)
    shape = re.search(rf"Shape · ({SHAPES})", snapshot)[1]
    texture = re.search(rf"Texture · ({TEXTURES})", snapshot)[1]
    forbidden = re.search(r"Exclude quantity (\d+)", snapshot)
    excluded = int(forbidden[1]) if forbidden else None
    cards = CARD.findall(snapshot)
    assert len(cards) == card_count, snapshot
    good = []
    bad = []
    for title, index, card_shape, card_texture, quantity in cards:
        card = (title, int(index), int(quantity))
        passes = RULES[mode](int(card_shape == shape) + int(card_texture == texture))
        (good if passes and card[2] != excluded else bad).append(card)
    return mode, excluded, good, bad


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    forms = set()
    for round_no in range(1, 7):
        expect(semantic_text(page, f"Round {round_no} of 6")).to_be_visible()
        mode, excluded, good, bad = expected_cards(page, 15)
        forms.add(mode)
        assert excluded in (1, 2, 3) and len(good) == 6
        if round_no == 1:
            distractor = next(title for title, _, n in bad if n == excluded)
            focus_with_tab(page, button(page, distractor))
            page.keyboard.press("Enter")
            expect(button(page, f"{distractor} · Selected")).to_be_enabled()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(button(page, f"{distractor} · Selected")).to_be_enabled()
            capture(page, button(page, "Check selection"), "preview-visual-filter-recovered-en", evidence)
            omitted = good[0][0]
            choices = good[1:]
        else:
            choices = good
        for title, _, _ in choices:
            press(page, title)
            expect(button(page, f"{title} · Selected")).to_be_enabled()
        press(page, "Check selection")
        if round_no == 1:
            expect(button(page, f"{distractor} · Extra mark")).to_be_disabled()
            expect(button(page, f"{omitted} · Missed match")).to_be_disabled()
            page.mouse.move(25, 80)
            capture(page, button(page, "Next round"), "preview-visual-filter-review-en", evidence)
        press(page, "Next round" if round_no < 6 else "See results")
    assert forms == {"Match at least one trait", "Match exactly one trait"}
    expect(semantic_text(page, "In-app score: 97/100")).to_be_visible()
    expect(semantic_text(page, "Matches found · 35. Missed · 1. Extra marks · 1.")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-visual-filter-result-en", evidence)
    press(page, "Set up a new session")
    choose(page, "Starter")
    press(page, "Start session")
    expect(semantic_text(page, "Round 1 of 4")).to_be_visible()
    mode, excluded, good, _ = expected_cards(page, 8)
    assert mode == "Match both traits" and excluded is None and len(good) == 3
    for title, _, _ in good:
        press(page, title)
    press(page, "Check selection")
    expect(semantic_text(page, "Matches found · 3. Missed · 0. Extra marks · 0.")).to_be_visible()
    page.mouse.move(25, 80)
    capture(page, button(page, "Next round"), "preview-visual-filter-conjunction-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Thẻ 2 · Hình vuông · Sọc · Số lượng 2")
    press(page, "Thẻ 3 · Hình tròn · Chấm · Số lượng 3")
    press(page, "Kiểm tra lựa chọn")
    expect(semantic_text(page, "Khớp đã chọn · 1. Bỏ lỡ · 1. Chọn thừa · 1.")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-visual-filter-practice-vi-dark", evidence)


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
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=ATT14",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: seven independent compound-rule boards, conjunction and both OR variants, 97/100 with one miss and one false mark, keyboard, exact draft recovery, Vietnamese review.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-attention-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-visual-filter")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="ATT14", title="Visual Filter", slug="visual-filter")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

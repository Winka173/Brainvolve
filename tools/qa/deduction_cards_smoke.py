"""Derive the correct survivors from the visible clues and attributes."""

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


SHAPES = r"Circle|Square|Triangle"
TEXTURES = r"Outline|Stripes|Dots"
CARD = re.compile(fr'^Card (\d+) · ([1-3]) × ({SHAPES}) · ({TEXTURES}) · (single|double) frame$')


def visible_cards(page):
    cards = {}
    for node in page.get_by_role("button", name=re.compile(r"^Card \d+ · ")).all():
        text = node.get_attribute("aria-label") or node.inner_text().strip()
        match = CARD.fullmatch(text)
        assert match, text
        index, quantity, shape, texture, frame = match.groups()
        cards[int(index)] = (text, int(quantity), shape, texture, frame)
    assert cards
    return cards


def predicate(page):
    view = page.locator("body").aria_snapshot()
    if match := re.search(fr"Keep cards showing ({SHAPES}) or a (single|double) frame\.", view):
        return lambda card: card[2] == match[1] or card[4] == match[2]
    if match := re.search(r"Keep cards with exactly ([1-3]) symbols\.", view):
        return lambda card: card[1] == int(match[1])
    if match := re.search(fr"Keep cards with the ({TEXTURES}) texture\.", view):
        return lambda card: card[3] == match[1]
    if match := re.search(r"Eliminate cards with a (single|double) frame\.", view):
        return lambda card: card[4] != match[1]
    raise AssertionError(view)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    total = hits = 0
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        survivors = None
        for clue in range(1, 5):
            expect(page.get_by_role("heading", name=f"Clue {clue} of 4", exact=True)).to_be_visible()
            cards = visible_cards(page)
            if survivors is not None:
                assert set(cards) == survivors
            keep = predicate(page)
            survivors = {key for key, card in cards.items() if keep(card)}
            discard = [key for key in cards if key not in survivors]
            assert discard and survivors
            exam = (index, clue) == (1, 1)
            chosen = discard + ([min(survivors)] if exam else [])
            check = button(page, "Check eliminations")
            expect(check).to_be_disabled()
            if exam:
                capture(page, check, "preview-deduction-cards-board-en", evidence)
            for position, card in enumerate(chosen, start=1):
                press(page, cards[card][0])
                expect(semantic_text(page, f"{position} of {len(cards)} cards marked")).to_be_visible()
                if (index, clue, position) == (1, 2, 1):
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    expect(semantic_text(page, f"1 of {len(cards)} cards marked")).to_be_visible()
                    assert visible_cards(page) == cards
                    expect(page.get_by_role("heading", name="Clue 2 of 4", exact=True)).to_be_visible()
                    capture(page, check, "preview-deduction-cards-recovered-en", evidence)
            press(page, "Check eliminations")
            actual = len(cards) - exam
            hits += actual
            total += len(cards)
            expect(semantic_text(page, f"{actual} of {len(cards)} decisions correct")).to_be_visible()
            if clue < 4:
                press(page, "Next clue")
            else:
                assert len(survivors) == 1
                assert "Target card ·" in page.locator("body").aria_snapshot()
                press(page, "Next round" if index < 6 else "See results")
    assert (hits, total) == (167, 168)
    expect(semantic_text(page, "In-app score: 99/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-deduction-cards-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Thẻ 1 · 1 × Hình vuông · Viền · khung đơn")
    press(page, "Thẻ 3 · 1 × Hình tròn · Viền · khung đơn")
    press(page, "Kiểm tra các thẻ đã loại")
    expect(semantic_text(page, "Đúng 2/4 quyết định")).to_be_visible()
    press(page, "Manh mối tiếp theo")
    expect(button(page, "Thẻ 3 · 1 × Hình tròn · Viền · khung đơn")).to_be_visible()
    press(page, "Thẻ 2 · 2 × Hình tròn · Viền · khung đơn")
    press(page, "Kiểm tra các thẻ đã loại")
    expect(semantic_text(page, "Đúng 2/2 quyết định")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-deduction-cards-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 1140}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=LOG11",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 167/168 decisions at 99/100, genuine clue eliminations, recovered selection and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-deduction-cards")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG11", title="Deduction Cards", slug="deduction-cards")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

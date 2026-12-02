"""Follow the visible criterion on each trial and verify previous-rule interference."""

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


CUE = re.compile(r'heading "Match (Shape|Texture|Quantity|Frame) · ([^"]+)"')
CARD = re.compile(r'button "(Card (\d+) · ([^·"]+) · ([^·"]+) · Quantity (\d) · Frame (Single|Double))"')


def board(page):
    view = " ".join(page.locator("body").aria_snapshot().split())
    prompt = CUE.search(view)
    cards = [
        (label, int(number), {"Shape": shape, "Texture": texture, "Quantity": quantity, "Frame": frame})
        for label, number, shape, texture, quantity, frame in CARD.findall(view)
    ]
    assert prompt and len(cards) == 10, view
    return prompt.groups(), cards, view


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    previous = None
    switched_count = 0
    did_miss = False
    for index in range(1, 15):
        expect(semantic_text(page, f"Round {index} of 14")).to_be_visible()
        (rule, wanted), cards, view = board(page)
        changed = previous is not None and rule != previous[0]
        assert ("Criterion changed" in view) == changed, view
        correct = [item for item in cards if item[2][rule] == wanted]
        assert len(correct) == 1, correct
        selected = correct[0]
        mistake = changed and not did_miss
        if changed:
            switched_count += 1
            alternatives = [item for item in cards if item[2][previous[0]] == previous[1]]
            assert len(alternatives) == 1 and alternatives[0] != correct[0], (previous, alternatives)
            if mistake:
                selected = alternatives[0]
                did_miss = True
                capture(page, button(page, selected[0]), "preview-focus-shift-cue-en", evidence)
        press(page, selected[0])
        expect(semantic_text(page, f"Answer · Card {correct[0][1]}")).to_be_visible()
        if mistake:
            explanation = f"Your card matched the previous criterion · {previous[0]} = {previous[1]}."
            expect(semantic_text(page, explanation)).to_be_visible()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(semantic_text(page, explanation)).to_be_visible()
            reopened = " ".join(page.locator("body").aria_snapshot().split())
            assert f"{selected[0]} · Incorrect choice" in reopened, reopened
            assert f"{correct[0][0]} · Correct card" in reopened, reopened
            capture(page, button(page, "Next round"), "preview-focus-shift-recovered-en", evidence)
        press(page, "Next round" if index < 14 else "See results")
        previous = (rule, wanted)
    assert switched_count == 10 and did_miss
    expect(semantic_text(page, "In-app score: 93/100")).to_be_visible()
    expect(semantic_text(page, "Switched · 9/10. Repeated or first · 4/4.")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-focus-shift-result-en", evidence)


def practice_card(page, prefix):
    control = page.get_by_role("button", name=re.compile("^" + re.escape(prefix)))
    expect(control).to_be_visible()
    label = control.get_attribute("aria-label") or control.inner_text().strip()
    press(page, label)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    expect(page.get_by_role("heading", name="Khớp Hình dạng · Hình vuông", exact=True)).to_be_visible()
    practice_card(page, "Thẻ 2 · Hình vuông")
    press(page, "Vòng tiếp theo")
    expect(page.get_by_role("heading", name="Khớp Họa tiết · Sọc", exact=True)).to_be_visible()
    practice_card(page, "Thẻ 3 · Hình vuông")
    expect(semantic_text(page, "Thẻ đã chọn khớp tiêu chí trước · Hình dạng = Hình vuông.")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-focus-shift-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 1120}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=ATT07",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 10 explicit switches, 9/10 switched and 4/4 other at 93/100, exact review recovery and Vietnamese feedback.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-attention-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-focus-shift")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="ATT07", title="Focus Shift", slug="focus-shift")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

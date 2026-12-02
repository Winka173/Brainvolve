"""Judge each rendered cue using the announced arrow or dot rule."""

import argparse
import functools
import re
import threading
import time
from collections import Counter
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


ARROW = re.compile(r"Arrow points (Left|Right)")
DOTS = re.compile(r"(Left|Right) cluster · (\d+) dots")
TASKS = {"Follow the arrow": "arrow", "Choose more dots": "dots"}


def rule(page):
    snapshot = page.locator("body").aria_snapshot()
    return next(value for name, value in TASKS.items() if f'heading "{name}"' in snapshot)


def read_card(page):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    arrow = ARROW.search(snapshot)
    dots = {side: int(count) for side, count in DOTS.findall(snapshot)}
    assert arrow and set(dots) == {"Left", "Right"} and dots["Left"] != dots["Right"], snapshot
    return arrow[1], dots


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    previous = None
    wrong = False
    counts = Counter()
    for index in range(1, 17):
        expect(semantic_text(page, f"Round {index} of 16")).to_be_visible()
        current = rule(page)
        assert current != previous
        assert ("Rule changed" in page.locator("body").aria_snapshot()) == (previous is not None)
        assert not ARROW.search(page.locator("body").aria_snapshot())
        press(page, "Show card")
        expect(button(page, "Left")).to_be_enabled()
        arrow, dots = read_card(page)
        larger = max(dots, key=dots.get)
        answer = arrow if current == "arrow" else larger
        conflict = arrow != larger
        counts[(current, answer, conflict)] += 1
        mistake = current == "dots" and conflict and not wrong
        if mistake:
            capture(page, button(page, arrow), "preview-attention-switch-conflict-en", evidence)
            page.keyboard.press("Arrow" + arrow)
            wrong = True
        else:
            press(page, answer)
        expect(semantic_text(page, f"Correct side · {answer}")).to_be_visible()
        if mistake:
            explanation = f"The arrow points {arrow}. The larger cluster is on the {larger}."
            expect(semantic_text(page, explanation)).to_be_visible()
            expect(semantic_text(page, f"You chose {arrow}.")).to_be_visible()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            assert rule(page) == current and read_card(page) == (arrow, dots)
            expect(semantic_text(page, explanation)).to_be_visible()
            capture(page, button(page, "Next round"), "preview-attention-switch-recovered-en", evidence)
        press(page, "Next round" if index < 16 else "See results")
        previous = current
    assert wrong and set(counts.values()) == {2} and len(counts) == 8
    expect(semantic_text(page, "In-app score: 94/100")).to_be_visible()
    expect(semantic_text(page, "Arrow · 8/8. Dots · 7/8. Conflicts · 7/8. Timeouts · 0.")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-attention-switch-result-en", evidence)


def timed(page, evidence):
    choose(page, "Timed")
    press(page, "Start session")
    expect(semantic_text(page, "Choose within 4.8 seconds of seeing the card.")).to_be_visible()
    task = rule(page)
    press(page, "Show card")
    expect(button(page, "Left")).to_be_enabled()
    card = read_card(page)
    page.wait_for_timeout(1400)
    press(page, "Pause")
    expect(button(page, "Resume")).to_be_visible()
    page.reload(wait_until="domcontentloaded")
    enable_semantics(page)
    page.wait_for_timeout(2000)
    assert not ARROW.search(page.locator("body").aria_snapshot())
    resumed = time.monotonic()
    press(page, "Resume")
    expect(button(page, "Left")).to_be_enabled()
    assert rule(page) == task and read_card(page) == card
    expect(semantic_text(page, "Time expired.")).to_be_visible(timeout=4500)
    elapsed = time.monotonic() - resumed
    assert 2.2 <= elapsed <= 4.25, elapsed
    expect(button(page, "Left")).to_have_count(0)
    capture(page, button(page, "Next round"), "preview-attention-switch-timed-en", evidence)
    print(f"Resumed cue expired after {elapsed:.2f}s.")


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    expect(page.get_by_role("heading", name="Theo hướng mũi tên", exact=True)).to_be_visible()
    press(page, "Hiện thẻ")
    press(page, "Trái")
    press(page, "Vòng tiếp theo")
    expect(page.get_by_role("heading", name="Chọn bên nhiều chấm hơn", exact=True)).to_be_visible()
    press(page, "Hiện thẻ")
    press(page, "Trái")
    expect(semantic_text(page, "Bên đúng · Phải")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-attention-switch-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 900}, "light", english),
                    ("en-US", {"width": 1150, "height": 900}, "light", timed),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=ATT15",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 16 independently graded alternating cues, 94/100, exact split results, competing cue recovery, deadline and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-attention-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-attention-switch")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="ATT15", title="Attention Switch", slug="attention-switch")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

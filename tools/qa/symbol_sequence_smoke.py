"""Derive the next transformation from rendered symbols and verify recovery."""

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


SHAPES = ("Circle", "Square", "Triangle", "Diamond")
DIRECTIONS = ("up", "right", "down", "left")
TRAITS = r"(Circle|Square|Triangle|Diamond), (Outline|Solid), pointing (up|right|down|left)"
SYMBOL = re.compile(fr"Symbol (\d+) · {TRAITS}")


def expected_symbol(page, period):
    view = page.locator("body").aria_snapshot()
    shown = sorted(SYMBOL.findall(view), key=lambda line: int(line[0]))
    assert len(shown) in (8, 9), view
    assert [int(item[0]) for item in shown] == list(range(1, len(shown) + 1))
    traits = [(SHAPES.index(shape), fill == "Solid", DIRECTIONS.index(direction))
              for _, shape, fill, direction in shown]
    moves = {}
    for index, (before, after) in enumerate(zip(traits, traits[1:])):
        delta = ((after[0] - before[0]) % 4, before[1] != after[1], (after[2] - before[2]) % 4)
        assert moves.setdefault(index % period, delta) == delta, (view, moves)
    shift, invert, turn = moves[(len(traits) - 1) % period]
    shape, fill, direction = traits[-1]
    return f"{SHAPES[(shift + shape) % 4]}, {'Solid' if fill != invert else 'Outline'}, pointing {DIRECTIONS[(turn + direction) % 4]}"


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 11):
        expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
        expect(semantic_text(page, "The transformations repeat every 3 steps.")).to_be_visible()
        options = page.get_by_role("button", name=re.compile(fr"^{TRAITS}$"))
        expect(options).to_have_count(5)
        answer = expected_symbol(page, period=3)
        expect(button(page, answer)).to_be_enabled()
        observed = [item.get_attribute("aria-label") or item.inner_text().strip()
                    for item in options.all()]
        assert len(set(observed)) == 5 and answer in observed, observed
        if index == 1:
            capture(page, button(page, answer), "preview-symbol-sequence-board-en", evidence)
        pick = next(option for option in observed if option != answer) if index == 1 else answer
        press(page, pick)
        expected_review = f"Next symbol · {answer}"
        expect(semantic_text(page, expected_review)).to_be_visible()
        if index == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(semantic_text(page, expected_review)).to_be_visible()
            expect(semantic_text(page, f"Your symbol · {pick}")).to_be_visible()
            assert expected_symbol(page, period=3) == answer
            capture(page, button(page, "Next round"), "preview-symbol-sequence-recovered-en", evidence)
        press(page, "Next round" if index < 10 else "See results")
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-symbol-sequence-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Hình tam giác, Tô kín, hướng lên")
    expect(semantic_text(page, "Ký hiệu tiếp theo · Hình tam giác, Viền, hướng lên")).to_be_visible()
    expect(semantic_text(page, "Phép biến đổi tiếp theo · xoay phải 90 độ")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-symbol-sequence-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 850}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=LOG03",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 9/10 at 90/100, independent three-step transformation proof, exact review reload and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-symbol-sequence")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG03", title="Symbol Sequence", slug="symbol-sequence")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

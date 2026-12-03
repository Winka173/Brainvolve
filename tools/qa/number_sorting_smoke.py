"""Check exact order using only the values displayed on rendered sorting cards."""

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


def card(index, value):
    return f"Position {index} · {value}"


def values(page):
    matches = re.findall(r"Position (\d+) · (−?[\d./]+)", page.locator("body").aria_snapshot())
    assert len(matches) == 9, matches
    assert sorted(int(index) for index, _ in matches) == list(range(1, 10))
    return [value for _, value in sorted(matches, key=lambda entry: int(entry[0]))]


def fraction(label):
    return Fraction(label.replace("−", "-"))


def wait_order(page, order):
    for index, value in enumerate(order, start=1):
        expect(page.get_by_label(card(index, value), exact=True)).to_be_visible()


def drag_second_forward(page, order):
    def center(label):
        bbox = page.get_by_label(label, exact=True).bounding_box()
        return bbox["x"] + 24, bbox["y"] + bbox["height"] / 2

    x, y = center(card(2, order[1]))
    _, start_y = center(card(1, order[0]))
    page.mouse.move(x, y)
    page.mouse.down()
    page.mouse.move(x, start_y - 14, steps=12)
    page.mouse.up()
    order[0], order[1] = order[1], order[0]
    wait_order(page, order)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for stage in range(1, 9):
        expect(semantic_text(page, f"Round {stage} of 8")).to_be_visible()
        expect(page.get_by_label(re.compile(r"^Position 9 · "))).to_be_visible()
        visible_order = values(page)
        assert len({fraction(value) for value in visible_order}) == 8
        if stage == 1:
            drag_second_forward(page, visible_order)
            control = f"Move {visible_order[2]} earlier"
            focus_with_tab(page, button(page, control))
            page.keyboard.press("Enter")
            visible_order[1], visible_order[2] = visible_order[2], visible_order[1]
            wait_order(page, visible_order)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            wait_order(page, visible_order)
            capture(page, button(page, "Check order"), "preview-number-sorting-recovered-en", evidence)
            rationals = [fraction(value) for value in visible_order]
            inversions = sum(a > b for index, a in enumerate(rationals) for b in rationals[index + 1:])
            assert inversions > 0
            press(page, "Check order")
            expect(page.get_by_role("heading", name=f"Out-of-order pairs · {inversions}", exact=True)).to_be_visible()
            capture(page, button(page, "Next round"), "preview-number-sorting-review-en", evidence)
        else:
            # Use a different tie-order policy in successive rounds.
            target = sorted(visible_order if stage % 2 == 0 else visible_order[::-1], key=fraction)
            for destination, value in enumerate(target):
                index = visible_order.index(value)
                while index > destination:
                    press(page, f"Move {value} earlier")
                    visible_order[index - 1], visible_order[index] = visible_order[index], visible_order[index - 1]
                    expect(page.get_by_label(card(index, value), exact=True)).to_be_visible()
                    index -= 1
            press(page, "Check order")
            expect(page.get_by_role("heading", name="Every value is in order", exact=True)).to_be_visible()
        press(page, "Next round" if stage < 8 else "See results")
    expect(semantic_text(page, "In-app score: 88/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-number-sorting-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    expect(page.get_by_label("Vị trí 1 · 0,6", exact=True)).to_be_visible()
    press(page, "Đưa −1 lên")
    press(page, "Đưa −1 lên")
    expect(page.get_by_label("Vị trí 1 · −1", exact=True)).to_be_visible()
    press(page, "Kiểm tra thứ tự")
    expect(semantic_text(page, "Một thứ tự đúng")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-number-sorting-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1020}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MAT14",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: eight independently ordered boards, exact rational ties, 88/100, drag, keyboard, exact permutation recovery and Vietnamese commas.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-number-sorting")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT14", title="Number Sorting", slug="number-sorting")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

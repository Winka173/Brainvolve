"""Independently evaluate the rendered sets and check exact grading."""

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


FORMULA = re.compile(r"Expression · ([UABC()∪∩−△\s]+?) · ")
SET = re.compile(r"\b([ABC]) = \{([\d,\s]+)\}")
ELEMENT = re.compile(r'checkbox "Element (\d+)"')
TOKEN = re.compile(r"[UABC()∪∩−△]")
OPERATOR = {
    "∪": set.union,
    "∩": set.intersection,
    "−": set.difference,
    "△": set.symmetric_difference,
}


def evaluate(expression, sets):
    tokens = iter(TOKEN.findall(expression))

    def term():
        token = next(tokens)
        if token != "(":
            return sets[token]
        left = term()
        operator = next(tokens)
        right = term()
        assert next(tokens) == ")"
        return OPERATOR[operator](left, right)

    answer = term()
    assert next(tokens, None) is None, expression
    return answer


def solve(page):
    view = page.locator("body").aria_snapshot()
    formula = FORMULA.search(view)
    assert formula, view
    sets = {key: {int(value) for value in values.split(",")} for key, values in SET.findall(view)}
    assert set(sets) == set("ABC"), view
    sets["U"] = {int(element) for element in ELEMENT.findall(view)}
    assert len(sets["U"]) == 12, view
    return formula[1], sets, evaluate(formula[1], sets)


def notation(elements):
    return "{" + ", ".join(str(value) for value in sorted(elements)) + "}" if elements else "∅"


def select(page, label):
    control = page.get_by_role("checkbox", name=label, exact=True)
    expect(control).to_be_visible()
    expect(control).to_be_enabled()
    control.scroll_into_view_if_needed()
    bounds = control.bounding_box()
    assert bounds, label
    page.mouse.click(bounds["x"] + bounds["width"] / 2, bounds["y"] + bounds["height"] / 2)
    expect(control).to_be_checked()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 11):
        expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
        expression, sets, target = solve(page)
        chosen = set()
        if index == 1:
            press(page, "Set notation")
            expect(semantic_text(page, "U contains every element shown in the selection area.")).to_be_visible()
            press(page, "Set notation")
            capture(page, button(page, "Check set"), "preview-set-theory-board-en", evidence)
            extra = min(sets["U"] - target)
            select(page, f"Element {extra}")
            expect(semantic_text(page, "1 selected")).to_be_visible()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(semantic_text(page, "1 selected")).to_be_visible()
            assert solve(page) == (expression, sets, target)
            expect(page.get_by_role("checkbox", name=f"Element {extra}", exact=True)).to_be_checked()
            chosen.add(extra)
            capture(page, button(page, "Check set"), "preview-set-theory-recovered-en", evidence)
        for element in sorted(target, reverse=True):
            select(page, f"Element {element}")
            chosen.add(element)
            expect(semantic_text(page, f"{len(chosen)} selected")).to_be_visible()
        press(page, "Check set")
        expect(page.get_by_role("heading", name=f"Correct set · {notation(target)}", exact=True)).to_be_visible()
        view = page.locator("body").aria_snapshot()
        assert f"You selected · {notation(chosen)}" in view, view
        if index == 1:
            assert f"Element {extra} · Extra" in view, view
            capture(page, button(page, "Next round"), "preview-set-theory-graded-en", evidence)
        press(page, "Next round" if index < 10 else "See results")
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-set-theory-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    select(page, "Phần tử 3")
    select(page, "Phần tử 5")
    expect(semantic_text(page, "Đã chọn 2 phần tử")).to_be_visible()
    press(page, "Kiểm tra tập hợp")
    expect(page.get_by_role("heading", name="Tập đúng · {3, 7}", exact=True)).to_be_visible()
    view = page.locator("body").aria_snapshot()
    assert "Phần tử 5 · Thừa" in view and "Phần tử 7 · Thiếu" in view, view
    capture(page, button(page, "Kết thúc luyện tập"), "preview-set-theory-practice-vi-dark", evidence)
    press(page, "Kết thúc luyện tập")
    press(page, "Thử một lượt tập")
    press(page, "Kiểm tra tập hợp")
    expect(semantic_text(page, "Bạn đã chọn · ∅")).to_be_visible()


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 1040}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=LOG14",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 9/10 at 90/100, exact rendered sets, unchecked selection restored and Vietnamese extra/missing review.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-set-theory")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG14", title="Set Theory", slug="set-theory")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

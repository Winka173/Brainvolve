"""Solve the displayed attribute clues and verify all graded fields."""

import argparse
import functools
import itertools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


OPTION = re.compile(r'radio "(Shape|Texture|Quantity|Size) = ([^"]+)"')
CLAIM = r"(Shape|Texture|Quantity|Size) = ([A-Za-z0-9 ]+?)"
CLUE = re.compile(r"Clue \d+ · (.+?)(?=\s+Clue \d+ ·|\s+- heading|$)")
PREDICATES = (
    (re.compile(fr"Exactly one is true\. {CLAIM} · {CLAIM}\."), (0, 1, 1, 0)),
    (re.compile(fr"Neither is true\. {CLAIM} · {CLAIM}\."), (1, 0, 0, 0)),
    (re.compile(fr"If {CLAIM}, then {CLAIM}\."), (1, 1, 0, 1)),
    (re.compile(fr"Both statements are true or both are false\. {CLAIM} · {CLAIM}\."), (1, 0, 0, 1)),
)


def solve(page):
    view = page.locator("body").aria_snapshot()
    options = {}
    for key, value in OPTION.findall(view):
        options.setdefault(key, []).append(value)
    assert {key: len(values) for key, values in options.items()} == {
        "Shape": 4, "Texture": 4, "Quantity": 4, "Size": 4,
    }, view
    clues = []
    for clause in CLUE.findall(" ".join(view.split())):
        for pattern, outcomes in PREDICATES:
            match = pattern.fullmatch(clause)
            if match:
                clues.append((match.groups(), outcomes))
                break
        else:
            raise AssertionError((clause, view))
    assert clues, view
    candidates = []
    for values in itertools.product(*options.values()):
        design = dict(zip(options, values))
        if all(
            table[2 * (design[first] == a) + (design[second] == b)]
            for (first, a, second, b), table in clues
        ):
            candidates.append(design)
    assert len(candidates) == 1, candidates
    return options, candidates[0]


def select(page, label):
    control = page.get_by_role("radio", name=label, exact=True)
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
    for index in range(1, 8):
        expect(semantic_text(page, f"Round {index} of 7")).to_be_visible()
        options, solution = solve(page)
        picked = solution.copy()
        if index == 1:
            expect(button(page, "Check design")).to_be_disabled()
            capture(page, button(page, "Check design"), "preview-shape-deduction-board-en", evidence)
            incorrect = next(option for option in options["Shape"] if option != solution["Shape"])
            picked["Shape"] = incorrect
            select(page, f"Shape = {incorrect}")
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            assert solve(page) == (options, solution)
            expect(page.get_by_role("radio", name=f"Shape = {incorrect}", exact=True)).to_be_checked()
            capture(page, button(page, "Check design"), "preview-shape-deduction-recovered-en", evidence)
        for trait, value in picked.items():
            if index != 1 or trait != "Shape":
                select(page, f"{trait} = {value}")
        press(page, "Check design")
        expect(semantic_text(page, f"{3 if index == 1 else 4}/4 attributes correct")).to_be_visible()
        for trait, value in solution.items():
            expect(semantic_text(page, f"{trait} · Correct {value} · You chose {picked[trait]}.")).to_be_visible()
        if index == 1:
            capture(page, button(page, "Next round"), "preview-shape-deduction-graded-en", evidence)
        press(page, "Next round" if index < 7 else "See results")
    expect(semantic_text(page, "27/28 attributes correct")).to_be_visible()
    expect(semantic_text(page, "In-app score: 96/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-shape-deduction-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    select(page, "Hình dạng = Hình vuông")
    select(page, "Họa tiết = Sọc")
    select(page, "Số lượng = 2")
    press(page, "Kiểm tra mẫu")
    expect(semantic_text(page, "Đúng 2/3 đặc điểm")).to_be_visible()
    expect(semantic_text(page, "Số lượng · Đúng là 1 · Bạn chọn 2.")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-shape-deduction-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=LOG15",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 27/28 attributes at 96/100, unique rendered clues, recovered partial design and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-shape-deduction")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG15", title="Shape Deduction", slug="shape-deduction")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

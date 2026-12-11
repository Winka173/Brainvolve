"""Rebuild the announced block models through the rendered layer grid and verify recovery."""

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


def model(page, title):
    return page.get_by_role("img", name=re.compile(rf"^{re.escape(title)}\. "))


def heights(control):
    label = control.get_attribute("aria-label")
    assert label, control.aria_snapshot()
    rows = label.split(": ", 1)[1].split(" · ")
    grid = [list(map(int, row.split())) for row in rows]
    assert all(len(row) == len(grid) for row in grid), label
    return grid


def turned(grid, turn):
    """Independent quarter turn of the base: the view's row r shows the source cell below."""
    last = len(grid) - 1
    out = [[0] * len(grid) for _ in grid]
    for r in range(len(grid)):
        for c in range(len(grid)):
            sr, sc = [(r, c), (last - c, r), (last - r, last - c), (c, last - r)][turn % 4]
            out[r][c] = grid[sr][sc]
    return out


def anchored(grid):
    """Moves the occupied cells to the top-left corner of the base."""
    cells = [(r, c) for r, row in enumerate(grid) for c, h in enumerate(row) if h]
    top, left = min(r for r, _ in cells), min(c for _, c in cells)
    out = [[0] * len(grid) for _ in grid]
    for r, c in cells:
        out[r - top][c - left] = grid[r][c]
    return out


def cell(row, column, state, vietnamese=False):
    return f"Hàng {row}, cột {column}: {state}" if vietnamese else f"Row {row}, column {column}: {state}"


def place(page, grid, *, open_state, layer_name, vietnamese=False, skip=None, keyboard=False):
    current = 1
    for layer in range(1, max(map(max, grid)) + 1):
        if layer != current:
            choose(page, layer_name(layer))
            current = layer
        for r, row in enumerate(grid):
            for c, h in enumerate(row):
                if h < layer or (r, c, layer) == skip:
                    continue
                name = cell(r + 1, c + 1, open_state, vietnamese)
                if keyboard:
                    focus_with_tab(page, button(page, name))
                    page.keyboard.press("Enter")
                    keyboard = False
                else:
                    press(page, name)
                expect(button(page, name)).to_have_count(0)


def english(page, evidence):
    open_state = "empty, activate to place a block"
    layer = lambda n: f"Layer {n}"
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 11):
        expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
        target = heights(model(page, "Target"))
        build = model(page, "Your build")
        if index == 1:
            first = [(r, c) for r, row in enumerate(target) for c, h in enumerate(row) if h][:2]
            for r, c in first:
                press(page, cell(r + 1, c + 1, open_state))
            press(page, "Turn target view")
            expect(model(page, "Target")).to_have_attribute("aria-label", re.compile(r"^Target\. View turned 90°\. "))
            saved = build.get_attribute("aria-label")
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(model(page, "Your build")).to_have_attribute("aria-label", saved)
            expect(model(page, "Target")).to_have_attribute("aria-label", re.compile(r"^Target\. View turned 90°\. "))
            capture(page, button(page, "Check build"), "preview-block-construction-recovered-en", evidence)
            press(page, "Clear base")
            top = max(map(max, target))
            skip = next((r, c, top) for r, row in enumerate(target) for c, h in enumerate(row) if h == top)
            place(page, target, open_state=open_state, layer_name=layer, skip=skip)
            press(page, "Check build")
            expect(page.get_by_role("heading", name="The models differ", exact=True)).to_be_visible()
            expect(semantic_text(page, "Missing blocks: 1 · Extra blocks: 0")).to_be_visible()
        else:
            plan = turned(target, index % 4)
            if index % 2 == 0:
                plan = anchored(plan)
            place(page, plan, open_state=open_state, layer_name=layer, keyboard=index == 2)
            assert heights(model(page, "Your build")) == plan
            press(page, "Check build")
            expect(page.get_by_role("heading", name="Exact match", exact=True)).to_be_visible()
            if index == 2:
                capture(page, button(page, "Next round"), "preview-block-construction-matched-en", evidence)
        press(page, "Next round" if index < 10 else "See results")
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-block-construction-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    target = heights(model(page, "Mục tiêu"))
    assert target == [[2, 1], [1, 0]], target
    place(page, target, open_state="trống, chọn để đặt khối", layer_name=lambda n: f"Lớp {n}", vietnamese=True)
    press(page, "Kiểm tra")
    expect(page.get_by_role("heading", name="Khớp chính xác", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-block-construction-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 980}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=SPA10",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: nine announced models rebuilt through the layer grid in four "
                      "turns and two placements, 90/100 after one deliberate missing block, exact build and view recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-spatial-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-block-construction")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPA10", title="Block Construction", slug="block-construction")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

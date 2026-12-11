"""Solve the three announced views by brute force and build the single model through the layer grid."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page

OPEN = "empty, activate to place a block"


def label(page, prefix):
    control = page.get_by_role("img", name=re.compile(rf"^{re.escape(prefix)}"))
    return control.get_attribute("aria-label").split(": ", 1)[1]


def views(page):
    top = [[int(v) for v in row.split()] for row in label(page, "Top view, ").split(" · ")]
    front = [int(v) for v in label(page, "Front view, ").split()]
    right = [int(v) for v in label(page, "Right view, ").split()][::-1]
    return top, front, right


def solve(top, front, right, layers):
    side = len(top)
    cells = [(r, c) for r in range(side) for c in range(side) if top[r][c]]
    found = []
    for values in itertools.product(range(1, layers + 1), repeat=len(cells)):
        grid = [[0] * side for _ in range(side)]
        for (r, c), v in zip(cells, values):
            grid[r][c] = v
        if [max(grid[r][c] for r in range(side)) for c in range(side)] == front and \
                [max(row) for row in grid] == right:
            found.append(grid)
    assert len(found) == 1, (top, front, right, len(found))
    return found[0]


def place(page, grid, *, skip=None, keyboard=False, start_layer=1, on_block=None):
    current = start_layer
    placed = 0
    for layer in range(1, max(map(max, grid)) + 1):
        if layer != current:
            choose(page, f"Layer {layer}")
            current = layer
        for r, row in enumerate(grid):
            for c, h in enumerate(row):
                if h < layer or (r, c, layer) == skip:
                    continue
                name = f"Row {r + 1}, column {c + 1}: {OPEN}"
                if keyboard:
                    focus_with_tab(page, button(page, name))
                    page.keyboard.press("Enter")
                    keyboard = False
                else:
                    press(page, name)
                expect(button(page, name)).to_have_count(0)
                placed += 1
                if on_block:
                    on_block(placed)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        top, front, right = views(page)
        grid = solve(top, front, right, 3)
        if index == 1:
            def recover(count):
                if count == 3:
                    saved = page.get_by_role("img", name=re.compile(r"^Your build\. ")).get_attribute("aria-label")
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    expect(page.get_by_role("img", name=re.compile(r"^Your build\. "))).to_have_attribute(
                        "aria-label", saved)
                    capture(page, button(page, "Check model"), "preview-isometric-builder-recovered-en", evidence)
            tallest = max(map(max, grid))
            skip = next((r, c, tallest) for r, row in enumerate(grid) for c, h in enumerate(row) if h == tallest)
            place(page, grid, skip=skip, on_block=recover)
        else:
            place(page, grid, keyboard=index == 2)
        press(page, "Check model")
        heading = "The model is different" if index == 1 else "The model fits every view"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 1:
            expect(page.get_by_text(re.compile(r"^Views that differ: ")).and_(
                page.locator("flt-semantics span"))).to_be_visible()
            capture(page, button(page, "Next round"), "preview-isometric-builder-review-en", evidence)
        press(page, "Next round" if index < 6 else "See results")
    expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-isometric-builder-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    for name in ["Hàng 1, cột 1", "Hàng 2, cột 1", "Hàng 2, cột 2"]:
        press(page, f"{name}: trống, chọn để đặt khối")
    choose(page, "Lớp 2")
    press(page, "Hàng 2, cột 1: trống, chọn để đặt khối")
    press(page, "Kiểm tra")
    expect(page.get_by_role("heading", name="Mô hình khớp mọi hình chiếu", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-isometric-builder-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1200}, "light", english),
                    ("vi-VN", {"width": 393, "height": 1000}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=SPA15",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: six announced view sets each fit exactly one brute-force model, "
                      "83/100 after one deliberately missing block, keyboard placement and exact build recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-spatial-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-isometric-builder")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPA15", title="Isometric Builder", slug="isometric-builder")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

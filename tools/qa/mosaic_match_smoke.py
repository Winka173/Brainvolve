"""Rebuild each announced mosaic, or its mirror, by turning tiles through the grid."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from color_rush_smoke import announced
from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page

EN = ["top left", "top right", "bottom right", "bottom left"]
VI = ["trên trái", "trên phải", "dưới phải", "dưới trái"]
MIRROR = {0: 1, 1: 0, 2: 3, 3: 2}


def target(page, prefix, names):
    rows = [part.split(": ", 1)[1].split(", ") for part in announced(page, prefix).split("; ")]
    return [[names.index(name) for name in row] for row in rows]


def goal(grid, mirror):
    if not mirror:
        return grid
    return [[MIRROR[tile] for tile in reversed(row)] for row in grid]


def build(page, plan, names, cell_word=("Row", "column"), skip=None, keyboard=False, on_tap=None):
    taps = 0
    for r, row in enumerate(plan):
        for c, tile in enumerate(row):
            wanted = tile if (r, c) != skip else (tile + 1) % 4
            for state in range(wanted):
                name = f"{cell_word[0]} {r + 1}, {cell_word[1]} {c + 1}: {names[state]}"
                if keyboard:
                    focus_with_tab(page, button(page, name))
                    page.keyboard.press("Enter")
                    keyboard = False
                else:
                    press(page, name)
                expect(button(page, f"{cell_word[0]} {r + 1}, {cell_word[1]} {c + 1}: {names[state + 1]}")).to_have_count(1)
                taps += 1
                if on_tap:
                    on_tap(taps)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        mirror = page.get_by_role("heading", name="Build the target's left-to-right mirror image", exact=True).count() == 1
        assert mirror
        plan = goal(target(page, "Target, filled corner of each tile: ", EN), mirror)
        if index == 1:
            def recover(taps):
                if taps == 4:
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    capture(page, button(page, "Check mosaic"), "preview-mosaic-match-recovered-en", evidence)
            build(page, plan, EN, skip=(0, 0), on_tap=recover)
        else:
            build(page, plan, EN, keyboard=index == 2)
        press(page, "Check mosaic")
        heading = "Some tiles differ" if index == 1 else "Mosaic matched"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 1:
            expect(semantic_text(page, "1 tile differs from the goal.")).to_be_visible()
        if index == 2:
            capture(page, button(page, "Next round"), "preview-mosaic-match-correct-en", evidence)
        press(page, "Next round" if index < 6 else "See results")
    expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-mosaic-match-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    plan = target(page, "Mẫu, góc được tô của mỗi ô: ", VI)
    build(page, plan, VI, cell_word=("Hàng", "cột"))
    press(page, "Kiểm tra")
    expect(page.get_by_role("heading", name="Tranh đã khớp", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-mosaic-match-practice-vi-dark", evidence)


def chrome(build_dir, evidence):
    handler = functools.partial(QuietHandler, directory=str(build_dir))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1100}, "light", english),
                    ("vi-VN", {"width": 393, "height": 1000}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=PAT07",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: six announced Advanced mosaics rebuilt as mirror images tile by "
                      "tile, 83/100 after one deliberately wrong tile, keyboard turn and exact recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-pattern-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-mosaic-match")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PAT07", title="Mosaic Match", slug="mosaic-match")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

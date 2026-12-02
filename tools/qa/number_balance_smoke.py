"""Solve both rendered expressions by enumerating distinct tiles."""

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


PAN = re.compile(r'(Left|Right) pan · (\d+) ([+−]) (?:(\d+) × )?blank')


def options(page):
    snapshot = page.locator("body").aria_snapshot()
    pans = {
        side: (int(base), (-1 if operator == "−" else 1) * int(factor or "1"))
        for side, base, operator, factor in PAN.findall(snapshot)
    }
    tiles = [int(number) for number in re.findall(r'button "Tile (\d+)"', snapshot)]
    assert set(pans) == {"Left", "Right"} and len(set(tiles)) == 7, snapshot
    return pans, tiles


def evaluate(expression, tile):
    base, factor = expression
    return base + factor * tile


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    signs = set()
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        pans, tiles = options(page)
        signs.update(factor > 0 for _, factor in pans.values())
        pairs = [
            (a, b) for a in tiles for b in tiles
            if a != b and evaluate(pans["Left"], a) == evaluate(pans["Right"], b)
        ]
        assert len(pairs) == 1, (pans, tiles, pairs)
        left, right = pairs[0]
        picked = right
        if index == 1:
            focus_with_tab(page, button(page, f"Tile {left}"))
            page.keyboard.press("Enter")
            expect(semantic_text(page, "Choose a tile for Right.")).to_be_visible()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(semantic_text(page, "Choose a tile for Right.")).to_be_visible()
            expect(button(page, f"Tile {left} · On Left")).to_be_enabled()
            expect(button(page, "Check balance")).to_be_disabled()
            picked = next(value for value in tiles if value not in (left, right))
            page.mouse.move(10, 60)
            capture(page, button(page, f"Tile {picked}"), "preview-number-balance-recovered-en", evidence)
        else:
            press(page, f"Tile {left}")
        press(page, f"Tile {picked}")
        press(page, "Check balance")
        a = evaluate(pans["Left"], left)
        b = evaluate(pans["Right"], picked)
        expect(semantic_text(page, f"Left total · {a}. Right total · {b}.")).to_be_visible()
        if index == 1:
            assert a != b
            expect(semantic_text(page, f"Use {left} on the left and {right} on the right. Each side equals {a}.")).to_be_visible()
            capture(page, button(page, "Next round"), "preview-number-balance-mismatch-en", evidence)
        else:
            assert a == b
        press(page, "Next round" if index < 6 else "See results")
    assert signs == {False, True}
    expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-number-balance-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Thẻ 4")
    press(page, "Thẻ 3")
    press(page, "Kiểm tra cân bằng")
    expect(semantic_text(page, "Tổng bên trái · 12. Tổng bên phải · 8.")).to_be_visible()
    expect(semantic_text(page, "Đặt 4 bên trái và 5 bên phải. Mỗi bên bằng 12.")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-number-balance-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 920}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MAT05",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: six independent pair solutions, both operator signs, 83/100 with one false placement, keyboard, exact assignment recovery and bilingual results.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-number-balance")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT05", title="Number Balance", slug="number-balance")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

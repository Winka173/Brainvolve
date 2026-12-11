"""Compare each announced symbol with the announced targets under the timed window."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


def cells(rows):
    return frozenset(
        (r, c) for r, row in enumerate(rows.split(" · ")) for c, v in enumerate(row.split()) if v == "1"
    )


def decide(page, item_prefix="Symbol. Rows from the top: ", target_prefix="Targets, rows from the top: "):
    targets = {cells(rows) for rows in announced(page, target_prefix).split(" / ")}
    symbol = announced(page, item_prefix)
    return symbol, 0 if cells(symbol) in targets else 1


LABELS = ["1. Match", "2. No match"]


def english(page, evidence):
    choose(page, "Advanced")
    choose(page, "Timed")
    press(page, "Start session")
    for block in range(1, 4):
        expect(page.get_by_role("heading", name=f"Block {block} of 3", exact=True)).to_be_visible()
        press(page, "Start block")
        for position in range(1, 19):
            expect(semantic_text(page, f"Item {position} of 18")).to_be_visible()
            symbol, answer = decide(page)
            if block == 1 and position == 3:
                expect(semantic_text(page, "Item 4 of 18")).to_be_visible(timeout=5000)
                continue
            if block == 1 and position == 5:
                answer = 1 - answer
            if block == 1 and position == 7:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(semantic_text(page, "Item 7 of 18")).to_be_visible()
                assert decide(page)[0] == symbol
                capture(page, button(page, LABELS[0]), "preview-symbol-sprint-recovered-en", evidence)
            if block == 2 and position <= 5:
                page.keyboard.press(str(answer + 1))
            else:
                press(page, LABELS[answer])
            if block == 2 and position == 6:
                capture(page, button(page, LABELS[0]), "preview-symbol-sprint-item-en", evidence)
        if block == 1:
            expect(semantic_text(page, "16 correct · 1 wrong · 1 missed")).to_be_visible()
        press(page, "Next block" if block < 3 else "See results")
    expect(semantic_text(page, "In-app score: 96/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-symbol-sprint-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Bắt đầu lượt")
    for position in range(1, 5):
        expect(semantic_text(page, f"Mục {position}/4")).to_be_visible()
        _, answer = decide(page, "Ký hiệu. Các hàng từ trên xuống: ", "Mục tiêu, các hàng từ trên xuống: ")
        press(page, ["1. Khớp", "2. Không khớp"][answer])
    expect(semantic_text(page, "4 đúng · 0 sai · 0 bỏ lỡ")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-symbol-sprint-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1000}, "light", english),
                    ("vi-VN", {"width": 393, "height": 900}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=SPD05",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: fifty-four timed Advanced symbols compared cell by cell with two "
                      "announced targets, one timeout and one deliberate miss, mid-block reload, keyboard answers "
                      "and 96/100.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-speed-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-symbol-sprint")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPD05", title="Symbol Sprint", slug="symbol-sprint")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

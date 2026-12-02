"""Read the paced shapes from the rendered preview and reconstruct their order."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


SYMBOLS = ("Gold sun", "Violet moon", "Green leaf", "Blue drop", "Pink star", "Red diamond")


def cue_at(page, position):
    label = semantic_text(page, re.compile(rf"^Position {position} · (?:{'|'.join(SYMBOLS)})$"))
    expect(label).to_be_visible(timeout=9500)
    return label.inner_text().split(" · ", 1)[1]


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                entry = "?game=MEM06"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US", entry=entry,
                )
                press(page, "Start session")
                total = 0
                for index in range(1, 5):
                    expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
                    progress = semantic_text(page, re.compile(r"^Cue 1 of [34]$"))
                    expect(progress).to_be_visible()
                    length = int(progress.inner_text()[-1])
                    total += length
                    observed = []
                    for position in range(1, length + 1):
                        symbol = cue_at(page, position)
                        observed.append(symbol)
                        if index == 1 and position == 2:
                            page.reload(wait_until="domcontentloaded")
                            enable_semantics(page)
                            press(page, "Resume")
                            assert cue_at(page, position) == symbol
                            capture(page, page.get_by_role("heading", name="Watch the sequence"),
                                    "preview-color-recall-cue-en", evidence)
                    expect(semantic_text(page, f"0 of {length} selected")).to_be_visible(timeout=9500)
                    attempt = observed.copy()
                    if index == 1:
                        assert observed[0] == observed[-1]
                        attempt[1] = next(symbol for symbol in SYMBOLS
                                          if symbol != observed[1] and button(page, symbol).count())
                    for position, symbol in enumerate(attempt, start=1):
                        press(page, symbol)
                        expect(semantic_text(page, f"{position} of {length} selected")).to_be_visible()
                        if index == 1 and position == 1:
                            page.reload(wait_until="domcontentloaded")
                            enable_semantics(page)
                            press(page, "Resume")
                            expect(semantic_text(page, f"1 of {length} selected")).to_be_visible()
                            expect(semantic_text(page, f"Position 1 · {symbol}")).to_be_visible()
                            capture(page, button(page, "Remove last symbol"),
                                    "preview-color-recall-recovered-en", evidence)
                    press(page, "Check sequence")
                    grade = f"{length - (index == 1)} of {length} positions correct"
                    expect(page.get_by_role("heading", name=grade, exact=True)).to_be_visible()
                    press(page, "Next round" if index < 4 else "See results")
                score = (200 * (total - 1) + total) // (2 * total)
                expect(semantic_text(page, f"In-app score: {score}/100")).to_be_visible()
                expect(semantic_text(page, f"{total - 1} of {total} positions correct · 3 of 4 exact rounds")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "preview-color-recall-result-en", evidence)
                assert not external and not errors, (external, errors)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark", entry=entry,
                )
                press(narrow, "Thử một lượt tập")
                expected = ("Mặt trời vàng", "Trăng tím", "Mặt trời vàng")
                for position, symbol in enumerate(expected, start=1):
                    expect(semantic_text(narrow, f"Vị trí {position} · {symbol}")).to_be_visible()
                for symbol in expected:
                    press(narrow, symbol)
                press(narrow, "Kiểm tra dãy hình")
                expect(narrow.get_by_role("heading", name="Đúng 3/3 vị trí", exact=True)).to_be_visible()
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "preview-color-recall-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}, debug preview: {total - 1}/{total} positions at {score}/100, preserved a cue and a partial sequence, and passed repeated symbols in Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-color-recall")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM06", title="Color Recall", slug="color-recall")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

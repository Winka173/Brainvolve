"""Classify rendered brush glyphs using independent observed membership."""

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


GLYPH = re.compile(r"^(Ring|Triangle|Square|Diamond|Cross|Arch) with (a dot|two staggered dashes|a diagonal slash)$")


def glyph(page):
    current = semantic_text(page, GLYPH)
    expect(current).to_have_count(1)
    return current.inner_text()


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                entry = "?game=MEM13"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US", entry=entry,
                )
                press(page, "Start session")
                for index in range(1, 5):
                    expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
                    cues = semantic_text(page, GLYPH)
                    expect(cues).to_have_count(4)
                    studied = set(cues.all_text_contents())
                    assert len(studied) == 4
                    if index == 1:
                        capture(page, page.get_by_role("heading", name="Study these symbols"),
                                "preview-symbol-recall-study-en", evidence)
                    expect(semantic_text(page, "0 of 4 classified")).to_be_visible(timeout=10500)
                    positives = 0
                    asked = set()
                    for position in range(1, 5):
                        marker = glyph(page)
                        assert marker not in asked
                        asked.add(marker)
                        present = marker in studied
                        positives += present
                        chosen = not present if index == 1 and position == 1 else present
                        answer = "Seen before" if chosen else "New symbol"
                        press(page, answer)
                        expect(semantic_text(page, f"{position} of 4 classified")).to_be_visible()
                        if position < 4:
                            expect(cues).not_to_have_text(marker)
                        if index == 1 and position == 1:
                            following = glyph(page)
                            page.reload(wait_until="domcontentloaded")
                            enable_semantics(page)
                            press(page, "Resume")
                            expect(semantic_text(page, "1 of 4 classified")).to_be_visible()
                            assert glyph(page) == following
                            capture(page, button(page, "Undo last classification"),
                                    "preview-symbol-recall-recovered-en", evidence)
                            press(page, "Undo last classification")
                            expect(cues).to_have_text(marker)
                            press(page, answer)
                            expect(cues).to_have_text(following)
                    assert positives == 2 and len(asked) == 4
                    press(page, "Check classifications")
                    rating = f"{4 - (index == 1)} of 4 symbols classified correctly"
                    expect(page.get_by_role("heading", name=rating, exact=True)).to_be_visible()
                    expect(cues).to_have_count(4)
                    press(page, "Next round" if index < 4 else "See results")
                expect(semantic_text(page, "In-app score: 94/100")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "preview-symbol-recall-result-en", evidence)
                assert not external and not errors, (external, errors)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark", entry=entry,
                )
                press(narrow, "Thử một lượt tập")
                expect(semantic_text(narrow, "Vòng tròn có hai gạch lệch nhau")).to_be_visible()
                expect(semantic_text(narrow, "Đã phân loại 0/4")).to_be_visible(timeout=13000)
                for name, answer in (
                    ("Tam giác có một chấm", "Đã thấy"),
                    ("Vòng tròn có một chấm", "Ký hiệu mới"),
                    ("Vòng tròn có hai gạch lệch nhau", "Đã thấy"),
                    ("Hình thoi có một gạch chéo", "Ký hiệu mới"),
                ):
                    expect(semantic_text(narrow, name)).to_be_visible()
                    press(narrow, answer)
                press(narrow, "Kiểm tra phân loại")
                expect(narrow.get_by_role("heading", name="Phân loại đúng 4/4 ký hiệu", exact=True)).to_be_visible()
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "preview-symbol-recall-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}, debug preview: 15/16 at 94/100, exact recovered classification, undo and Vietnamese look-alike practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-symbol-recall")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM13", title="Symbol Recall", slug="symbol-recall")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

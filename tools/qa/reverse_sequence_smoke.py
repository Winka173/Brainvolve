"""Observe the paced digits and independently grade forward and reverse responses."""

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


DIGIT = re.compile(r"^Digit ([1-8])$")


def read_digit(page, cue):
    expect(semantic_text(page, cue)).to_be_visible(timeout=9500)
    digit = semantic_text(page, DIGIT)
    expect(digit).to_be_visible()
    return DIGIT.fullmatch(digit.inner_text())[1]


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                entry = "?game=MEM12"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US", entry=entry,
                )
                press(page, "Start session")
                hits = 0
                total = 0
                for index in range(1, 5):
                    expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
                    progress = semantic_text(page, re.compile(r"^Digit 1 of [34]$"))
                    expect(progress).to_be_visible()
                    length = int(progress.inner_text()[-1])
                    total += length
                    observed = []
                    for position in range(1, length + 1):
                        cue = f"Digit {position} of {length}"
                        observed.append(read_digit(page, cue))
                        if index == 1 and position == 2:
                            page.reload(wait_until="domcontentloaded")
                            enable_semantics(page)
                            press(page, "Resume")
                            assert read_digit(page, cue) == observed[-1]
                            capture(page, page.get_by_role("heading", name="Watch the digits"),
                                    "preview-reverse-sequence-cue-en", evidence)
                    assert observed[0] != observed[-1]
                    expect(semantic_text(page, f"0 of {length} entered")).to_be_visible()
                    entered = observed if index == 1 else observed[::-1]
                    for position, value in enumerate(entered, start=1):
                        press(page, value)
                        expect(semantic_text(page, f"{position} of {length} entered")).to_be_visible()
                        if index == 1 and position == 1:
                            page.reload(wait_until="domcontentloaded")
                            enable_semantics(page)
                            press(page, "Resume")
                            expect(semantic_text(page, f"1 of {length} entered")).to_be_visible()
                            expect(semantic_text(page, f"Position 1 · {value}")).to_be_visible()
                            capture(page, button(page, "Remove last digit"), "preview-reverse-sequence-recovered-en", evidence)
                    correct = sum(a == b for a, b in zip(entered, observed[::-1]))
                    hits += correct
                    press(page, "Check reverse order")
                    expect(page.get_by_role("heading", name=f"{correct} of {length} positions correct",
                                            exact=True)).to_be_visible()
                    press(page, "Next round" if index < 4 else "See results")
                assert hits < total
                score = (200 * hits + total) // (2 * total)
                expect(semantic_text(page, f"In-app score: {score}/100")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "preview-reverse-sequence-result-en", evidence)
                assert not external and not errors, (external, errors)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark", entry=entry,
                )
                press(narrow, "Thử một lượt tập")
                for position, value in enumerate((2, 4, 2, 5), start=1):
                    expect(semantic_text(narrow, f"Chữ số {position}/4")).to_be_visible()
                    expect(semantic_text(narrow, f"Chữ số {value}")).to_be_visible()
                for value in ("5", "2", "4", "2"):
                    press(narrow, value)
                press(narrow, "Kiểm tra thứ tự ngược")
                expect(narrow.get_by_role("heading", name="Đúng 4/4 vị trí", exact=True)).to_be_visible()
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "preview-reverse-sequence-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}, debug preview: {hits}/{total} at {score}/100, penalized forward order, and recovered cue and partial input.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-reverse-sequence")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM12", title="Reverse Sequence", slug="reverse-sequence")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

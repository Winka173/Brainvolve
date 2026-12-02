"""Exercise typed recall in Chrome and the locked Android release entry."""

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


def enter(page, label, value):
    field = page.get_by_role("textbox", name=label, exact=True)
    expect(field).to_be_visible()
    field.click()
    page.keyboard.press("ControlOrMeta+A")
    page.keyboard.insert_text(value)


def english(page, evidence):
    press(page, "Start session")
    for index in range(1, 5):
        expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
        hide = button(page, "Hide words")
        expect(hide).to_be_enabled()
        expect(page.get_by_role("checkbox")).to_have_count(0)
        words = [word.strip() for word in page.locator("flt-semantics span").all_text_contents()
                 if re.fullmatch(r"[a-z]{3,6}", word.strip())]
        assert len(words) == len(set(words)) == 4, (words, page.locator("body").aria_snapshot())
        if index == 1:
            capture(page, hide, "preview-word-recall-study-en", evidence)
        press(page, "Hide words")
        expect(button(page, "Start recalling")).to_be_disabled()
        for word in words:
            expect(semantic_text(page, word)).to_have_count(0)
        press(page, "Start recalling")
        answers = list(reversed(words))
        if index == 1:
            answers[-1] = "zzzz"
        for position, answer in enumerate(answers, start=1):
            enter(page, "One word", answer)
            page.keyboard.press("Enter")
            expect(semantic_text(page, f"{position} of 4 entries filled")).to_be_visible()
            if index == position == 1:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(semantic_text(page, "1 of 4 entries filled")).to_be_visible()
                expect(semantic_text(page, answer)).to_be_visible()
                for hidden in words[:-1]:
                    expect(semantic_text(page, hidden)).to_have_count(0)
                capture(page, button(page, "Check list"), "preview-word-recall-recovered-en", evidence)
        press(page, "Check list")
        heading = f"{3 if index == 1 else 4} of 4 words recalled"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        for word in words:
            prefix = "Recalled" if word in answers else "Missed"
            expect(semantic_text(page, f"{prefix} · {word}")).to_be_visible()
        press(page, "Next round" if index < 4 else "See results")
    expect(semantic_text(page, "In-app score: 94/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-word-recall-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Ẩn danh sách")
    press(page, "Bắt đầu trả lời")
    enter(page, "Một từ", "me\u0300o")
    press(page, "Thêm từ")
    expect(semantic_text(page, "Đã nhập 1/3 từ")).to_be_visible()
    enter(page, "Một từ", "mèo")
    press(page, "Thêm từ")
    expect(semantic_text(page, "Bạn đã nhập từ này.")).to_be_visible()
    enter(page, "Một từ", "lua")
    press(page, "Thêm từ")
    enter(page, "Một từ", "thuyền")
    press(page, "Thêm từ")
    expect(semantic_text(page, "Đã nhập 3/3 từ")).to_be_visible()
    press(page, "Kiểm tra danh sách")
    expect(page.get_by_role("heading", name="Nhớ đúng 2/3 từ", exact=True)).to_be_visible()
    expect(semantic_text(page, "Bỏ sót · lúa")).to_be_visible()
    expect(semantic_text(page, "Đã nhớ · mèo")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-word-recall-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 850}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MEM15",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 15/16 at 94/100, precise entry recovery, duplicate rejection and 2/3 Vietnamese accent-sensitive practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-word-recall")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM15", title="Word Recall", slug="word-recall")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

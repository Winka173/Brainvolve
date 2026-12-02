"""Verify the rendered bilingual stories, answer evidence, and the Android lock."""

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


def options(page):
    labels = [node.get_attribute("aria-label") or node.inner_text().strip()
              for node in page.get_by_role("button").all()]
    choices = [label for label in labels if label and label not in {"Pause", "Back"}]
    assert len(choices) == 4, labels
    return choices


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                entry = "?game=MEM14"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US", entry=entry,
                )
                standard = page.get_by_role("checkbox", name="Standard", exact=True)
                expect(standard).to_be_enabled()
                rect = standard.bounding_box()
                page.mouse.click(rect["x"] + rect["width"] / 2, rect["y"] + rect["height"] / 2)
                expect(standard).to_be_checked()
                press(page, "Start session")
                passages = set()
                for index in range(1, 6):
                    expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
                    hide = button(page, "Hide the story")
                    expect(hide).to_be_enabled()
                    paragraphs = [value.strip() for value in page.locator("flt-semantics span").all_text_contents()
                                  if value.strip().endswith(".")]
                    assert len(paragraphs) == 2, paragraphs
                    assert paragraphs[0] not in passages
                    passages.add(paragraphs[0])
                    if index == 1:
                        capture(page, hide, "preview-story-recall-read-en", evidence)
                    press(page, "Hide the story")
                    expect(button(page, "Show the questions")).to_be_disabled()
                    press(page, "Show the questions")
                    original_answers = []
                    for position in range(1, 3):
                        expect(semantic_text(page, f"Question {position} of 2")).to_be_visible()
                        for paragraph in paragraphs:
                            expect(semantic_text(page, paragraph)).to_have_count(0)
                        choices = options(page)
                        correct, = [choice for choice in choices
                                    if any(choice.casefold() in paragraph.casefold() for paragraph in paragraphs)]
                        original_answers.append(correct)
                        if index == 1 and position == 2:
                            page.reload(wait_until="domcontentloaded")
                            enable_semantics(page)
                            press(page, "Resume")
                            expect(semantic_text(page, "Question 2 of 2")).to_be_visible()
                            assert options(page) == choices
                            capture(page, button(page, correct), "preview-story-recall-recovered-en", evidence)
                        picked = next(choice for choice in choices if choice != correct) if (index, position) == (1, 1) else correct
                        press(page, picked)
                    expected_grade = f"{1 if index == 1 else 2} of 2 answers correct"
                    expect(page.get_by_role("heading", name=expected_grade, exact=True)).to_be_visible()
                    review = page.locator("body").aria_snapshot()
                    for correct, paragraph in zip(original_answers, paragraphs):
                        assert f"Correct answer · {correct}" in review, review
                        assert paragraph in review, review
                    press(page, "Next round" if index < 5 else "See results")
                expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "preview-story-recall-result-en", evidence)
                assert not external and not errors, (external, errors)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark", entry=entry,
                )
                press(narrow, "Thử một lượt tập")
                expect(narrow.get_by_role("heading", name="Chuyến giao hàng sớm")).to_be_visible()
                press(narrow, "Ẩn câu chuyện")
                press(narrow, "Hiện câu hỏi")
                press(narrow, "lê")
                expect(button(narrow, "Kết thúc luyện tập")).to_be_visible()
                assert "Đáp án đúng · lê" in narrow.locator("body").aria_snapshot()
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "preview-story-recall-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}, debug preview: 9/10, factual evidence for each answer, exact concealed prompt recovery and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-story-recall")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM14", title="Story Recall", slug="story-recall")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

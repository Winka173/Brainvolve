"""Grade the brief rendered scenes independently, then check the edition lock."""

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


SCENE = re.compile(r"^(\w+) · ([1-3]) · (two stripes|three dots|a chevron) · (Plain surface|Tray|Shelf)$")
QUESTION = re.compile(r"^(How many were in this group\?|What was marked on this group\?|What was this group resting on\?) (\w+)$")
OPTIONS = (
    ("1 object", "2 objects", "3 objects"),
    ("two stripes", "three dots", "a chevron"),
    ("Plain surface", "Tray", "Shelf"),
)
ATTRIBUTES = {
    "How many were in this group?": 0,
    "What was marked on this group?": 1,
    "What was this group resting on?": 2,
}


def answers(page):
    heading = page.get_by_role("heading", name=QUESTION)
    expect(heading).to_be_visible(timeout=10000)
    text = heading.get_attribute("aria-label") or heading.inner_text().strip()
    question, family = QUESTION.fullmatch(text).groups()
    return question, family


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                entry = "?game=MEM11"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US", entry=entry,
                )
                standard = page.get_by_role("checkbox", name="Standard", exact=True)
                expect(standard).to_be_enabled()
                rect = standard.bounding_box()
                page.mouse.click(rect["x"] + rect["width"] / 2, rect["y"] + rect["height"] / 2)
                expect(standard).to_be_checked()
                press(page, "Start session")
                attributes = set()
                for index in range(1, 7):
                    expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
                    cue = semantic_text(page, SCENE)
                    expect(cue).to_have_count(4)
                    groups = {}
                    for element in cue.all_text_contents():
                        family, count, marking, setting = SCENE.fullmatch(element).groups()
                        groups[family] = (OPTIONS[0][int(count) - 1], marking, setting)
                    assert len(groups) == 4
                    if index == 1:
                        capture(page, page.get_by_role("heading", name="Study the scene"), "preview-flash-memory-study-en", evidence)
                    question, family = answers(page)
                    expect(cue).to_have_count(0)
                    attribute = ATTRIBUTES[question]
                    attributes.add(attribute)
                    correct = groups[family][attribute]
                    choice = next(option for option in OPTIONS[attribute] if option != correct) if index == 1 else correct
                    if index == 1:
                        page.reload(wait_until="domcontentloaded")
                        enable_semantics(page)
                        press(page, "Resume")
                        assert answers(page) == (question, family)
                        expect(cue).to_have_count(0)
                    press(page, choice)
                    expected = f"Correct answer · {correct}"
                    expect(semantic_text(page, expected)).to_be_visible()
                    if index == 1:
                        page.reload(wait_until="domcontentloaded")
                        enable_semantics(page)
                        press(page, "Resume")
                        expect(semantic_text(page, expected)).to_be_visible()
                        capture(page, button(page, "Next round"), "preview-flash-memory-recovered-en", evidence)
                    press(page, "Next round" if index < 6 else "See results")
                assert attributes == {0, 1, 2}
                expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "preview-flash-memory-result-en", evidence)
                assert not external and not errors, (external, errors)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark", entry=entry,
                )
                press(narrow, "Thử một lượt tập")
                group = semantic_text(narrow, "Tách · 2 · ba chấm · Khay")
                expect(group).to_be_visible()
                capture(narrow, group, "preview-flash-memory-practice-vi-dark", evidence)
                expect(narrow.get_by_role("heading", name="Nhóm này có bao nhiêu đồ vật? Tách", exact=True)).to_be_visible(timeout=12000)
                press(narrow, "2 đồ vật")
                expect(semantic_text(narrow, "Đáp án đúng · 2 đồ vật")).to_be_visible()
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}, debug preview: all three scene attributes, 5/6 at 83/100, exact hidden and review recovery and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-flash-memory")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM11", title="Flash Memory", slug="flash-memory")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

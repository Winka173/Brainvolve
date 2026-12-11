"""Answer each map from its accessible description with an independent frame rotation."""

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

HEADINGS = {"north (up)": 0, "east (right)": 2, "south (down)": 4, "west (left)": 6}
TURNS = {"left": -2, "right": 2, "around": 4}
NAMES = ["Ahead", "Ahead right", "Right", "Behind right", "Behind", "Behind left", "Left", "Ahead left"]
MAP = re.compile(
    r"^Map, 7 by 7, north up\. Traveller at row (\d+), column (\d+), facing (.+?)\. Landmarks: (.+)\.$"
)


def board(page):
    control = page.get_by_role("img", name=re.compile(r"^Map, "))
    label = control.get_attribute("aria-label")
    match = MAP.match(label or "")
    assert match, label
    row, column = int(match.group(1)), int(match.group(2))
    landmarks = {}
    for item in match.group(4).split("; "):
        shape, r, c = re.fullmatch(r"(\w+) at row (\d+), column (\d+)", item).groups()
        landmarks[shape] = (int(r), int(c))
    return label, (row, column), HEADINGS[match.group(3)], landmarks


def solve(page):
    label, (row, column), facing, landmarks = board(page)
    prompt = page.get_by_role("heading", name=re.compile(r"^Where is the \w+ from the traveller's point of view\?$"))
    shape = re.search(r"the (\w+) from", prompt.get_attribute("aria-label") or prompt.inner_text()).group(1)
    turns = page.get_by_text(re.compile(r"^Then the traveller turns ")).and_(page.locator("flt-semantics span"))
    if turns.count():
        for word in re.match(r"^Then the traveller turns (.+)\.$", turns.inner_text()).group(1).split(", "):
            facing += TURNS[word]
    r, c = landmarks[shape]
    up, right = row - r, c - column
    assert up == 0 or right == 0 or abs(up) == abs(right), (label, shape)
    bearing = {(1, 0): 0, (1, 1): 1, (0, 1): 2, (-1, 1): 3, (-1, 0): 4, (-1, -1): 5, (0, -1): 6, (1, -1): 7}[
        ((up > 0) - (up < 0), (right > 0) - (right < 0))]
    return label, NAMES[(bearing - facing) % 8]


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 13):
        expect(semantic_text(page, f"Round {index} of 12")).to_be_visible()
        label, answer = solve(page)
        choice = NAMES[(NAMES.index(answer) + 4) % 8] if index == 1 else answer
        if index == 2:
            focus_with_tab(page, button(page, choice))
            page.keyboard.press("Enter")
        else:
            press(page, choice)
        heading = "Not this direction" if index == 1 else "Correct direction"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
            expect(page.get_by_role("img", name=re.compile(r"^Map, "))).to_have_attribute("aria-label", label)
            capture(page, button(page, "Next round"), "preview-object-orientation-recovered-en", evidence)
        if index == 3:
            capture(page, button(page, "Next round"), "preview-object-orientation-correct-en", evidence)
        press(page, "Next round" if index < 12 else "See results")
    expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-object-orientation-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    expect(page.get_by_role("img", name=re.compile(r"^Bản đồ 7 × 7"))).to_have_count(1)
    expect(button(page, "Trước bên phải")).to_have_count(0)
    press(page, "Bên trái")
    expect(page.get_by_role("heading", name="Đúng hướng", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-object-orientation-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1100}, "light", english),
                    ("vi-VN", {"width": 393, "height": 900}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=SPA12",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: eleven advanced maps answered by an independent frame rotation "
                      "after two announced turns, 92/100 after one deliberate reversal, keyboard choice and exact recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-spatial-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-object-orientation")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPA12", title="Object Orientation", slug="object-orientation")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

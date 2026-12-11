"""Apply the announced steps to the announced start shape and pick the matching option."""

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

STEPS = {
    "turn a quarter clockwise": lambda r, c: (c, -r),
    "turn a quarter counterclockwise": lambda r, c: (-c, r),
    "turn halfway around": lambda r, c: (-r, -c),
    "flip left to right": lambda r, c: (r, -c),
    "flip top to bottom": lambda r, c: (-r, c),
}


def cells(label):
    rows = label.split(": ", 1)[1].split(" · ")
    return frozenset((r, c) for r, row in enumerate(rows) for c, v in enumerate(row.split()) if v == "1")


def anchor(shape):
    top = min(r for r, _ in shape)
    left = min(c for _, c in shape)
    return frozenset((r - top, c - left) for r, c in shape)


def solve(page):
    source = page.get_by_role("img", name=re.compile(r"^Start shape\. "))
    shape = cells(source.get_attribute("aria-label"))
    for index in range(1, 4):
        step = page.get_by_text(re.compile(rf"^Step {index}: ")).and_(page.locator("flt-semantics span"))
        if not step.count():
            break
        move = STEPS[step.inner_text().split(": ", 1)[1]]
        shape = anchor({move(r, c) for r, c in shape})
    options = page.get_by_role("button", name=re.compile(r"^Option \d+\. Rows from the top: "))
    labels = [option.evaluate("n => n.getAttribute('aria-label') || n.textContent").strip() for option in options.all()]
    matches = [label for label in labels if cells(label) == shape]
    assert len(matches) == 1, (labels, sorted(shape))
    return matches[0], [label for label in labels if label != matches[0]]


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 13):
        expect(semantic_text(page, f"Round {index} of 12")).to_be_visible()
        answer, others = solve(page)
        choice = others[0] if index == 1 else answer
        if index == 2:
            focus_with_tab(page, button(page, choice))
            page.keyboard.press("Enter")
        else:
            press(page, choice)
        heading = "Not this result" if index == 1 else "Correct result"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
            capture(page, button(page, "Next round"), "preview-shape-transformation-recovered-en", evidence)
        if index == 3:
            capture(page, button(page, "Next round"), "preview-shape-transformation-correct-en", evidence)
        press(page, "Next round" if index < 12 else "See results")
    expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-shape-transformation-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Phương án 1. Các hàng từ trên xuống: 1 1 1 · 1 0 0")
    expect(page.get_by_role("heading", name="Đúng kết quả", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-shape-transformation-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=SPA14",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: twelve three-step transformations computed independently with "
                      "exactly one matching option each, 92/100 after one deliberate miss, keyboard choice and recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-spatial-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-shape-transformation")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPA14", title="Shape Transformation", slug="shape-transformation")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

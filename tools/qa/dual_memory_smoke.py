"""Verify exact shape-number tag bindings from the rendered debug preview."""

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


PAIR = re.compile(r"^[A-Za-z]+, number [1-6]$")
STUDIED = re.compile(r"Tag ([A-F]), ([A-Za-z]+, number [1-6])")


def current_tag(page):
    heading = page.get_by_role("heading", name=re.compile(r"^Which pair belongs to tag [A-F]\?$"))
    expect(heading).to_be_visible()
    return heading.inner_text().strip()[-2]


def choices(page):
    return [control.get_attribute("aria-label") or control.inner_text().strip()
            for control in page.get_by_role("button", name=PAIR).all()]


def english(page, evidence):
    standard = page.get_by_role("checkbox", name="Standard", exact=True)
    expect(standard).to_be_enabled()
    rect = standard.bounding_box()
    page.mouse.click(rect["x"] + rect["width"] / 2, rect["y"] + rect["height"] / 2)
    expect(standard).to_be_checked()
    press(page, "Start session")
    for index in range(1, 6):
        expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
        hide = button(page, "Hide the pairs")
        expect(hide).to_be_enabled()
        layout = page.locator("body").aria_snapshot()
        expected = dict(STUDIED.findall(layout))
        assert len(expected) == len(set(expected.values())) == 4, layout
        assert len({part.split(",")[0] for part in expected.values()}) < 4
        assert len({part[-1] for part in expected.values()}) < 4
        if index == 1:
            capture(page, hide, "preview-dual-memory-study-en", evidence)
        press(page, "Hide the pairs")
        expect(button(page, "Show the tags")).to_be_disabled()
        assert not STUDIED.findall(page.locator("body").aria_snapshot())
        press(page, "Show the tags")
        tags = set()
        for position in range(1, 5):
            expect(semantic_text(page, f"Tag {position} of 4")).to_be_visible()
            tag = current_tag(page)
            assert tag not in tags
            tags.add(tag)
            options = choices(page)
            target = expected[tag]
            shape, badge = target.split(",")
            assert len(options) == len(set(options)) == 4 and target in options, options
            partial = next(pair for pair in options if pair.startswith(shape + ",") and pair != target)
            assert any(pair.endswith(badge) and pair != target for pair in options)
            if (index, position) == (1, 2):
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                assert current_tag(page) == tag
                assert choices(page) == options
                assert not STUDIED.findall(page.locator("body").aria_snapshot())
                capture(page, button(page, target), "preview-dual-memory-recovered-en", evidence)
            press(page, partial if (index, position) == (1, 1) else target)
        grade = f"{3 if index == 1 else 4} of 4 pairs correct"
        expect(page.get_by_role("heading", name=grade, exact=True)).to_be_visible()
        review = page.locator("body").aria_snapshot()
        for pair in expected.values():
            assert f"Correct pair · {pair}" in review, review
        press(page, "Next round" if index < 5 else "See results")
    expect(semantic_text(page, "In-app score: 95/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-dual-memory-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Ẩn các cặp")
    press(page, "Hiện các thẻ")
    expect(page.get_by_role("heading", name="Cặp nào thuộc thẻ B?")).to_be_visible()
    press(page, "Hình vuông, số 2")
    expect(page.get_by_role("heading", name="Cặp nào thuộc thẻ A?")).to_be_visible()
    press(page, "Hình tròn, số 2")
    expect(page.get_by_role("heading", name="Đúng 1/2 cặp", exact=True)).to_be_visible()
    review = page.locator("body").aria_snapshot()
    assert "Bạn chọn · Hình vuông, số 2" in review
    assert "Cặp đúng · Hình vuông, số 3" in review
    capture(page, button(page, "Kết thúc luyện tập"), "preview-dual-memory-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=MEM16",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 19/20 exact bindings, partial-match rejection, exact tag recovery and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-dual-memory")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM16", title="Dual Memory", slug="dual-memory")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

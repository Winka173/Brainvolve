"""Verify the physical map targets, exact recovery and documented mobile access."""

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


LANDMARK = r"Observatory|Mill|Inn|Beacon|Monument|Rail depot|Garden|Market"
SITE = (r"Highland trail|Ridge overlook|Pine grove|Quarry bend|Upper river bridge|"
        r"Orchard trail|Trail crossroads|Lower river bridge|Marsh edge|Farm lane|Town turn|Harbor shore")
STUDIED = re.compile(fr"({LANDMARK}) · ({SITE})")


def current(page):
    prompt = semantic_text(page, re.compile(fr"^Place ({LANDMARK})$"))
    expect(prompt).to_be_visible()
    return prompt.inner_text().strip().removeprefix("Place ")


def english(page, evidence):
    standard = page.get_by_role("checkbox", name="Standard", exact=True)
    expect(standard).to_be_enabled()
    rect = standard.bounding_box()
    page.mouse.click(rect["x"] + rect["width"] / 2, rect["y"] + rect["height"] / 2)
    expect(standard).to_be_checked()
    press(page, "Start session")
    for index in range(1, 6):
        expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
        hide = button(page, "Hide the map")
        expect(hide).to_be_enabled()
        structure = page.locator("body").aria_snapshot()
        sites = dict(STUDIED.findall(structure))
        assert len(sites) == len(set(sites.values())) == 4, structure
        if index == 1:
            capture(page, hide, "preview-location-recall-study-en", evidence)
        press(page, "Hide the map")
        expect(button(page, "Show the empty map")).to_be_disabled()
        assert not STUDIED.findall(page.locator("body").aria_snapshot())
        press(page, "Show the empty map")
        expect(page.get_by_role("button", name=re.compile(fr"^({SITE})$"))).to_have_count(9)
        expect(button(page, "Check landmarks")).to_be_disabled()
        previous = None
        for position in range(1, 5):
            landmark = current(page)
            site = sites[landmark]
            if previous:
                expect(button(page, previous)).to_be_disabled()
            if index == position == 1:
                site = next(candidate for candidate in SITE.split("|")
                            if candidate not in sites.values() and button(page, candidate).count())
            press(page, site)
            expect(semantic_text(page, f"{position} of 4 landmarks placed")).to_be_visible()
            previous = f"{landmark} · {site}"
            if index == position == 1:
                next_landmark = current(page)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(semantic_text(page, "1 of 4 landmarks placed")).to_be_visible()
                assert current(page) == next_landmark
                capture(page, button(page, previous), "preview-location-recall-recovered-en", evidence)
                press(page, "Undo last placement")
                expect(semantic_text(page, "0 of 4 landmarks placed")).to_be_visible()
                assert current(page) == landmark
                press(page, site)
            expect(semantic_text(page, f"{position} of 4 landmarks placed")).to_be_visible()
        press(page, "Check landmarks")
        grade = f"{3 if index == 1 else 4} of 4 landmarks correctly placed"
        expect(page.get_by_role("heading", name=grade, exact=True)).to_be_visible()
        press(page, "Next round" if index < 5 else "See results")
    expect(semantic_text(page, "In-app score: 95/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-location-recall-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Ẩn bản đồ")
    press(page, "Hiện bản đồ trống")
    press(page, "Bờ cảng")
    press(page, "Ngã tư đường mòn")
    press(page, "Kiểm tra địa danh")
    expect(page.get_by_role("heading", name="Đặt đúng 2/2 địa danh")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-location-recall-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1240, "height": 860}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MEM18",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 19/20 exact sites, exact pin and next landmark recovery, undo and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-location-recall")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM18", title="Location Recall", slug="location-recall")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

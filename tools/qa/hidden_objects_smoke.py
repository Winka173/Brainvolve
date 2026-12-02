"""Solve the displayed objects and locations with an independent visible-board oracle."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import OBJECT, ROOT, android
from sequence_recall_smoke import semantic_text
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


LOCATION = re.compile(r"^(\w+ with [^·]+) · (Row [1-3], column [1-3])$")
CELL = re.compile(r"^Row [1-3], column [1-3]$")


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                entry = "?game=MEM10"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US", entry=entry,
                )
                press(page, "Start session")
                for index in range(1, 5):
                    expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
                    rendered = semantic_text(page, LOCATION)
                    expect(rendered).to_have_count(3)
                    locations = dict(LOCATION.fullmatch(item).groups() for item in rendered.all_text_contents())
                    assert len(locations) == len(set(locations.values())) == 3
                    if index == 1:
                        capture(page, button(page, "Hide the grid"), "preview-hidden-objects-study-en", evidence)
                    press(page, "Hide the grid")
                    expect(rendered).to_have_count(0)
                    expect(button(page, "Find the locations")).to_be_disabled()
                    press(page, "Find the locations")
                    expect(button(page, CELL)).to_have_count(9)
                    for position in range(1, 4):
                        prompt = semantic_text(page, OBJECT)
                        expect(prompt).to_be_visible()
                        item = prompt.inner_text()
                        chosen = locations[item]
                        if index == 1 and position == 1:
                            chosen = next(cell for cell in button(page, CELL).all_text_contents()
                                          if cell not in locations.values())
                        press(page, chosen)
                        expect(semantic_text(page, f"{position} of 3 objects placed")).to_be_visible()
                        assigned = f"{item} · {chosen}"
                        if position < 3:
                            expect(button(page, assigned)).to_be_disabled()
                            expect(prompt).not_to_have_text(item)
                        if index == 1 and position == 1:
                            following = prompt.inner_text()
                            page.reload(wait_until="domcontentloaded")
                            enable_semantics(page)
                            press(page, "Resume")
                            expect(semantic_text(page, f"{position} of 3 objects placed")).to_be_visible()
                            expect(button(page, assigned)).to_be_disabled()
                            expect(prompt).to_have_text(following)
                            capture(page, button(page, "Undo last placement"), "preview-hidden-objects-recovered-en", evidence)
                            press(page, "Undo last placement")
                            expect(button(page, chosen)).to_be_enabled()
                            expect(prompt).to_have_text(item)
                            press(page, chosen)
                            expect(prompt).to_have_text(following)
                    press(page, "Check locations")
                    grade = f"{3 - (index == 1)} of 3 locations correct"
                    expect(page.get_by_role("heading", name=grade, exact=True)).to_be_visible()
                    assert dict(LOCATION.fullmatch(item).groups() for item in rendered.all_text_contents()) == locations
                    press(page, "Next round" if index < 4 else "See results")
                expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "preview-hidden-objects-result-en", evidence)
                assert not external and not errors, (external, errors)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark", entry=entry,
                )
                press(narrow, "Thử một lượt tập")
                expect(semantic_text(narrow, "Tách có hai vạch · Hàng 2, cột 3")).to_be_visible()
                capture(narrow, button(narrow, "Ẩn lưới"), "preview-hidden-objects-practice-vi-dark", evidence)
                press(narrow, "Ẩn lưới")
                press(narrow, "Tìm các vị trí")
                press(narrow, "Hàng 2, cột 3")
                press(narrow, "Hàng 1, cột 2")
                press(narrow, "Kiểm tra vị trí")
                expect(narrow.get_by_role("heading", name="Đúng 2/2 vị trí", exact=True)).to_be_visible()
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}, debug preview: 11/12 at 92/100, exact occupied cell recovered and undone, and Vietnamese practice verified.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-hidden-objects")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM10", title="Hidden Objects", slug="hidden-objects")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

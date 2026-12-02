"""Check fictional portraits, name binding and interruption in the debug preview."""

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


PORTRAIT = re.compile(r"^Portrait with [^.]+$")
PROFILE = re.compile(r"^(Portrait with [^.]+)\. Name ([A-Z][a-z]+)$")


def current_portrait(page):
    cue = semantic_text(page, PORTRAIT)
    expect(cue).to_be_visible()
    return cue.inner_text()


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                entry = "?game=MEM07"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US", entry=entry,
                )
                press(page, "Start session")
                for index in range(1, 5):
                    expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
                    profiles = semantic_text(page, PROFILE)
                    expect(profiles).to_have_count(3)
                    names = dict(PROFILE.fullmatch(profile).groups() for profile in profiles.all_text_contents())
                    assert len(names) == 3 and len(set(names.values())) == 3
                    if index == 1:
                        capture(page, button(page, "Hide portraits"), "preview-face-name-study-en", evidence)
                    press(page, "Hide portraits")
                    expect(profiles).to_have_count(0)
                    expect(button(page, "Match the names")).to_be_disabled()
                    press(page, "Match the names")
                    seen = set()
                    for position in range(1, 4):
                        portrait = current_portrait(page)
                        assert portrait not in seen
                        seen.add(portrait)
                        answer = names[portrait]
                        if index == 1 and position == 1:
                            labels = [node.get_attribute("aria-label") or node.inner_text().strip()
                                      for node in page.get_by_role("button").all()]
                            options = [name for name in labels if name not in {"Pause", "Back"}
                                       and re.fullmatch(r"[A-Z][a-z]+", name)]
                            answer = next(name for name in options if name not in names.values())
                        press(page, answer)
                        expect(semantic_text(page, f"{position} of 3 assigned")).to_be_visible()
                        if index == 1 and position == 1:
                            following = current_portrait(page)
                            page.reload(wait_until="domcontentloaded")
                            enable_semantics(page)
                            press(page, "Resume")
                            expect(semantic_text(page, "1 of 3 assigned")).to_be_visible()
                            assert current_portrait(page) == following
                            expect(button(page, answer)).to_be_disabled()
                            capture(page, button(page, "Undo last assignment"),
                                    "preview-face-name-recovered-en", evidence)
                    assert seen == set(names)
                    press(page, "Check assignments")
                    grade = f"{3 - (index == 1)} of 3 names matched"
                    expect(page.get_by_role("heading", name=grade, exact=True)).to_be_visible()
                    press(page, "Next round" if index < 4 else "See results")
                expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
                expect(semantic_text(page, "11 of 12 names matched")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "preview-face-name-result-en", evidence)
                assert not external and not errors, (external, errors)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark", entry=entry,
                )
                press(narrow, "Thử một lượt tập")
                expect(semantic_text(narrow, "Chân dung tóc xoăn, đeo kính tròn. Tên An")).to_be_visible()
                expect(semantic_text(narrow, "Chân dung tóc xoăn, quàng khăn. Tên Bảo")).to_be_visible()
                capture(narrow, button(narrow, "Ẩn chân dung"), "preview-face-name-practice-vi-dark", evidence)
                press(narrow, "Ẩn chân dung")
                press(narrow, "Ghép tên")
                expect(semantic_text(narrow, "Chân dung tóc xoăn, quàng khăn")).to_be_visible()
                press(narrow, "Bảo")
                press(narrow, "An")
                press(narrow, "Kiểm tra các cặp")
                expect(narrow.get_by_role("heading", name="Ghép đúng 2/2 tên", exact=True)).to_be_visible()
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}, debug preview: 11/12 at 92/100, an exact assignment resumed after reload, and both Vietnamese portraits matched.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-face-name")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM07", title="Face & Name", slug="face-name")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

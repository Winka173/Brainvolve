"""Exercise the optional arithmetic assessment in a real release browser."""

import argparse
import functools
import hashlib
import json
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from primary_navigation_smoke import tab
from quick_addition_smoke import EQUATION, solve
from settings_smoke import click
from training_setup_smoke import reveal, snapshot
from web_smoke import QuietHandler, button, enable_semantics, observe_errors, press, start_page


TITLE = "Arithmetic assessment"
DESKTOP = {"width": 1260, "height": 860}


def enter_train(page):
    click(page, tab(page, "Train"))
    reveal(page, button(page, TITLE))
    press(page, TITLE)


def submit_round(page, number):
    expect(page.get_by_text(f"Round {number} of 12", exact=True)).to_be_visible()
    if number == 12:
        press(page, "Skip this question")
    else:
        field = page.get_by_role("textbox", name="Your answer", exact=True)
        expect(field).to_be_focused()
        page.keyboard.type(solve(page.get_by_role("heading", name=EQUATION).aria_snapshot()))
        page.keyboard.press("Enter")
    expect(page.locator("flt-semantics span").filter(has_text="Response recorded.")).to_be_visible()
    expect(page.get_by_text(re.compile(r"^Correct\. The sum is")).first).to_have_count(0)
    press(page, "See results" if number == 12 else "Next round")


def run(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/"
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                context = browser.new_context(viewport=DESKTOP, locale="en-US")
                page = context.new_page()
                external, errors = [], []
                observe_errors(page, errors)
                page.on("request", lambda request: external.append(request.url)
                        if request.url.startswith(("http:", "https:"))
                        and not request.url.startswith(url) else None)
                page.goto(url, wait_until="domcontentloaded")
                enable_semantics(page)
                page.wait_for_function("navigator.serviceWorker.controller?.scriptURL.endsWith('/offline-worker.js')", timeout=20000)
                press(page, "Training setup")
                reveal(page, button(page, TITLE))
                press(page, TITLE)
                snapshot(page, button(page, "Start assessment"), "web-assessment-overview-en", evidence)
                press(page, "Start assessment")
                submit_round(page, 1)
                heading = page.get_by_role("heading", name=EQUATION)
                expect(page.get_by_text("Round 2 of 12", exact=True)).to_be_visible()
                second = EQUATION.search(heading.aria_snapshot()).group()
                page.context.set_offline(True)
                response = page.reload(wait_until="domcontentloaded")
                assert response and response.from_service_worker
                enable_semantics(page)
                enter_train(page)
                snapshot(page, button(page, "Resume"), "web-assessment-recovery-en", evidence)
                press(page, "Resume")
                expect(heading).to_have_accessible_name(second)
                for number in range(2, 13):
                    submit_round(page, number)
                expect(page.get_by_text("92 / 100", exact=True)).to_be_visible()
                snapshot(page, button(page, "Retake assessment"), "web-assessment-result-en", evidence)
                press(page, "Back")
                click(page, tab(page, "Insights"))
                expect(page.get_by_text("Completed sessions will appear here.", exact=True)).to_be_visible()
                click(page, tab(page, "Journey"))
                expect(page.get_by_role("group", name=re.compile(r"^0 XP earned\b"))).to_be_visible()
                click(page, tab(page, "Home"))
                reveal(page, button(page, "Progress backup"))
                press(page, "Progress backup")
                press(page, "Prepare backup file")
                with page.expect_download() as download:
                    press(page, "Save backup file")
                raw = download.value.path().read_bytes()
                archive = json.loads(raw)
                payload = json.loads(archive["payload"])
                assert archive["version"] in (7, 18) and archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
                attempt, = payload["assessment"]["sessions"]
                assert payload["assessment"]["version"] == 1 and not payload["sessions"]
                assert len(attempt["answers"]) == 12 and attempt["answers"].count(None) == 1
                assert not external and all(error == "An unknown error occurred when fetching the script." for error in errors), (external, errors)

                restored, external, errors = start_page(browser, url, viewport=DESKTOP, locale="en-US")
                press(restored, "Progress backup")
                with restored.expect_file_chooser() as chooser:
                    press(restored, "Open backup file")
                chooser.value.set_files({"name": "brainvolve-progress.json", "mimeType": "application/json", "buffer": raw})
                preview = restored.get_by_role("heading", name=re.compile(r"^Backup preview.*1 arithmetic assessment attempt"))
                expect(preview).to_be_visible()
                press(restored, "Merge with local progress")
                expect(restored.get_by_text(re.compile(r"Imported 1.*Updated 0")).first).to_be_visible()
                press(restored, "Back")
                enter_train(restored)
                press(restored, "View last result")
                expect(restored.get_by_text("92 / 100", exact=True)).to_be_visible()
                press(restored, "Retake assessment")
                expect(restored.get_by_text("Round 1 of 12", exact=True)).to_be_visible()
                assert not external and not errors, (external, errors)

                narrow, external, errors = start_page(browser, url, viewport={"width": 393, "height": 824}, locale="vi-VN", color_scheme="dark")
                press(narrow, "Thiết lập luyện tập")
                reveal(narrow, button(narrow, "Đánh giá phép cộng"))
                press(narrow, "Đánh giá phép cộng")
                snapshot(narrow, button(narrow, "Bắt đầu đánh giá"), "web-assessment-overview-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print("Chrome: first-run assessment resumed its exact second sum offline, scored 92/100, left history and XP empty, and round-tripped through a real v7 archive.")
                print("Chrome: the narrow Vietnamese first-run entry opened the localized assessment.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--evidence", default="build/audit-evidence")
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    run(Path(args.build).resolve(), evidence)


if __name__ == "__main__":
    main()

"""Exercise local progress reset and recovery in a disposable Chrome context."""

import argparse
import functools
import json
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from garden_smoke import choose, solve_memory
from settings_smoke import click
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


def run(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                page, external, errors = start_page(
                    browser, f"http://127.0.0.1:{server.server_port}/",
                    viewport={"width": 1160, "height": 1000}, locale="en-US",
                )
                press(page, "Settings")
                dark = page.get_by_role("checkbox", name="Dark", exact=True)
                click(page, dark)
                expect(dark).to_be_checked()
                press(page, "Back")
                solve_memory(page)
                press(page, "Daily Training")
                replace = page.get_by_role("button", name=re.compile(r"^Replace ")).first
                expect(replace).to_be_enabled()
                skip = page.get_by_role("button", name=re.compile(r"^Skip ")).first
                click(page, skip)
                expect(page.get_by_text(re.compile("0 completed.*1 skipped")).first).to_be_visible()
                press(page, "Back")
                press(page, "Mind Garden")
                press(page, "Fern · 2 available")
                choose(page, "Row 1, column 1: Empty plot")
                choose(page, "Place here")
                expect(button(page, "Row 1, column 1: Fern")).to_be_enabled()
                press(page, "Back")

                press(page, "Progress backup")
                press(page, "Prepare backup file")
                with page.expect_download() as saved:
                    press(page, "Save backup file")
                file = saved.value.path()
                backup = json.loads(file.read_bytes())
                assert backup["version"] in (8, 18)
                press(page, "Reset local progress")
                explanation = page.get_by_role("alertdialog")
                expect(explanation).to_be_visible()
                assert "Reset local progress" in explanation.aria_snapshot()
                page.wait_for_timeout(400)
                capture(page, explanation, "web-local-reset-confirmation-en", evidence)
                press(page, "Cancel")
                expect(explanation).to_have_count(0)
                press(page, "Back")
                press(page, "Session history")
                preserved = page.get_by_role("heading", name=re.compile(r"^Memory Grid.*500 \/ 500", re.S))
                expect(preserved).to_be_visible()
                press(page, "Back")

                press(page, "Progress backup")
                press(page, "Reset local progress")
                press(page, "Delete progress")
                status = page.locator("flt-semantics span").filter(has_text="Local progress was deleted.")
                expect(status).to_be_visible()
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Settings")
                expect(dark).to_be_checked()
                press(page, "Back")
                press(page, "Session history")
                expect(page.get_by_text("Completed sessions will appear here.", exact=True)).to_be_visible()
                press(page, "Back")
                press(page, "Journey")
                expect(page.get_by_role("group", name=re.compile(r"^0 XP earned\b"))).to_be_visible()
                press(page, "Back")
                press(page, "Daily Training")
                expect(page.get_by_text(re.compile("0 completed.*0 skipped")).first).to_be_visible()
                press(page, "Back")
                press(page, "Mind Garden")
                expect(button(page, "Row 1, column 1: Empty plot")).to_be_enabled()
                press(page, "Back")

                press(page, "Progress backup")
                with page.expect_file_chooser() as picker:
                    press(page, "Open backup file")
                picker.value.set_files(str(file))
                press(page, "Merge with local progress")
                expect(page.get_by_text(re.compile("Imported 1.*Updated 0")).first).to_be_visible()
                assert not external and not errors, (external, errors)
                print("Chrome: cancellation kept the real result. Confirmed reset cleared history, XP, plan edits and garden after reload, retained dark mode, and the saved file restored progress.")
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

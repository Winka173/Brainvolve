"""Verify a Cognivia Web cache can relaunch after its origin stops listening."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from web_smoke import QuietHandler, button, capture, enable_semantics, launch_browser, observe_errors, press, resume_round


def run(build, output, browser_name):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/"
        try:
            with sync_playwright() as playwright:
                browser = launch_browser(playwright, browser_name)
                context = browser.new_context(
                    viewport={"width": 1100, "height": 760}, locale="en-US"
                )
                errors = []
                external = []

                def open_page():
                    page = context.new_page()
                    observe_errors(page, errors)
                    page.on("request", lambda request: external.append(request.url)
                            if request.url.startswith(("http:", "https:"))
                            and not request.url.startswith(url) else None)
                    return page

                page = open_page()
                page.goto(url, wait_until="domcontentloaded")
                enable_semantics(page)
                page.wait_for_function(
                    "navigator.serviceWorker.controller?.scriptURL.endsWith('/offline-worker.js')",
                    timeout=20000,
                )

                press(page, "Play Memory Grid")
                page.get_by_role("switch", name=re.compile("Self-paced preview")).click()
                press(page, "Start session")
                targets = page.get_by_text(re.compile(r"^Row \d, column \d, marked$"))
                expect(targets).to_have_count(3)
                first_marks = targets.all_text_contents()
                press(page, "Hide marks")
                for label in first_marks:
                    press(page, label.removesuffix(", marked"))
                press(page, "Check answer")
                press(page, "Next round")
                expect(page.get_by_text("Round 2 of 5", exact=True)).to_be_visible()
                expect(targets).to_have_count(3)
                next_marks = set(targets.all_text_contents())
                assert not errors, errors

                # A closed HTTP listener rules out HTTP cache revalidation.
                server.shutdown()
                server.server_close()
                context.set_offline(True)
                page.close()
                page = open_page()
                response = page.goto(url, wait_until="domcontentloaded")
                assert response and response.from_service_worker, "Relaunch did not use the release cache."
                enable_semantics(page)
                press(page, "Play Memory Grid")
                capture(page, button(page, "Resume"), "web-offline-checkpoint-en", output)
                resume_round(page, 2)
                targets = page.get_by_text(re.compile(r"^Row \d, column \d, marked$"))
                expect(targets).to_have_count(3)
                assert set(targets.all_text_contents()) == next_marks
                press(page, "Hide marks")
                for label in next_marks:
                    press(page, label.removesuffix(", marked"))
                press(page, "Check answer")
                expect(page.get_by_text("All marks found", exact=True)).to_be_visible()
                assert not external, external
                # Chromium can check for a replacement worker during a reload.
                # With the origin gone the browser emits this diagnostic without a URL.
                if errors == ["An unknown error occurred when fetching the script."]:
                    print("Chromium's worker update check reported the disconnected origin.")
                else:
                    assert not errors, errors
                print(f"{browser_name} {browser.version}: a new tab relaunched from the app cache with the origin down, restored round 2, and wrote to SQLite offline.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--browser", default="chrome", choices=("chrome", "msedge", "firefox"))
    parser.add_argument("--evidence", default="build/audit-evidence")
    args = parser.parse_args()
    build = Path(args.build).resolve()
    if not (build / "offline-worker.js").is_file():
        raise SystemExit("Package the Web build with python tools/build_web.py first.")
    output = Path(args.evidence).resolve()
    output.mkdir(parents=True, exist_ok=True)
    run(build, output, args.browser)


if __name__ == "__main__":
    main()

"""Verify history shows only actual completed sessions from the local database."""

import argparse
import functools
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from game_library_smoke import GAME_TITLES
from settings_smoke import click
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1080, "height": 880}, locale="en-US"
                )
                press(page, "Session history")
                expect(page.get_by_text("Completed sessions will appear here.", exact=True)).to_be_visible()
                press(page, "Back")
                press(page, "Play Memory Grid")
                pace = page.get_by_role("switch", name=re.compile("Self-paced preview"))
                click(page, pace)
                expect(pace).to_be_checked()
                press(page, "Start session")
                for round_number in range(1, 6):
                    expect(page.get_by_text(f"Round {round_number} of 5", exact=True)).to_be_visible()
                    marks = page.get_by_text(re.compile(r"^Row \d, column \d, marked$"))
                    expect(marks).to_have_count(3)
                    visible = marks.all_text_contents()
                    press(page, "Hide marks")
                    for mark in visible:
                        press(page, mark.removesuffix(", marked"))
                    press(page, "Check answer")
                    press(page, "See results" if round_number == 5 else "Next round")
                expect(page.get_by_text("500 / 500", exact=True)).to_be_visible()
                press(page, "Done")
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Session history")
                completed_memory = re.compile(r"^Memory Grid\b.*Starter.*Self-paced.*500 \/ 500", re.S)
                record = page.get_by_role("heading", name=completed_memory)
                expect(record).to_be_visible()
                capture(page, record, "web-session-history-en", evidence)
                click(page, page.get_by_role("checkbox", name="All games", exact=True))
                option = page.get_by_role("button", name="Logic Grid", exact=True)
                click(page, option)
                expect(page.get_by_text("Completed sessions will appear here.", exact=True)).to_be_visible()
                press(page, "Personal bests")
                title = page.get_by_role("heading", name="Personal bests", exact=True)
                expect(title).to_be_visible()
                expect(page.get_by_text("Complete a scored session to set a personal best for this game.", exact=True)).to_be_visible()
                press(page, "Back")
                click(page, page.get_by_role("checkbox", name="Logic Grid", exact=True))
                click(page, page.get_by_role("button", name="Memory Grid", exact=True))
                press(page, "Personal bests")
                expect(title).to_be_visible()
                expect(page.get_by_role("heading", name="Session history", exact=True)).to_have_count(0)
                best = page.get_by_role(
                    "heading", name=re.compile(r"^Memory Grid\b.*Starter.*Self-paced.*Scoring version 1.*500 \/ 500", re.S),
                )
                expect(best).to_be_visible()
                # The semantic tree changes before Flutter finishes painting the route.
                page.wait_for_timeout(400)
                capture(page, best, "web-personal-bests-en", evidence)
                assert not external and not errors, (external, errors)
                print("Chrome: empty new history, actual 500/500 in a self-paced Memory Grid session after reload, and the mode-labeled personal best from that same score.")
        finally:
            server.shutdown()


def android(serial, evidence, required_games):
    package = "com.example.cognivia"
    dump = "/data/local/tmp/cognivia-history-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return [(row.get("content-desc") or row.get("text") or "", row)
                for row in ElementTree.fromstring(adb("shell", "cat", dump)).iter("node")]

    def tap(node):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    def swipe():
        adb("shell", "input", "swipe", "510", "1760", "510", "890", "380")

    adb("shell", "am", "force-stop", package)
    adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
    for _ in range(12):
        route = next((node for text, node in nodes() if text == "Session history"), None)
        if route is not None:
            tap(route)
            break
        swipe()
    else:
        raise AssertionError("Couldn't reach Session history.")

    expected = set(required_games)
    seen = set()
    for index in range(12):
        content = [text for text, _ in nodes()]
        assert "Saved results couldn’t be opened." not in content
        if index == 0:
            (evidence / "android-session-history.png").write_bytes(adb("exec-out", "screencap", "-p"))
        seen.update(name for name in expected if any(text == name or text.startswith(name + "\n") for text in content))
        if seen == expected:
            assert any("/ 500" in text or "/ 100" in text for text in content), content
            print("Android emulator: actual completed session scores are visible in the history screen.")
            return
        swipe()
    raise AssertionError(f"No completed rows for: {expected - seen}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", default="build/audit-evidence")
    parser.add_argument("--require-games", nargs="+", choices=GAME_TITLES, default=["Memory Grid"])
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, evidence, args.require_games)
    else:
        chrome(Path(args.build).resolve(), evidence)


if __name__ == "__main__":
    main()

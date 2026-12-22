"""Earn XP from real play and verify the Journey screen after restart."""

import argparse
import functools
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from garden_smoke import choose, solve_memory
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
                choose(page, "Journey")
                starter = page.get_by_role("heading", name=re.compile(r"^Level 1\b"))
                expect(starter).to_be_visible()
                assert "0 XP earned" in page.locator("body").aria_snapshot()
                press(page, "Back")
                solve_memory(page)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                choose(page, "Journey")
                expect(starter).to_be_visible()
                snapshot = page.locator("body").aria_snapshot()
                assert "10 XP earned" in snapshot
                assert "10 of 50 XP toward the next level" in snapshot
                assert "First completed session" in snapshot and "Earned" in snapshot
                capture(page, starter, "web-journey-earned-en", evidence)
                press(page, "Mind Garden")
                expect(button(page, "Flowers · 2 available")).to_be_enabled()
                assert not external and not errors, (external, errors)
                print("Chrome: one real completed Memory Grid session credited 10 XP and unlocked flowers. Reloading preserved the award.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-journey-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return [(row.get("content-desc") or row.get("text") or "", row)
                for row in ElementTree.fromstring(adb("shell", "cat", dump)).iter("node")]

    def tap(node):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    adb("shell", "am", "force-stop", package)
    adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
    for _ in range(12):
        route = next((row for text, row in nodes() if text == "Journey"), None)
        if route is not None:
            tap(route)
            break
        adb("shell", "input", "swipe", "510", "1820", "510", "900", "380")
    else:
        raise AssertionError("Couldn't reach Journey.")
    visible = " ".join(text for text, _ in nodes())
    assert re.search(r"\b[1-9]\d* XP earned\b", visible), visible
    assert "First completed session" in visible and "Earned" in visible
    (evidence / "android-journey-earned.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print("Android emulator: schema upgrade populated Journey from actual completed native history.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", default="build/audit-evidence")
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, evidence)
    else:
        chrome(Path(args.build).resolve(), evidence)


if __name__ == "__main__":
    main()

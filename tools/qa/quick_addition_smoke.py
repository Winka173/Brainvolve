"""Solve rendered integer equations through Chrome and Android entry controls."""

import argparse
import functools
import hashlib
import json
import re
import subprocess
import threading
import time
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from history_smoke import verify_files
from primary_navigation_smoke import tab
from settings_smoke import click
from training_setup_smoke import reveal, snapshot
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


EQUATION = re.compile(r"Calculate (\d+) plus (\d+)")


def solve(text):
    return str(sum(map(int, EQUATION.search(text).groups())))


def verify_measured_result(page, browser, url, evidence, elapsed_ms):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as download:
        press(page, "Save backup file")
    raw = download.value.path().read_bytes()
    archive = json.loads(raw)
    assert archive["version"] in (9, 18)
    assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
    completed, = json.loads(archive["payload"])["sessions"]
    assert completed["game"] == "MAT01" and completed["completedMs"] is not None
    assert 800 <= completed["activeMs"] <= elapsed_ms - 3500, (completed, elapsed_ms)
    minutes, seconds = divmod(completed["activeMs"] // 1000, 60)

    restored, requests, errors = start_page(
        browser, url, viewport={"width": 1100, "height": 850}, locale="en-US",
    )
    reveal(restored, button(restored, "Progress backup"))
    press(restored, "Progress backup")
    with restored.expect_file_chooser() as chooser:
        press(restored, "Open backup file")
    chooser.value.set_files({"name": "brainvolve-progress.json", "mimeType": "application/json", "buffer": raw})
    press(restored, "Merge with local progress")
    expect(restored.get_by_text("Imported 1 · Updated 0", exact=True).last).to_be_visible()
    press(restored, "Back")
    click(restored, tab(restored, "Insights"))
    score = restored.get_by_role("heading", name=re.compile(r"^Quick Addition.*100 \/ 100", re.S))
    expect(score).to_be_visible()
    press(restored, "Export history")
    downloads = {}
    for extension in ("csv", "json"):
        with restored.expect_download() as saved:
            press(restored, f"Save {extension.upper()}")
        downloads[extension] = saved.value.path().read_bytes()
    exported, = verify_files(downloads["csv"], downloads["json"], None)
    assert exported["session_id"] == completed["id"]
    assert exported["active_ms"] == completed["activeMs"]
    press(restored, "Back")
    press(restored, "Training activity")
    restored.context.set_offline(True)
    window = restored.get_by_role("checkbox", name="Last 365 days")
    click(restored, window)
    expect(window).to_be_checked()
    activity = f"- text: /Active time · {minutes} min {seconds} sec Measured in 1 of 1 completed session\\./"
    expect(restored.locator("body")).to_match_aria_snapshot(activity)
    snapshot(restored, restored.get_by_role("heading", name="Training activity"), "web-quick-addition-time-restored", evidence)
    assert not requests and not errors, (requests, errors)
    print(f"Chrome: measured {completed['activeMs']} ms across {elapsed_ms} ms wall time and restored it alongside 100/100 from the real v9 file.")


def chrome(build, evidence, observe_active_time=False):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(browser, url, viewport={"width": 1260, "height": 850}, locale="en-US")
                press(page, "Play Quick Addition")
                press(page, "Try a practice round")
                equation = page.get_by_role("heading", name=EQUATION)
                expect(equation).to_be_visible()
                field = page.get_by_role("textbox", name="Your answer", exact=True)
                expect(field).to_be_focused()
                page.keyboard.type("4.5")
                page.keyboard.press("Enter")
                expect(page.locator("flt-semantics span").filter(has_text="Enter a whole number with 1 to 4 digits.")).to_be_visible()
                expect(equation).to_have_accessible_name("Calculate 28 plus 17")
                expect(field).to_be_focused()
                page.keyboard.press("Control+a")
                page.keyboard.type("45")
                page.keyboard.press("Enter")
                capture(page, button(page, "Done with practice"), "web-quick-addition-practice-en", evidence)
                press(page, "Done with practice")
                started = time.monotonic()
                press(page, "Start session")
                for index in range(12):
                    expect(page.get_by_text(f"Round {index+1} of 12", exact=True)).to_be_visible()
                    expect(equation).to_be_visible()
                    if index == 0:
                        capture(page, equation, "web-quick-addition-active-en", evidence)
                    if index == 1:
                        original = EQUATION.search(equation.aria_snapshot()).group()
                        if observe_active_time:
                            page.wait_for_timeout(900)
                            press(page, "Pause")
                            expect(button(page, "Resume")).to_be_enabled()
                            page.wait_for_timeout(4000)
                        page.reload(wait_until="domcontentloaded")
                        enable_semantics(page)
                        press(page, "Play Quick Addition")
                        capture(page, button(page, "Resume"), "web-quick-addition-recovery-en", evidence)
                        press(page, "Resume")
                        expect(equation).to_have_accessible_name(original)
                    expect(field).to_be_focused()
                    page.keyboard.type(solve(equation.aria_snapshot()))
                    page.keyboard.press("Enter")
                    press(page, "See results" if index == 11 else "Next round")
                expect(page.get_by_text("100 / 100", exact=True)).to_be_visible()
                elapsed_ms = round((time.monotonic() - started) * 1000)
                capture(page, button(page, "Play another session"), "web-quick-addition-result-en", evidence)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Play Quick Addition")
                press(page, "View last result")
                expect(page.get_by_text("100 / 100", exact=True)).to_be_visible()
                assert not external and not errors, (external, errors)
                print("Chrome EN: corrected invalid input by keyboard, recovered the exact next expression after reload and reopened the persisted 100/100 result.")
                if observe_active_time:
                    verify_measured_result(page, browser, url, evidence, elapsed_ms)

                narrow, external, errors = start_page(browser, url, viewport={"width": 393, "height": 824}, locale="vi-VN", color_scheme="dark")
                press(narrow, "Chơi Cộng nhanh")
                press(narrow, "Thử một lượt tập")
                capture(narrow, narrow.get_by_role("heading", name="Tính 28 cộng 17"), "web-quick-addition-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print("Chrome narrow dark VI: rendered an accessible localized addition expression.")
        finally:
            server.shutdown()


def android(serial, evidence, assessment=False, observe_active_time=False):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-addition-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return list(ElementTree.fromstring(adb("shell", "cat", dump)).iter("node"))

    def snapshot():
        return "\n".join(node.get("content-desc") or node.get("text") or "" for node in nodes())

    def tap(label, *, class_name=None, scroll=False):
        for _ in range(4 if scroll else 1):
            for node in nodes():
                if (class_name and node.get("class") == class_name) or label in (
                    (node.get("content-desc") or "").split("\n")[0], node.get("text")
                ):
                    x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
                    adb("shell", "input", "tap", str((x1+x2)//2), str((y1+y2)//2))
                    return
            if scroll:
                adb("shell", "input", "swipe", "510", "1780", "510", "1050", "300")
        raise AssertionError(f"Control unavailable: {label}")

    def capture_android(name):
        (evidence / f"{name}.png").write_bytes(adb("exec-out", "screencap", "-p"))

    def open_game():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
        if assessment:
            tap("Train", scroll=True)
            tap("Arithmetic assessment", scroll=True)
        else:
            tap("Play Quick Addition", scroll=True)

    evidence_prefix = "android-assessment" if assessment else "android-quick-addition"

    open_game()
    if "Discard saved session" in snapshot():
        if observe_active_time:
            raise AssertionError("Use a QA emulator with no unfinished Quick Addition practice session.")
        tap("Discard saved session")
        tap("Discard saved session")
    tap("Start assessment" if assessment else "Start session")
    for index in range(12):
        rendered = snapshot()
        assert f"Round {index+1} of 12" in rendered, rendered
        if index == 0:
            capture_android(f"{evidence_prefix}-active")
        if index == 1:
            if observe_active_time:
                adb("shell", "input", "keyevent", "KEYCODE_HOME")
                time.sleep(7)
            open_game()
            assert "Your saved session has one completed question." in snapshot()
            capture_android(f"{evidence_prefix}-recovery")
            tap("Resume")
            assert EQUATION.search(snapshot()).group() == EQUATION.search(rendered).group()
        tap("Your answer", class_name="android.widget.EditText")
        adb("shell", "input", "text", solve(rendered))
        adb("shell", "input", "keyevent", "4")
        tap("Submit answer" if assessment else "Check answer", scroll=True)
        if assessment:
            assert "Response recorded." in snapshot()
        tap("See results" if index == 11 else "Next round", scroll=True)
    assert "100 / 100" in snapshot()
    capture_android(f"{evidence_prefix}-result")
    open_game()
    tap("View last result")
    assert "100 / 100" in snapshot()
    if assessment:
        assert "Assessment score" in snapshot()
        print("Android emulator: arithmetic assessment resumed the same second question after force-stop and reopened its separate 100/100 result.")
        return
    print("Android emulator: restored the next expression after force-stop and reopened the persisted 100/100 result after a second process restart.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--emulator")
    parser.add_argument("--assessment", action="store_true", help="Use the native Train assessment route.")
    parser.add_argument("--observe-active-time", action="store_true")
    parser.add_argument("--evidence", default="build/audit-evidence")
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, evidence, assessment=args.assessment, observe_active_time=args.observe_active_time)
    elif args.assessment:
        parser.error("--assessment needs --emulator. Use addition_assessment_smoke.py for Chrome.")
    else:
        chrome(Path(args.build).resolve(), evidence, args.observe_active_time)


if __name__ == "__main__":
    main()

"""Verify the rendered Reaction Tap cue and actual input on Chrome and Android."""

import argparse
import functools
import hashlib
import json
import re
import subprocess
import threading
import time
from http.server import ThreadingHTTPServer
from io import BytesIO
from pathlib import Path
from statistics import median
from xml.etree import ElementTree

from PIL import Image
from playwright.sync_api import expect, sync_playwright

from primary_navigation_smoke import tab
from settings_smoke import click
from training_setup_smoke import reveal, snapshot
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


def observe_active_time(page, evidence, wall_ms, original_time):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    archive = json.loads(saved.value.path().read_bytes())
    payload = archive["payload"]
    assert archive["version"] in (13, 18)
    assert archive["sha256"] == hashlib.sha256(payload.encode()).hexdigest()
    row, = json.loads(payload)["sessions"]
    assert row["game"] == "SPD01" and row["completedMs"] is not None
    assert len(row["trials"]) == 8 and all(outcome == "hit" for outcome, _ in row["trials"])
    recorded_ms = int(median(value for _, value in row["trials"])) // 1000
    assert recorded_ms == int(re.search(r"[\d,]+", original_time).group().replace(",", ""))
    active_ms = row["activeMs"]
    assert 8000 <= active_ms <= wall_ms - 2000, (active_ms, wall_ms)
    press(page, "Back")
    click(page, tab(page, "Insights"))
    press(page, "Training activity")
    page.context.set_offline(True)
    year = page.get_by_role("checkbox", name="Last 365 days")
    click(page, year)
    expect(year).to_be_checked()
    minutes, seconds = divmod(active_ms // 1000, 60)
    summary = f"- text: /Active time · {minutes} min {seconds} sec Measured in 1 of 1 completed session\\./"
    expect(page.locator("body")).to_match_aria_snapshot(summary)
    snapshot(page, year, "web-reaction-tap-active-time-insights", evidence)
    print(f"Chrome: v13 saved {active_ms} ms across {wall_ms} ms wall time. Offline Insights matched the total and the result retained its original median.")


def chrome(build, evidence, measure):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(browser, url, viewport={"width": 1260, "height": 850}, locale="en-US")
                press(page, "Play Reaction Tap")
                press(page, "Try a practice round")
                press(page, "Begin trial")
                press(page, "Wait for the signal")
                expect(page.locator("flt-semantics span").filter(has_text=re.compile(r"^False start$"))).to_be_visible()
                capture(page, button(page, "Done with practice"), "web-reaction-tap-early-en", evidence)
                press(page, "Done with practice")
                started = time.monotonic()
                press(page, "Start session")
                for index in range(8):
                    expect(page.get_by_text(f"Round {index + 1} of 8", exact=True)).to_be_visible()
                    press(page, "Begin trial")
                    if index == 0:
                        capture(page, button(page, "Wait for the signal"), "web-reaction-tap-wait-en", evidence)
                        press(page, "Pause")
                        assert button(page, "Tap now").count() == 0
                        if measure:
                            expect(button(page, "Resume")).to_be_enabled()
                            page.wait_for_timeout(2400)
                        press(page, "Resume")
                        expect(page.get_by_text("Start this trial again", exact=True)).to_be_visible()
                        press(page, "Begin trial")
                    if index == 1:
                        expect(button(page, "Wait for the signal")).to_be_visible()
                        if measure:
                            press(page, "Pause")
                            expect(button(page, "Resume")).to_be_enabled()
                        page.reload(wait_until="domcontentloaded")
                        enable_semantics(page)
                        press(page, "Play Reaction Tap")
                        expect(page.get_by_text("Your saved session has one recorded trial.", exact=True)).to_be_visible()
                        capture(page, button(page, "Resume"), "web-reaction-tap-recovery-en", evidence)
                        press(page, "Resume")
                        expect(page.get_by_text("Round 2 of 8", exact=True)).to_be_visible()
                        press(page, "Begin trial")
                    cue = button(page, "Tap now")
                    expect(cue).to_be_visible(timeout=5000)
                    if index == 0:
                        capture(page, cue, "web-reaction-tap-go-en", evidence)
                    if index % 2 == 0:
                        page.keyboard.press("Space")
                    else:
                        press(page, "Tap now")
                    expect(page.locator("flt-semantics span").filter(has_text=re.compile(r"^Response in [\d,]+ ms$"))).to_be_visible()
                    press(page, "See results" if index == 7 else "Next round")
                expect(page.get_by_text("100 / 100", exact=True)).to_be_visible()
                wall_ms = round((time.monotonic() - started) * 1000)
                expect(page.get_by_text("8 on time · 0 false starts · 0 missed", exact=True)).to_be_visible()
                time_label = page.get_by_text(re.compile(r"^Median response time: [\d,]+ ms$"))
                expect(time_label).to_be_visible()
                original_time = time_label.inner_text()
                capture(page, button(page, "Play another session"), "web-reaction-tap-result-en", evidence)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Play Reaction Tap")
                press(page, "View last result")
                expect(page.get_by_text("100 / 100", exact=True)).to_be_visible()
                expect(time_label).to_have_text(original_time)
                assert not external and not errors, (external, errors)
                print("Chrome EN: retained one committed outcome and re-armed the interrupted trial after reload. Persisted the 100/100 result and exact median.")
                if measure:
                    observe_active_time(page, evidence, wall_ms, original_time)

                narrow, external, errors = start_page(browser, url, viewport={"width": 393, "height": 824}, locale="vi-VN", color_scheme="dark")
                press(narrow, "Chơi Chạm phản xạ")
                press(narrow, "Thử một lượt tập")
                press(narrow, "Bắt đầu lượt thử")
                expect(button(narrow, "Chạm ngay")).to_be_visible(timeout=5000)
                capture(narrow, button(narrow, "Chạm ngay"), "web-reaction-tap-vi-dark", evidence)
                press(narrow, "Chạm ngay")
                expect(narrow.get_by_role("button", name="Kết thúc luyện tập", exact=False)).to_be_visible()
                assert not external and not errors, (external, errors)
                print("Chrome narrow dark VI: localized untimed cue rendered and accepted a pointer response.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-reaction-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return list(ElementTree.fromstring(adb("shell", "cat", dump)).iter("node"))

    def captions(node):
        return node.get("content-desc") or node.get("text") or ""

    def bounds(node):
        return tuple(map(int, re.findall(r"\d+", node.get("bounds"))))

    def click(rect):
        x1, y1, x2, y2 = rect
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    def tap(label, scroll=False):
        for _ in range(5 if scroll else 1):
            for row in nodes():
                if captions(row) == label:
                    click(bounds(row))
                    return
            if scroll:
                adb("shell", "input", "swipe", "510", "1780", "510", "1050", "300")
        raise AssertionError(f"Control unavailable: {label}")

    def open_game():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
        tap("Play Reaction Tap", scroll=True)

    open_game()
    if any(captions(node) == "Discard saved session" for node in nodes()):
        tap("Discard saved session")
        tap("Discard saved session")
    tap("Start session")
    target = None
    for index in range(8):
        tap("Begin trial")
        if index == 1:
            open_game()
            assert any("Your saved session has one recorded trial." in captions(row) for row in nodes())
            (evidence / "android-reaction-tap-recovery.png").write_bytes(adb("exec-out", "screencap", "-p"))
            tap("Resume")
            tap("Begin trial")
        if target is None:
            target = next(bounds(node) for node in nodes() if captions(node) in ("Wait for the signal", "Tap now"))
        x1, y1, x2, y2 = target
        sample = (x1 + (x2 - x1) // 5, y1 + (y2 - y1) // 4)
        end = time.monotonic() + 5.5
        while time.monotonic() < end:
            shot = adb("exec-out", "screencap", "-p")
            with Image.open(BytesIO(shot)) as bitmap:
                pixel = bitmap.getpixel(sample)[:3]
            if pixel in {(35, 88, 68), (169, 216, 197)}:
                if index == 0:
                    (evidence / "android-reaction-tap-go.png").write_bytes(shot)
                click(target)
                break
        else:
            raise AssertionError(f"Rendered Go cue not observed for round {index + 1}: {pixel}")
        tap("See results" if index == 7 else "Next round")
    result = list(map(captions, nodes()))
    assert any("100 / 100" in label for label in result)
    original_time = next(label for label in result if "Median response time" in label)
    (evidence / "android-reaction-tap-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    open_game()
    tap("View last result")
    persisted = list(map(captions, nodes()))
    assert any("100 / 100" in label for label in persisted)
    assert original_time in persisted
    print("Android emulator: re-armed the interrupted trial after force-stop. Persisted the rendered 100/100 result and exact median.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--emulator")
    parser.add_argument("--observe-active-time", action="store_true")
    parser.add_argument("--evidence", default="build/audit-evidence")
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, evidence)
    else:
        chrome(Path(args.build).resolve(), evidence, args.observe_active_time)


if __name__ == "__main__":
    main()

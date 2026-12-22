"""Solve Mental Rotation using only the rendered shape descriptions."""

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

from primary_navigation_smoke import tab
from settings_smoke import click
from training_setup_smoke import reveal, snapshot
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


REFERENCE = re.compile(r"^Reference shape\.")
OPTION = re.compile(r"^Option [A-D]\.")
ROWS = re.compile(r"Row (\d+) has tiles in columns ([\d, ]+)\.")


def shape(label):
    grid = [(int(x), int(y)) for y, columns in ROWS.findall(label) for x in columns.split(", ")]
    assert grid, label
    return grid


def normalize(grid):
    left = min(x for x, _ in grid)
    top = min(y for _, y in grid)
    return frozenset((x - left, y - top) for x, y in grid)


def rotations(grid):
    result = set()
    for _ in range(4):
        result.add(normalize(grid))
        grid = [(-y, x) for x, y in grid]
    return result


def solve(reference, options, *, mirror=False):
    cells = shape(reference)
    eligible = rotations([(-x, y) for x, y in cells] if mirror else cells)
    matches = [index for index, label in enumerate(options) if normalize(shape(label)) in eligible]
    assert len(matches) == 1, (reference, options, matches)
    return matches[0]


def observe_active_time(page, evidence, wall_ms):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    archive = json.loads(saved.value.path().read_bytes())
    payload = archive["payload"]
    assert archive["version"] in (12, 18)
    assert archive["sha256"] == hashlib.sha256(payload.encode()).hexdigest()
    row, = json.loads(payload)["sessions"]
    assert row["game"] == "SPA01" and len(row["selections"]) == 8
    active_ms = row["activeMs"]
    assert 700 <= active_ms <= wall_ms - 4000, (active_ms, wall_ms)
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
    snapshot(page, year, "web-mental-rotation-active-time-insights", evidence)
    print(f"Chrome: v12 saved {active_ms} ms across {wall_ms} ms wall time and matched offline Insights.")


def chrome(build, evidence, measure):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(browser, url, viewport={"width": 1260, "height": 850}, locale="en-US")
                press(page, "Play Mental Rotation")
                press(page, "Try a practice round")
                reference = page.get_by_role("heading", name=REFERENCE)
                options = page.get_by_role("button", name=OPTION)

                def choose(mirror=False):
                    expect(reference).to_be_visible()
                    expect(options).to_have_count(3)
                    index = solve(reference.aria_snapshot(), [item.aria_snapshot() for item in options.all()], mirror=mirror)
                    target = options.nth(index)
                    target.scroll_into_view_if_needed()
                    box = target.bounding_box()
                    assert box
                    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)

                choose(mirror=True)
                expect(page.locator("flt-semantics span").filter(has_text=re.compile(r"Option [A-D] matches the reference\."))).to_be_visible()
                # CanvasKit draws the feedback tween outside Playwright's CSS animation controls.
                page.wait_for_timeout(450)
                capture(page, button(page, "Done with practice"), "web-mental-rotation-reveal-en", evidence)
                press(page, "Done with practice")
                started = time.monotonic()
                press(page, "Start session")
                for index in range(8):
                    expect(page.get_by_text(f"Round {index + 1} of 8", exact=True)).to_be_visible()
                    if index == 0:
                        capture(page, reference, "web-mental-rotation-active-en", evidence)
                    if index == 1:
                        expect(reference).to_be_visible()
                        original = reference.aria_snapshot()
                        original_options = [item.aria_snapshot() for item in options.all()]
                        if measure:
                            page.wait_for_timeout(700)
                            press(page, "Back")
                            press(page, "Play Mental Rotation")
                            press(page, "Resume")
                            expect(reference).to_be_visible()
                            assert reference.aria_snapshot() == original
                            press(page, "Pause")
                            expect(button(page, "Resume")).to_be_enabled()
                            page.wait_for_timeout(2200)
                        page.reload(wait_until="domcontentloaded")
                        enable_semantics(page)
                        press(page, "Play Mental Rotation")
                        capture(page, button(page, "Resume"), "web-mental-rotation-recovery-en", evidence)
                        press(page, "Resume")
                        expect(reference).to_be_visible()
                        assert reference.aria_snapshot() == original
                        assert [item.aria_snapshot() for item in options.all()] == original_options
                    choose()
                    if measure and index == 0:
                        page.wait_for_timeout(2200)
                    press(page, "See results" if index == 7 else "Next round")
                expect(page.get_by_text("100 / 100", exact=True)).to_be_visible()
                wall_ms = round((time.monotonic() - started) * 1000)
                capture(page, button(page, "Play another session"), "web-mental-rotation-result-en", evidence)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Play Mental Rotation")
                press(page, "View last result")
                expect(page.get_by_text("100 / 100", exact=True)).to_be_visible()
                assert not external and not errors, (external, errors)
                print("Chrome EN: recovered the same reference and options after reload, solved the rendered rotations at 100/100 and reopened the persisted result.")
                if measure:
                    observe_active_time(page, evidence, wall_ms)

                narrow, external, errors = start_page(browser, url, viewport={"width": 393, "height": 824}, locale="vi-VN", color_scheme="dark")
                press(narrow, "Chơi Xoay hình")
                press(narrow, "Thử một lượt tập")
                capture(narrow, narrow.get_by_role("heading", name=re.compile(r"^Hình mẫu\. Hàng 1")), "web-mental-rotation-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print("Chrome narrow dark VI: rendered the reference and localized coordinate descriptions.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-rotation-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return list(ElementTree.fromstring(adb("shell", "cat", dump)).iter("node"))

    def caption(node):
        return node.get("content-desc") or node.get("text") or ""

    def click(node):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    def tap(label, scroll=False):
        for _ in range(5 if scroll else 1):
            for node in nodes():
                if caption(node) == label:
                    click(node)
                    return
            if scroll:
                adb("shell", "input", "swipe", "510", "1780", "510", "1050", "300")
        raise AssertionError(f"Control unavailable: {label}")

    def capture_android(name):
        (evidence / f"{name}.png").write_bytes(adb("exec-out", "screencap", "-p"))

    def open_game():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
        tap("Play Mental Rotation", scroll=True)

    open_game()
    if any(caption(node) == "Discard saved session" for node in nodes()):
        tap("Discard saved session")
        tap("Discard saved session")
    tap("Start session")
    for index in range(8):
        rendered = nodes()
        assert any(f"Round {index + 1} of 8" in caption(node) for node in rendered)
        reference = next(caption(node) for node in rendered if REFERENCE.match(caption(node)))
        options = [node for node in rendered if OPTION.match(caption(node))]
        assert len(options) == 3, [caption(node) for node in rendered]
        if index == 0:
            capture_android("android-mental-rotation-active")
        if index == 1:
            original_options = list(map(caption, options))
            open_game()
            assert any("Your saved session has one completed puzzle." in caption(node) for node in nodes())
            capture_android("android-mental-rotation-recovery")
            tap("Resume")
            rendered = nodes()
            assert any(caption(node) == reference for node in rendered)
            options = [node for node in rendered if OPTION.match(caption(node))]
            assert list(map(caption, options)) == original_options
        correct = solve(reference, list(map(caption, options)))
        click(options[correct])
        tap("See results" if index == 7 else "Next round", scroll=True)
    assert any("100 / 100" in caption(node) for node in nodes())
    capture_android("android-mental-rotation-result")
    open_game()
    tap("View last result")
    assert any("100 / 100" in caption(node) for node in nodes())
    print("Android emulator: recovered the exact next puzzle after a force-stop and reopened the persisted 100/100 result.")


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

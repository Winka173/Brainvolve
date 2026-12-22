"""Prove legal Hanoi play, exact undo recovery and efficiency on real app screens."""

import argparse
import functools
import hashlib
import json
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from sequence_recall_smoke import semantic_text
from training_setup_smoke import reveal
from web_smoke import QuietHandler, button, capture, enable_semantics, observe_errors, press, start_page


ROOT = Path(__file__).resolve().parents[2]
PEG = re.compile(r"^Peg ([1-3]), (empty|bottom to top (\d+(?:, \d+)*))(, goal)?$")


def plan(disks, source, goal):
    if disks == 1:
        return [(source, goal)]
    buffer = 6 - source - goal
    return [*plan(disks - 1, source, buffer), (source, goal), *plan(disks - 1, buffer, goal)]


def decode(labels):
    matches = [PEG.fullmatch(label) for label in labels]
    stacks = {
        int(match[1]): tuple(map(int, match[3].split(", "))) if match[3] else ()
        for match in matches if match
    }
    assert len(stacks) == 3, labels
    goal, = [int(match[1]) for match in matches if match and match[4]]
    return stacks, goal


def peg(number):
    return re.compile(rf"^Peg {number}, ")


def board(page):
    pegs = button(page, PEG)
    expect(pegs).to_have_count(3)
    labels = [control.get_attribute("aria-label") or control.inner_text().strip()
              for control in pegs.all()]
    return decode(labels)


def game(page, label="Play Tower of Hanoi"):
    reveal(page, button(page, label))
    press(page, label)


def transfer(page, browser, url, viewport):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    data = saved.value.path().read_bytes()
    archive = json.loads(data)
    payload = json.loads(archive["payload"])
    assert archive["version"] == 18 and "PRB01" in payload["games"]
    assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
    row, = payload["sessions"]
    assert row["game"] == "PRB01" and row["activeMs"] > 0 and row["completedMs"]
    assert row["actions"].count("u") == 1 and row["revision"] == 33

    restored, external, errors = start_page(browser, url, viewport=viewport, locale="en-US")
    reveal(restored, button(restored, "Progress backup"))
    press(restored, "Progress backup")
    with restored.expect_file_chooser() as opened:
        press(restored, "Open backup file")
    opened.value.set_files({
        "name": "brainvolve-progress.json", "mimeType": "application/json", "buffer": data,
    })
    press(restored, "Merge with local progress")
    expect(restored.get_by_text(re.compile(r"^Imported 1 .* Updated 0$")).last).to_be_visible()
    press(restored, "Back")
    game(restored)
    press(restored, "View last result")
    expect(semantic_text(restored, "In-app score: 94/100")).to_be_visible()
    assert not external and not errors, (external, errors)


def chrome(evidence):
    handler = functools.partial(QuietHandler, directory=str(ROOT / "build" / "web"))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                viewport = {"width": 1260, "height": 850}
                context = browser.new_context(viewport=viewport, locale="en-US")
                page = context.new_page()
                errors = []
                observe_errors(page, errors)
                page.goto(url, wait_until="domcontentloaded")
                enable_semantics(page)
                page.wait_for_function(
                    "navigator.serviceWorker.controller?.scriptURL.endsWith('/offline-worker.js')",
                    timeout=20000,
                )
                game(page)
                advanced = page.get_by_role("checkbox", name="Advanced", exact=True)
                expect(advanced).to_be_enabled()
                box = advanced.bounding_box()
                page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
                expect(advanced).to_be_checked()
                press(page, "Start session")
                initial, goal = board(page)
                source, = [number for number, disks in initial.items() if disks]
                assert initial[source] == (5, 4, 3, 2, 1)
                auxiliary = 6 - goal - source
                capture(page, button(page, peg(source)), "web-tower-hanoi-board-en", evidence)
                press(page, peg(source))
                press(page, peg(auxiliary))
                moved, _ = board(page)
                assert moved[auxiliary] == (1,) and len(moved[source]) == 4
                press(page, peg(source))
                press(page, peg(auxiliary))
                expect(semantic_text(page, "A larger disk cannot sit on a smaller one.")).to_be_visible()
                assert board(page)[0] == moved

                assert not errors, errors
                context.set_offline(True)
                response = page.reload(wait_until="domcontentloaded")
                assert response and response.from_service_worker
                enable_semantics(page)
                game(page)
                press(page, "Resume")
                assert board(page) == (moved, goal)
                page.wait_for_timeout(400)
                capture(page, button(page, peg(auxiliary)), "web-tower-hanoi-recovered-en", evidence)
                press(page, "Undo last move")
                assert board(page)[0] == initial
                expect(semantic_text(page, "2 moves · minimum 31 · 1 undone")).to_be_visible()
                for start, end in plan(5, source, goal):
                    press(page, peg(start))
                    press(page, peg(end))
                expect(semantic_text(page, "All disks reached the goal.")).to_be_visible()
                press(page, "See results")
                expect(semantic_text(page, "In-app score: 94/100")).to_be_visible()
                expect(semantic_text(page, "33 moves · minimum 31 · 1 undone")).to_be_visible()
                page.wait_for_timeout(350)
                capture(page, button(page, "Set up a new session"), "web-tower-hanoi-result-en", evidence)
                assert len(errors) <= 1 and all(
                    message == "An unknown error occurred when fetching the script."
                    for message in errors
                ), errors
                context.set_offline(False)
                transfer(page, browser, url, viewport)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                game(narrow, "Chơi Tháp Hà Nội")
                press(narrow, "Thử một lượt tập")
                for start, end in plan(2, 1, 3):
                    for number in (start, end):
                        press(narrow, re.compile(rf"^Cọc {number}, "))
                expect(semantic_text(narrow, "Tất cả đĩa đã đến cọc đích.")).to_be_visible()
                narrow.wait_for_timeout(250)
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "web-tower-hanoi-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: optimal 31-move solve plus an undo, 94/100, illegal move inert, exact offline stacks, v18 transfer and Vietnamese practice.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-hanoi-smoke.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        tree = ElementTree.fromstring(adb("shell", "cat", dump))
        return {
            label: node
            for node in tree.iter("node")
            if node.get("package") == package
            for label in (node.get("content-desc") or node.get("text") or "").splitlines()
        }

    def tap(label, screen=None):
        if screen is None:
            for _ in range(4):
                screen = nodes()
                if label in screen:
                    break
        assert label in screen, (label, list(screen))
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", screen[label].get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    def open_game():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
        width, height = map(int, re.findall(rb"(\d+)x(\d+)", adb("shell", "wm", "size"))[-1])
        x = str(width // 2)
        screen = nodes()
        for _ in range(3):
            if screen:
                break
            screen = nodes()
        assert screen, "Cognivia did not reach the foreground on the QA emulator."
        for _ in range(7):
            if "Play Tower of Hanoi" in screen:
                break
            adb("shell", "input", "swipe", x, str(height * 3 // 4), x, str(height * 2 // 5), "300")
            screen = nodes()
        tap("Play Tower of Hanoi", screen)

    def select(position):
        screen = nodes()
        title = next(name for name in screen if peg(position).match(name))
        tap(title, screen)

    open_game()
    tap("Start session")
    initial, goal = decode(nodes())
    source, = [number for number, disks in initial.items() if disks]
    for index, (start, end) in enumerate(plan(3, source, goal)):
        select(start)
        select(end)
        if index == 0:
            moved = decode(nodes())
            open_game()
            tap("Resume")
            assert decode(nodes()) == moved
            (evidence / "android-tower-hanoi-recovered.png").write_bytes(adb("exec-out", "screencap", "-p"))
    tap("See results")
    assert "In-app score: 100/100" in nodes()
    open_game()
    tap("View last result")
    assert "In-app score: 100/100" in nodes()
    (evidence / "android-tower-hanoi-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print("Android emulator: seven legal moves, exact first move after force-stop and reopened 100/100.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-tower-hanoi")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence)
    else:
        chrome(args.evidence)


if __name__ == "__main__":
    main()

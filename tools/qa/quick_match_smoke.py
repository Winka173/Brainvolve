"""Measure Quick Match accuracy independently from displayed response timing."""

import argparse
import functools
import hashlib
import json
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from statistics import median
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from sequence_recall_smoke import semantic_text
from training_setup_smoke import reveal
from web_smoke import QuietHandler, button, capture, enable_semantics, observe_errors, press, start_page


ROOT = Path(__file__).resolve().parents[2]
SAMPLE = re.compile(r"Sample ([a-z]+) and ([a-z]+)")
PAIR = re.compile(r"^Pair (\d+), ([a-z]+) and ([a-z]+)$")
TIMING = re.compile(r"Median correct response (\d+) ms · (\d+) measured")


def identify(labels, content, count):
    cue = SAMPLE.search(content)
    assert cue, content
    choices = [(label, set(match.groups()[1:])) for label in labels if (match := PAIR.fullmatch(label))]
    assert len(choices) == count
    match, = [label for label, symbols in choices if symbols == set(cue.groups())]
    return match, choices


def board(page, count):
    tiles = button(page, PAIR)
    expect(tiles).to_have_count(count)
    labels = [tile.get_attribute("aria-label") or tile.inner_text().strip() for tile in tiles.all()]
    return identify(labels, page.locator("body").aria_snapshot(), count)


def game(page, label="Play Quick Match"):
    reveal(page, button(page, label))
    press(page, label)


def transfer(page, browser, url, viewport, reported):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    data = saved.value.path().read_bytes()
    archive = json.loads(data)
    payload = json.loads(archive["payload"])
    assert archive["version"] == 18 and "SPD02" in payload["games"]
    assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
    row, = payload["sessions"]
    assert row["game"] == "SPD02" and row["activeMs"] > 0 and row["completedMs"]

    answers = row["actions"].strip("|").split("|")[::2]
    assert len(answers) == 8 and "@" in answers[0] and "@" not in answers[1]
    samples = [int(action.split("@")[1]) for index, action in enumerate(answers)
               if index not in (1, 2) and "@" in action]
    assert len(samples) == 6 and (int(median(samples)), len(samples)) == reported
    assert all(0 < duration <= row["activeMs"] for duration in samples)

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
    expect(semantic_text(restored, "In-app score: 88/100")).to_be_visible()
    assert tuple(map(int, TIMING.search(restored.locator("body").aria_snapshot()).groups())) == reported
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
                press(page, "Start session")
                for index in range(1, 9):
                    expect(semantic_text(page, f"Round {index} of 8")).to_be_visible()
                    answer, choices = board(page, 4)
                    number = PAIR.fullmatch(answer)[1]
                    if index == 1:
                        capture(page, button(page, answer), "web-quick-match-board-en", evidence)
                    if index == 2:
                        press(page, "Pause")
                        assert not errors, errors
                        context.set_offline(True)
                        response = page.reload(wait_until="domcontentloaded")
                        assert response and response.from_service_worker
                        enable_semantics(page)
                        game(page)
                        press(page, "Resume")
                        assert board(page, 4) == (answer, choices)
                        page.wait_for_timeout(400)
                        capture(page, button(page, answer), "web-quick-match-recovered-en", evidence)
                    selection = next(label for label, _ in choices if label != answer) if index == 3 else answer
                    page.wait_for_timeout(120)
                    press(page, selection)
                    picked = PAIR.fullmatch(selection)[1]
                    feedback = (f"Correct. Pair {number} has both symbols." if selection == answer
                                else f"You chose pair {picked}. Pair {number} has both symbols.")
                    expect(semantic_text(page, feedback)).to_be_visible()
                    press(page, "Next round" if index < 8 else "See results")
                expect(semantic_text(page, "In-app score: 88/100")).to_be_visible()
                timing = semantic_text(page, TIMING)
                expect(timing).to_be_visible()
                reported = tuple(map(int, TIMING.search(timing.inner_text()).groups()))
                page.wait_for_timeout(350)
                capture(page, button(page, "Set up a new session"), "web-quick-match-result-en", evidence)
                assert len(errors) <= 1 and all(
                    message == "An unknown error occurred when fetching the script."
                    for message in errors
                ), errors
                context.set_offline(False)
                transfer(page, browser, url, viewport, reported)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                game(narrow, "Chơi Ghép nhanh")
                press(narrow, "Thử một lượt tập")
                press(narrow, re.compile(r"^Cặp 2, "))
                expect(semantic_text(narrow, "Đúng. Cặp 2 có đủ hai biểu tượng.")).to_be_visible()
                narrow.wait_for_timeout(250)
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "web-quick-match-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 88/100, median {reported[0]} ms over {reported[1]} eligible matches, recovered cue excluded, v18 transfer, Vietnamese practice.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-quick-match-smoke.xml"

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
        if "Quick Match" in screen and "Back" in screen:
            tap("Back", screen)
            screen = nodes()
        for _ in range(4):
            if "Play Quick Match" in screen:
                break
            adb("shell", "input", "swipe", x, str(height * 3 // 4), x, str(height * 2 // 5), "300")
            screen = nodes()
        tap("Play Quick Match", screen)

    open_game()
    opened = nodes()
    tap("Resume" if "Resume" in opened else "Start session", opened)
    for index in range(1, 9):
        screen = nodes()
        for _ in range(3):
            if f"Round {index} of 8" in screen:
                break
            screen = nodes()
        assert f"Round {index} of 8" in screen, (index, list(screen))
        answer, choices = identify(screen, "\n".join(screen), 4)
        if index == 2:
            open_game()
            tap("Resume")
            screen = nodes()
            assert identify(screen, "\n".join(screen), 4) == (answer, choices)
            (evidence / "android-quick-match-recovered.png").write_bytes(adb("exec-out", "screencap", "-p"))
        tap(answer, screen)
        tap("Next round" if index < 8 else "See results")
    assert "In-app score: 100/100" in nodes()
    open_game()
    tap("View last result")
    screen = nodes()
    assert "In-app score: 100/100" in screen
    reported = next(TIMING.search(label) for label in screen if TIMING.search(label))
    assert int(reported[2]) == 7
    (evidence / "android-quick-match-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print("Android emulator: 100/100, zero changed cues, and seven timed samples after an interrupted round.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-quick-match")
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

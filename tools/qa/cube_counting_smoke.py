"""Count cubes from the interactive layers of the rendered structure."""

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
LAYER = re.compile(r"^Layer (\d+) occupied cells ")
CELL = re.compile(r"row (\d+) column (\d+)")


def click_choice(page, label):
    chip = page.get_by_role("checkbox", name=label, exact=True)
    expect(chip).to_be_enabled()
    box = chip.bounding_box()
    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
    expect(chip).to_be_checked()


def count_cubes(page, layers, check_rotation=False):
    total = 0
    for index in range(1, layers + 1):
        click_choice(page, f"Layer {index}")
        cue = semantic_text(page, re.compile(rf"^Layer {index} occupied cells "))
        expect(cue).to_be_visible()
        cells = set(CELL.findall(cue.inner_text().strip()))
        assert len(cells) > 0
        if check_rotation:
            press(page, "Rotate structure")
            rotated = set(CELL.findall(cue.inner_text().strip()))
            assert { (col, str(5 - int(row))) for row, col in cells } == rotated
        total += len(cells)
    return total


def transfer(page, browser, url, viewport, expected):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    data = saved.value.path().read_bytes()
    archive = json.loads(data)
    payload = json.loads(archive["payload"])
    assert archive["version"] == 18 and {"MEM02", "MEM03", "SPA02"}.issubset(payload["games"])
    assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
    row, = payload["sessions"]
    assert row["game"] == "SPA02" and row["completedMs"] and row["activeMs"] > 0

    fresh, external, errors = start_page(browser, url, viewport=viewport, locale="en-US")
    reveal(fresh, button(fresh, "Progress backup"))
    press(fresh, "Progress backup")
    with fresh.expect_file_chooser() as opened:
        press(fresh, "Open backup file")
    opened.value.set_files({
        "name": "brainvolve-progress.json", "mimeType": "application/json", "buffer": data,
    })
    press(fresh, "Merge with local progress")
    expect(fresh.get_by_text(re.compile(r"^Imported 1 .* Updated 0$")).last).to_be_visible()
    press(fresh, "Back")
    press(fresh, "Play Cube Counting")
    press(fresh, "View last result")
    expect(semantic_text(fresh, f"In-app score: {expected}/100")).to_be_visible()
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
                press(page, "Play Cube Counting")
                advanced = page.get_by_role("checkbox", name="Advanced", exact=True)
                expect(advanced).to_be_enabled()
                tile = advanced.bounding_box()
                page.mouse.click(tile["x"] + tile["width"] / 2, tile["y"] + tile["height"] / 2)
                expect(advanced).to_be_checked()
                press(page, "Start session")
                for round_index in range(1, 11):
                    expect(semantic_text(page, f"Round {round_index} of 10")).to_be_visible()
                    if round_index == 1:
                        press(page, "Rotate structure")
                        capture(page, button(page, "Rotate structure"), "web-cube-counting-isometric-en", evidence)
                    solution = count_cubes(page, 5, check_rotation=round_index == 1)
                    choice = solution
                    if round_index == 1:
                        capture(page, button(page, str(solution)), "web-cube-counting-layer-en", evidence)
                        options = button(page, re.compile(r"^\d+$")).all()
                        names = [item.get_attribute("aria-label") or item.inner_text().strip() for item in options]
                        choice = next(int(name) for name in names if int(name) != solution)
                    press(page, str(choice))
                    feedback = (f"Correct. The structure contains {solution} cubes." if choice == solution
                                else f"You chose {choice}. The structure contains {solution} cubes.")
                    expect(semantic_text(page, feedback)).to_be_visible()
                    if round_index == 1:
                        assert not errors, errors
                        context.set_offline(True)
                        response = page.reload(wait_until="domcontentloaded")
                        assert response and response.from_service_worker
                        enable_semantics(page)
                        press(page, "Play Cube Counting")
                        press(page, "Resume")
                        expect(semantic_text(page, feedback)).to_be_visible()
                        expect(button(page, str(solution))).to_be_disabled()
                        assert count_cubes(page, 5) == solution
                        click_choice(page, "Whole structure")
                        page.wait_for_timeout(400)
                        capture(page, button(page, "Next round"), "web-cube-counting-recovered-en", evidence)
                    press(page, "Next round" if round_index < 10 else "See results")
                expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
                page.wait_for_timeout(250)
                capture(page, button(page, "Set up a new session"), "web-cube-counting-result-en", evidence)
                assert len(errors) <= 1 and all(
                    message == "An unknown error occurred when fetching the script."
                    for message in errors
                ), errors
                context.set_offline(False)
                transfer(page, browser, url, viewport, 90)
                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                reveal(narrow, button(narrow, "Chơi Đếm khối lập phương"))
                press(narrow, "Chơi Đếm khối lập phương")
                press(narrow, "Thử một lượt tập")
                click_choice(narrow, "Tầng 1")
                press(narrow, "Xoay cấu trúc")
                press(narrow, "4")
                expect(semantic_text(narrow, "Đúng. Cấu trúc có 4 khối.")).to_be_visible()
                expect(semantic_text(narrow, "Số khối theo từng tầng 3 + 1 = 4")).to_be_visible()
                narrow.wait_for_timeout(250)
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "web-cube-counting-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: counted ten Advanced structures by layer, verified quarter-turn rotation, 90/100, offline review, v18 transfer and Vietnamese practice.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-cube-counting-smoke.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        tree = ElementTree.fromstring(adb("shell", "cat", dump))
        return {
            label: node
            for node in tree.iter("node")
            for label in (node.get("content-desc") or node.get("text") or "").splitlines()
        }

    def tap(label, screen=None):
        screen = nodes() if screen is None else screen
        assert label in screen, (label, list(screen))
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", screen[label].get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    def open_game():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
        width, height = map(int, re.findall(rb"(\d+)x(\d+)", adb("shell", "wm", "size"))[-1])
        x = str(width // 2)
        screen = nodes()
        if "Cube Counting" in screen and "Back" in screen:
            tap("Back", screen)
            screen = nodes()
        for _ in range(3):
            if "Play Cube Counting" in screen:
                break
            adb("shell", "input", "swipe", x, str(height * 3 // 4), x, str(height * 2 // 5), "300")
            screen = nodes()
        tap("Play Cube Counting", screen)

    open_game()
    tap("Start session")
    for round_index in range(1, 7):
        screen = nodes()
        assert f"Round {round_index} of 6" in screen, list(screen)
        correct = 0
        for layer in (1, 2):
            tap(f"Layer {layer}", screen)
            screen = nodes()
            label = next(label for label in screen if LAYER.match(label))
            correct += len(set(CELL.findall(label)))
        tap(str(correct), screen)
        feedback = f"Correct. The structure contains {correct} cubes."
        if round_index == 1:
            assert feedback in nodes()
            open_game()
            tap("Resume")
            assert feedback in nodes()
            (evidence / "android-cube-counting-recovered.png").write_bytes(adb("exec-out", "screencap", "-p"))
        tap("Next round" if round_index < 6 else "See results")
    assert "In-app score: 100/100" in nodes()
    open_game()
    tap("View last result")
    assert "In-app score: 100/100" in nodes()
    (evidence / "android-cube-counting-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print("Android emulator: solved six visible structures at 100/100 and recovered the exact graded round and result after force-stop.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-cube-counting")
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

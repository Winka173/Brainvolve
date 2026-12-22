"""Match original Visual Search glyphs from the rendered tile descriptions."""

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
CELLS = r"((?:\d+, )+\d+)"
SAMPLE = re.compile(r"Sample filled positions " + CELLS)
TILE = re.compile(r"^Tile (\d+), filled positions " + CELLS + "$")


def identify(labels, sample_text, expected):
    match = SAMPLE.search(sample_text)
    assert match, sample_text
    reference = match[1]
    values = [(label, capture[2]) for label in labels if (capture := TILE.fullmatch(label))]
    assert len(values) == expected and len({glyph for _, glyph in values}) == expected
    correct, = [label for label, glyph in values if glyph == reference]
    return correct, values


def game(page, label="Play Visual Search"):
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
    assert archive["version"] == 18 and "ATT03" in payload["games"]
    assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
    row, = payload["sessions"]
    assert row["game"] == "ATT03" and row["activeMs"] > 0 and row["completedMs"]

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
    expect(semantic_text(restored, "In-app score: 90/100")).to_be_visible()
    assert not external and not errors, (external, errors)


def read_board(page, count):
    tiles = button(page, TILE)
    expect(tiles).to_have_count(count)
    labels = [tile.get_attribute("aria-label") or tile.inner_text().strip() for tile in tiles.all()]
    return identify(labels, page.locator("body").aria_snapshot(), count)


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
                for index in range(1, 11):
                    expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
                    answer, tiles = read_board(page, 20)
                    correct = TILE.fullmatch(answer)[1]
                    selection = answer
                    if index == 1:
                        selection = next(label for label, _ in reversed(tiles) if label != answer)
                        capture(page, button(page, selection), "web-visual-search-board-en", evidence)
                    picked = TILE.fullmatch(selection)[1]
                    press(page, selection)
                    feedback = (f"Correct. Tile {correct} matches the sample." if selection == answer
                                else f"You chose tile {picked}. Tile {correct} matches the sample.")
                    expect(semantic_text(page, feedback)).to_be_visible()
                    if index == 1:
                        assert not errors, errors
                        context.set_offline(True)
                        response = page.reload(wait_until="domcontentloaded")
                        assert response and response.from_service_worker
                        enable_semantics(page)
                        game(page)
                        press(page, "Resume")
                        assert read_board(page, 20) == (answer, tiles)
                        expect(semantic_text(page, feedback)).to_be_visible()
                        page.wait_for_timeout(400)
                        capture(page, button(page, "Next round"), "web-visual-search-recovered-en", evidence)
                    press(page, "Next round" if index < 10 else "See results")
                expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
                page.wait_for_timeout(250)
                capture(page, button(page, "Set up a new session"), "web-visual-search-result-en", evidence)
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
                game(narrow, "Chơi Tìm hình trùng khớp")
                press(narrow, "Thử một lượt tập")
                press(narrow, re.compile(r"^Hình 2, "))
                expect(semantic_text(narrow, "Đúng. Hình 2 trùng với mẫu.")).to_be_visible()
                narrow.wait_for_timeout(250)
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "web-visual-search-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: ten unique Advanced targets, one high-index miss, 90/100, offline review, v18 transfer and Vietnamese practice.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-visual-search-smoke.xml"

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
        for _ in range(4):
            if "Play Visual Search" in screen:
                break
            adb("shell", "input", "swipe", x, str(height * 3 // 4), x, str(height * 2 // 5), "300")
            screen = nodes()
        tap("Play Visual Search", screen)

    open_game()
    tap("Start session")
    for index in range(1, 7):
        screen = nodes()
        assert f"Round {index} of 6" in screen
        correct, _ = identify(screen, "\n".join(screen), 9)
        tap(correct, screen)
        feedback = f"Correct. Tile {TILE.fullmatch(correct)[1]} matches the sample."
        if index == 1:
            assert feedback in nodes()
            open_game()
            tap("Resume")
            assert feedback in nodes()
            (evidence / "android-visual-search-recovered.png").write_bytes(adb("exec-out", "screencap", "-p"))
        tap("Next round" if index < 6 else "See results")
    assert "In-app score: 100/100" in nodes()
    open_game()
    tap("View last result")
    assert "In-app score: 100/100" in nodes()
    (evidence / "android-visual-search-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print("Android emulator: six independently matched glyphs, 100/100 and exact review after force-stop.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-visual-search")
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

"""Solve English Anagram trays from the lexicon and verify both Vietnamese answers."""

import argparse
import functools
import re
import subprocess
import threading
from collections import defaultdict
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from sequence_recall_smoke import semantic_text
from shape_sequence_smoke import ROOT, transfer
from training_setup_smoke import reveal
from web_smoke import QuietHandler, button, capture, enable_semantics, observe_errors, press, start_page


TILE = re.compile(r"^Select tile (\d+): (.+)$")
VI_TILE = re.compile(r"^Chọn ô (\d+): (.+)$")


def lexicon():
    content = ROOT / "lib" / "games" / "language" / "word_builder_content.dart"
    index = defaultdict(list)
    for word in content.read_text(encoding="utf-8").split("'''")[1].split():
        index["".join(sorted(word))].append(word)
    return index


def controls(page, pattern=TILE):
    elements = button(page, pattern)
    expect(elements.first).to_be_visible()
    labels = [node.get_attribute("aria-label") or node.inner_text().strip() for node in elements.all()]
    return indexed(labels, pattern)


def indexed(labels, pattern=TILE):
    tiles = [(int(match[1]), match[2], label)
             for label in labels if (match := pattern.fullmatch(label))]
    return sorted(tiles)


def choose_order(tiles, word):
    available = tiles.copy()
    order = []
    for letter in word:
        selected = next(tile for tile in available if tile[1] == letter)
        available.remove(selected)
        order.append(selected[2])
    assert not available
    return order


def chrome(build, evidence):
    dictionary = lexicon()
    handler = functools.partial(QuietHandler, directory=str(build))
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
                press(page, "Play Anagram")
                standard = page.get_by_role("checkbox", name="Standard", exact=True)
                expect(standard).to_be_enabled()
                tile = standard.bounding_box()
                page.mouse.click(tile["x"] + tile["width"] / 2, tile["y"] + tile["height"] / 2)
                expect(standard).to_be_checked()
                press(page, "Start session")
                unique_trays = set()
                found_multiple = False
                for index in range(1, 8):
                    expect(semantic_text(page, f"Round {index} of 7")).to_be_visible()
                    tiles = controls(page)
                    tray = "".join(tile[1] for tile in tiles)
                    signature = "".join(sorted(tray))
                    assert signature not in unique_trays and 4 <= len(tray) <= 5
                    unique_trays.add(signature)
                    answers = sorted(set(dictionary[signature]))
                    assert answers and tray not in answers
                    found_multiple |= len(answers) > 1
                    attempt = tray if index == 1 else answers[-1]
                    order = choose_order(tiles, attempt)
                    expect(button(page, "Check word")).to_be_disabled()
                    if index == 1:
                        capture(page, button(page, order[0]), "web-anagram-tray-en", evidence)
                        press(page, order[0])
                        press(page, order[1])
                        press(page, f"Remove letter 2: {tray[1]}")
                        expect(semantic_text(page, f"Selected word: {tray[0]}")).to_be_visible()
                        press(page, order[1])
                        expect(semantic_text(page, f"Selected word: {tray[:2]}")).to_be_visible()
                        assert not errors, errors
                        context.set_offline(True)
                        response = page.reload(wait_until="domcontentloaded")
                        assert response and response.from_service_worker
                        enable_semantics(page)
                        press(page, "Play Anagram")
                        press(page, "Resume")
                        expect(semantic_text(page, f"Selected word: {tray[:2]}")).to_be_visible()
                        assert controls(page) == tiles[2:]
                        capture(page, button(page, order[2]), "web-anagram-recovered-en", evidence)
                        order = order[2:]
                    for tile in order:
                        press(page, tile)
                    expect(semantic_text(page, f"Selected word: {attempt}")).to_be_visible()
                    press(page, "Check word")
                    feedback = "No match for that word." if index == 1 else "That word fits."
                    expect(semantic_text(page, feedback)).to_be_visible()
                    expect(semantic_text(page, "Answers: " + " · ".join(answers))).to_be_visible()
                    press(page, "Next round" if index < 7 else "See results")
                assert found_multiple
                expect(semantic_text(page, "In-app score: 86/100")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "web-anagram-result-en", evidence)
                assert len(errors) <= 1 and all(
                    message == "An unknown error occurred when fetching the script."
                    for message in errors
                ), errors
                context.set_offline(False)
                _, restored = transfer(page, browser, url, viewport, game_id="LAN02", title="Anagram", score=86)
                assert restored["language"] == "english"

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                reveal(narrow, button(narrow, "Chơi Xếp chữ"))
                press(narrow, "Chơi Xếp chữ")
                for word in ("hàn", "nhà"):
                    press(narrow, "Thử một lượt tập")
                    for tile in choose_order(controls(narrow, VI_TILE), word):
                        press(narrow, tile)
                    press(narrow, "Kiểm tra từ")
                    expect(semantic_text(narrow, "Từ này hợp lệ.")).to_be_visible()
                    expect(semantic_text(narrow, "Đáp án: hàn · nhà")).to_be_visible()
                    if word == "nhà":
                        capture(narrow, button(narrow, "Kết thúc luyện tập"), "web-anagram-practice-vi-dark", evidence)
                    press(narrow, "Kết thúc luyện tập")
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: solved seven Standard trays, exact partial recovery offline, 86/100 after v18 transfer and two accepted Vietnamese answers.")
        finally:
            server.shutdown()


def android(serial, evidence):
    dictionary = lexicon()
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-anagram-smoke.xml"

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
        for _ in range(8):
            if "Play Anagram" in screen:
                break
            adb("shell", "input", "swipe", x, str(height * 3 // 4), x, str(height * 2 // 5), "300")
            screen = nodes()
        tap("Play Anagram", screen)

    open_game()
    tap("Start session")
    for index in range(1, 6):
        screen = nodes()
        assert f"Round {index} of 5" in screen, list(screen)
        tiles = indexed(screen)
        assert len(tiles) == 3
        tray = "".join(tile[1] for tile in tiles)
        answers = sorted(dictionary["".join(sorted(tray))])
        word = answers[-1]
        order = choose_order(tiles, word)
        tap(order[0], screen)
        if index == 1:
            assert f"Selected word: {word[0]}" in nodes()
            open_game()
            tap("Resume")
            assert f"Selected word: {word[0]}" in nodes()
            (evidence / "android-anagram-recovered.png").write_bytes(adb("exec-out", "screencap", "-p"))
        for label in order[1:]:
            tap(label)
        tap("Check word")
        review = nodes()
        assert "That word fits." in review and "Answers: " + " · ".join(answers) in review
        tap("Next round" if index < 5 else "See results", review)
    open_game()
    tap("View last result")
    assert "In-app score: 100/100" in nodes()
    (evidence / "android-anagram-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print("Android emulator: solved all five Starter words and reopened the partial word and 100/100 result after force-stop.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-anagram")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence)
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

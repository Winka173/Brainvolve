"""Solve Odd One Out by comparing the traits exposed on rendered tiles."""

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

from playwright.sync_api import TimeoutError, expect, sync_playwright

from sequence_recall_smoke import semantic_text
from training_setup_smoke import reveal
from web_smoke import QuietHandler, button, capture, enable_semantics, observe_errors, press, start_page


ROOT = Path(__file__).resolve().parents[2]
TILE = re.compile(r"^Tile (\d+), (\d+) × (circle|triangle|square)(?:, (outline|solid|dotted))?$")

expect.set_options(timeout=20_000)
# The web build asks for more files at once than the default queue of five.
ThreadingHTTPServer.request_queue_size = 128


def open_game_page(page, label):
    """Scroll the lazily built list of games on Home to one of them and open it."""
    size = page.viewport_size
    page.mouse.move(size["width"] / 2, size["height"] / 2)
    for _ in range(80):
        if button(page, label).count():
            break
        page.mouse.wheel(0, size["height"] * 0.6)
        page.wait_for_timeout(120)
    press(page, label)


def tile_labels(page):
    """Tiles are buttons while they can be chosen and plain labels afterwards."""
    return page.evaluate(
        """() => [...document.querySelectorAll('flt-semantics')]
            .map((node) => (node.getAttribute('aria-label') ||
                (node.querySelector('flt-semantics') ? '' : node.innerText) || '').trim())"""
    )


def read_board(page, count):
    labels = []
    for _ in range(50):
        labels = list(dict.fromkeys(filter(TILE.fullmatch, tile_labels(page))))
        if len(labels) == count:
            break
        page.wait_for_timeout(100)
    assert len(labels) == count, (count, labels)
    traits = [TILE.fullmatch(label).groups()[1:] for label in labels]
    return labels, traits


def oracle(traits):
    candidates = []
    for attribute in range(3):
        for index, tile in enumerate(traits):
            others = {other[attribute] for slot, other in enumerate(traits) if slot != index}
            if len(others) == 1 and tile[attribute] not in others:
                candidates.append((index, attribute))
    assert len(candidates) == 1, (candidates, traits)
    return candidates[0]


def go_on(page, label):
    """A right answer moves on by itself; with a screen reader, which is what
    the semantics tree looks like to the app, or after a miss a button waits."""
    control = button(page, label)
    try:
        control.first.wait_for(state="visible", timeout=2500)
    except TimeoutError:
        return
    press(page, label)


def explanation(attribute):
    return (
        "All the other tiles contain the same number of symbols.",
        "All the other tiles use the same shape.",
        "All the other tiles use the same fill.",
    )[attribute]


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
    assert archive["version"] >= 18 and "LOG04" in payload["games"]
    assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
    row, = payload["sessions"]
    assert row["game"] == "LOG04" and row["completedMs"] and row["activeMs"] > 0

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
    open_game_page(restored, "Play Odd One Out")
    press(restored, "View last result")
    expect(semantic_text(restored, "In-app score: 90/100")).to_be_visible()
    assert not external and not errors, (external, errors)


def go(build, evidence):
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
                open_game_page(page, "Play Odd One Out")
                advanced = page.get_by_role("checkbox", name="Advanced", exact=True)
                expect(advanced).to_be_enabled()
                tile = advanced.bounding_box()
                page.mouse.click(tile["x"] + tile["width"] / 2, tile["y"] + tile["height"] / 2)
                expect(advanced).to_be_checked()
                press(page, "Start session")
                for index in range(1, 11):
                    expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
                    labels, traits = read_board(page, 7)
                    winning_slot, attribute = oracle(traits)
                    choice = winning_slot if index > 1 else (winning_slot + 1) % len(labels)
                    if index == 1:
                        capture(page, button(page, labels[choice]), "web-odd-one-out-board-en", evidence)
                    press(page, labels[choice])
                    feedback = (f"Correct. Tile {winning_slot + 1} is the outlier." if choice == winning_slot
                                else f"You chose tile {choice + 1}. Tile {winning_slot + 1} is the outlier.")
                    expect(semantic_text(page, feedback)).to_be_visible()
                    if choice != winning_slot:
                        # The reason is only given after a miss.
                        expect(page.get_by_role("heading", name=explanation(attribute), exact=True)).to_be_visible()
                    if index == 1:
                        assert not errors, errors
                        context.set_offline(True)
                        response = page.reload(wait_until="domcontentloaded")
                        assert response and response.from_service_worker
                        enable_semantics(page)
                        open_game_page(page, "Play Odd One Out")
                        press(page, "Resume")
                        assert read_board(page, 7) == (labels, traits)
                        expect(semantic_text(page, feedback)).to_be_visible()
                        page.wait_for_timeout(400)
                        capture(page, button(page, "Next round"), "web-odd-one-out-recovered-en", evidence)
                    go_on(page, "Next round" if index < 10 else "See results")
                expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
                page.wait_for_timeout(350)
                capture(page, button(page, "Set up a new session"), "web-odd-one-out-result-en", evidence)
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
                reveal(narrow, button(narrow, "Chơi Tìm ô khác biệt"))
                press(narrow, "Chơi Tìm ô khác biệt")
                press(narrow, "Thử một lượt tập")
                press(narrow, re.compile(r"^Ô 3, "))
                expect(semantic_text(narrow, "Đúng. Ô 3 là ô khác biệt.")).to_be_visible()
                narrow.wait_for_timeout(250)
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "web-odd-one-out-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: checked ten unique Advanced outliers, 90/100 with one miss, exact offline review, backup transfer and Vietnamese practice.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-odd-one-out-smoke.xml"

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
        for _ in range(3):
            if "Play Odd One Out" in screen:
                break
            adb("shell", "input", "swipe", x, str(height * 3 // 4), x, str(height * 2 // 5), "300")
            screen = nodes()
        tap("Play Odd One Out", screen)

    open_game()
    tap("Start session")
    for round_index in range(1, 7):
        screen = nodes()
        assert f"Round {round_index} of 6" in screen, list(screen)
        cards = [(int(match[1]), label, match.groups()[1:])
                 for label in screen if (match := TILE.fullmatch(label))]
        cards.sort()
        assert len(cards) == 4
        position, _ = oracle([traits for _, _, traits in cards])
        _, label, _ = cards[position]
        tap(label, screen)
        # Without a screen reader a right answer moves on by itself, sooner than
        # the tree can be read, so only what follows is checked.
        following = f"Round {round_index + 1} of 6" if round_index < 6 else "In-app score: 100/100"
        for _ in range(8):
            if following in nodes():
                break
        else:
            raise AssertionError(f"Not reached: {following}")
        if round_index == 1:
            open_game()
            tap("Resume")
            assert following in nodes()
            (evidence / "android-odd-one-out-recovered.png").write_bytes(adb("exec-out", "screencap", "-p"))
    assert "In-app score: 100/100" in nodes()
    open_game()
    tap("View last result")
    assert "In-app score: 100/100" in nodes()
    (evidence / "android-odd-one-out-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print("Android emulator: independently solved six outliers at 100/100 and recovered the next round and the result after force-stop.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-odd-one-out")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence)
    else:
        go(args.build, args.evidence)


if __name__ == "__main__":
    main()

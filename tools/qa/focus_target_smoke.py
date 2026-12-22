"""Check a real Focus Target session against the visible reference and tile traits."""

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
TRAITS = r"([1-3]) × (circle|triangle|square), (outline|solid|dotted)"
REFERENCE = re.compile(r"Sample " + TRAITS)
TILE = re.compile(r"^Tile (\d+), " + TRAITS + r"(, selected)?$")
SELECTED = re.compile(r"^(\d+) of (\d+) tiles selected$")


def game(page, label="Play Focus Target"):
    reveal(page, button(page, label))
    press(page, label)


def board(page):
    tile = button(page, TILE)
    expect(tile).to_have_count(20)
    value = REFERENCE.search(page.locator("body").aria_snapshot())
    assert value, page.locator("body").aria_snapshot()
    tiles = []
    for control in tile.all():
        label = control.get_attribute("aria-label") or control.inner_text().strip()
        assert (match := TILE.fullmatch(label)), label
        tiles.append((int(match[1]), match.groups()[1:4]))
    positions = [position for position, traits in tiles if traits == value.groups()]
    return positions, value.groups()


def transfer(page, browser, url, viewport, score):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    data = saved.value.path().read_bytes()
    archive = json.loads(data)
    payload = json.loads(archive["payload"])
    assert archive["version"] == 18 and "ATT01" in payload["games"]
    assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
    row, = payload["sessions"]
    assert row["game"] == "ATT01" and row["activeMs"] > 0 and row["completedMs"]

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
    expect(semantic_text(restored, f"In-app score: {score}/100")).to_be_visible()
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
                rect = advanced.bounding_box()
                page.mouse.click(rect["x"] + rect["width"] / 2, rect["y"] + rect["height"] / 2)
                expect(advanced).to_be_checked()
                press(page, "Start session")
                total = 0
                for index in range(1, 8):
                    expect(semantic_text(page, f"Round {index} of 7")).to_be_visible()
                    exact, reference = board(page)
                    budget = semantic_text(page, SELECTED)
                    expect(budget).to_be_visible()
                    target_count = int(SELECTED.fullmatch(budget.inner_text().strip())[2])
                    assert len(exact) == target_count
                    total += target_count
                    picks = exact.copy()
                    expect(button(page, "Check answer")).to_be_disabled()
                    if index == 1:
                        capture(page, button(page, re.compile(rf"^Tile {picks[0]}, ")), "web-focus-target-board-en", evidence)
                        picks[-1] = next(position for position in range(1, 21) if position not in exact)
                    for pick_index, position in enumerate(picks, start=1):
                        press(page, re.compile(rf"^Tile {position}, "))
                        expect(semantic_text(page, f"{pick_index} of {target_count} tiles selected")).to_be_visible()
                        if index == pick_index == 1:
                            assert not errors, errors
                            context.set_offline(True)
                            response = page.reload(wait_until="domcontentloaded")
                            assert response and response.from_service_worker
                            enable_semantics(page)
                            game(page)
                            press(page, "Resume")
                            assert board(page) == (exact, reference)
                            expect(button(page, re.compile(rf"^Tile {position}, .+, selected$"))).to_be_enabled()
                            page.wait_for_timeout(400)
                            capture(page, button(page, re.compile(rf"^Tile {position}, .+, selected$")), "web-focus-target-recovered-en", evidence)
                    press(page, "Check answer")
                    hits = target_count - (index == 1)
                    expect(semantic_text(page, f"{hits} of {target_count} targets found")).to_be_visible()
                    press(page, "Next round" if index < 7 else "See results")

                score = (200 * (total - 1) + total) // (2 * total)
                expect(semantic_text(page, f"In-app score: {score}/100")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "web-focus-target-result-en", evidence)
                assert len(errors) <= 1 and all(
                    message == "An unknown error occurred when fetching the script."
                    for message in errors
                ), errors
                context.set_offline(False)
                transfer(page, browser, url, viewport, score)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                game(narrow, "Chơi Chọn ô theo mẫu")
                press(narrow, "Thử một lượt tập")
                press(narrow, re.compile(r"^Ô 1, "))
                press(narrow, re.compile(r"^Ô 5, "))
                press(narrow, "Kiểm tra đáp án")
                expect(semantic_text(narrow, "Tìm đúng 2/2 ô mục tiêu")).to_be_visible()
                narrow.wait_for_timeout(250)
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "web-focus-target-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: seven independently matched boards, one false positive, {score}/100, exact offline selection recovery and v18 transfer.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-focus-target-smoke.xml"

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
            if "Play Focus Target" in screen:
                break
            adb("shell", "input", "swipe", x, str(height * 3 // 4), x, str(height * 2 // 5), "300")
            screen = nodes()
        tap("Play Focus Target", screen)

    open_game()
    tap("Start session")
    for round_index in range(1, 6):
        screen = nodes()
        assert f"Round {round_index} of 5" in screen, list(screen)
        sample = next((match for label in screen if (match := REFERENCE.search(label))), None)
        assert sample, list(screen)
        selected = next(match for label in screen if (match := SELECTED.fullmatch(label)))
        expected = int(selected[2])
        actual = [label for label in screen if (match := TILE.fullmatch(label))
                  and match.groups()[1:3] == sample.groups()[:2]]
        assert len(actual) == expected
        for index, label in enumerate(actual):
            tap(label, screen if index == 0 else None)
            if round_index == 1 and index == 0:
                open_game()
                tap("Resume")
                assert f"{label}, selected" in nodes()
                (evidence / "android-focus-target-recovered.png").write_bytes(adb("exec-out", "screencap", "-p"))
        tap("Check answer")
        tap("Next round" if round_index < 5 else "See results")
    assert "In-app score: 100/100" in nodes()
    open_game()
    tap("View last result")
    assert "In-app score: 100/100" in nodes()
    (evidence / "android-focus-target-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print("Android emulator: solved all five rendered boards at 100/100 and recovered the selected tile and result after force-stop.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-focus-target")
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

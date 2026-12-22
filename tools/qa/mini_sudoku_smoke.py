"""Solve the rendered Mini Sudoku, including offline recovery of pencil marks."""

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
CELL = re.compile(r"^Row ([1-4]), column ([1-4]), (fixed ([1-4])|empty)$")


def solve(board):
    if 0 not in board:
        return True
    index = board.index(0)
    row, col = divmod(index, 4)
    peers = [board[other] for other in range(16)
             if other // 4 == row or other % 4 == col
             or (other // 8 == row // 2 and (other % 4) // 2 == col // 2)]
    for value in range(1, 5):
        if value not in peers:
            board[index] = value
            if solve(board):
                return True
    board[index] = 0
    return False


def game(page, label="Play Mini Sudoku"):
    reveal(page, button(page, label))
    press(page, label)


def click(page, target):
    expect(target).to_be_enabled()
    rect = target.bounding_box()
    page.mouse.click(rect["x"] + rect["width"] / 2, rect["y"] + rect["height"] / 2)


def transfer(page, browser, url):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    data = saved.value.path().read_bytes()
    archive = json.loads(data)
    payload = json.loads(archive["payload"])
    assert archive["version"] == 18 and "LOG06" in payload["games"]
    assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
    row, = payload["sessions"]
    assert row["game"] == "LOG06" and row["activeMs"] > 0 and row["completedMs"]

    restored, external, errors = start_page(
        browser, url, viewport={"width": 1260, "height": 850}, locale="en-US",
    )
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
    expect(semantic_text(restored, "In-app score: 92/100")).to_be_visible()
    assert not external and not errors, (external, errors)


def chrome(evidence):
    handler = functools.partial(QuietHandler, directory=str(ROOT / "build" / "web"))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                context = browser.new_context(viewport={"width": 1260, "height": 850}, locale="en-US")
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
                expect(button(page, CELL)).to_have_count(16)
                blanks = {}
                values = [0] * 16
                for tile in button(page, CELL).all():
                    label = tile.get_attribute("aria-label") or tile.inner_text().strip()
                    row, col, _, given = CELL.fullmatch(label).groups()
                    index = (int(row) - 1) * 4 + int(col) - 1
                    if given:
                        values[index] = int(given)
                        expect(tile).to_be_disabled()
                    else:
                        blanks[index] = label
                assert solve(values)
                index, label = next(iter(blanks.items()))
                row, col = divmod(index, 4)
                digit = str(values[index])
                press(page, label)
                click(page, page.get_by_role("checkbox", name="Pencil marks", exact=True))
                page.keyboard.press(digit)
                note = f"Row {row + 1}, column {col + 1}, pencil marks {digit}"
                expect(button(page, note)).to_be_enabled()
                capture(page, button(page, note), "web-mini-sudoku-note-en", evidence)
                assert not errors, errors
                context.set_offline(True)
                response = page.reload(wait_until="domcontentloaded")
                assert response and response.from_service_worker
                enable_semantics(page)
                game(page)
                press(page, "Resume")
                press(page, note)
                press(page, "Fill selected cell")
                expect(button(page, f"Row {row + 1}, column {col + 1}, entered {digit}")).to_be_visible()
                for position, name in blanks.items():
                    if position == index:
                        continue
                    press(page, name)
                    press(page, str(values[position]))
                expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
                response = page.reload(wait_until="domcontentloaded")
                assert response and response.from_service_worker
                enable_semantics(page)
                game(page)
                press(page, "View last result")
                expect(semantic_text(page, "In-app score: 92/100")).to_be_visible()
                page.wait_for_timeout(400)
                capture(page, button(page, "Set up a new session"), "web-mini-sudoku-result-en", evidence)
                assert len(errors) <= 2 and all(
                    message == "An unknown error occurred when fetching the script."
                    for message in errors
                ), errors
                context.set_offline(False)
                transfer(page, browser, url)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                game(narrow, "Chơi Sudoku mini")
                press(narrow, "Thử một lượt tập")
                press(narrow, "3")
                press(narrow, "Hàng 2, cột 2, ô trống")
                press(narrow, "4")
                expect(narrow.get_by_role("heading", name="Đã giải xong bàn luyện tập", exact=True)).to_be_visible()
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "web-mini-sudoku-practice-vi-dark", evidence)
                press(narrow, "Kết thúc luyện tập")
                chip = narrow.get_by_role("checkbox", name="9 × 9", exact=True)
                click(narrow, chip)
                press(narrow, "Bắt đầu")
                expect(narrow.get_by_role("group", name="Cuộn ngang để xem toàn bộ lưới.", exact=True)).to_be_visible()
                board_cell = button(narrow, re.compile(r"^Hàng 1, cột 1, "))
                capture(narrow, board_cell, "web-mini-sudoku-nine-vi-dark", evidence)
                last = button(narrow, re.compile(r"^Hàng 1, cột 9, "))
                before = last.bounding_box()["x"]
                narrow.mouse.move(180, 345)
                narrow.mouse.wheel(100, 0)
                narrow.wait_for_function(
                    "([tile, previous]) => tile.getBoundingClientRect().x < previous - 25",
                    arg=[last.element_handle(), before],
                )
                capture(narrow, last, "web-mini-sudoku-nine-scrolled-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: independent 4×4 solution, offline note recovery, 92/100 after a hint, v18 transfer, and narrow dark Vietnamese 9×9.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-sudoku-smoke.xml"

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
            if "Play Mini Sudoku" in screen:
                break
            adb("shell", "input", "swipe", x, str(height * 3 // 4), x, str(height * 2 // 5), "300")
            screen = nodes()
        tap("Play Mini Sudoku", screen)

    open_game()
    tap("Start session")
    screen = nodes()
    blanks = {}
    values = [0] * 16
    for label in screen:
        if match := CELL.fullmatch(label):
            row, col, _, given = match.groups()
            position = (int(row) - 1) * 4 + int(col) - 1
            if given:
                values[position] = int(given)
            else:
                blanks[position] = label
    assert sum(bool(value) for value in values) + len(blanks) == 16, list(screen)
    assert solve(values)
    position, label = next(iter(blanks.items()))
    row, col = divmod(position, 4)
    tap(label, screen)
    tap("Pencil marks")
    tap(str(values[position]))
    open_game()
    tap("Resume")
    note = f"Row {row + 1}, column {col + 1}, pencil marks {values[position]}"
    tap(note)
    (evidence / "android-mini-sudoku-note.png").write_bytes(adb("exec-out", "screencap", "-p"))
    tap("Fill selected cell")
    for index, label in blanks.items():
        if index != position:
            tap(label)
            tap(str(values[index]))
    assert "In-app score: 92/100" in nodes()
    open_game()
    tap("View last result")
    assert "In-app score: 92/100" in nodes()
    (evidence / "android-mini-sudoku-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print("Android emulator: solved the rendered 4-by-4, recovered a pencil mark after force-stop, and reopened the 92/100 result.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-mini-sudoku")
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

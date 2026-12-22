"""Verify the game library routes, capability filters and Vietnamese search."""

import argparse
import functools
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from web_smoke import QuietHandler, button, capture, press, reveal, start_page


GAME_TITLES = (
    "Memory Grid", "Logic Grid", "Color Conflict", "Quick Addition",
    "Mental Rotation", "Reaction Tap", "Word Builder", "Water Sort",
    "Pattern Matrix", "Dual Task", "Sequence Recall", "Card Match", "Number Sequence",
    "Odd One Out", "Mini Sudoku", "Focus Target", "Visual Search", "Quick Subtraction",
    "Multiplication Rush", "Cube Counting", "Quick Match", "Tower of Hanoi",
    "Shape Sequence", "Task Switching", "Anagram",
)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US"
                )
                press(page, "Games")

                def game(screen, title):
                    return screen.get_by_role("button", name=re.compile(rf"^{re.escape(title)}(?:\s|$)"))

                for title in GAME_TITLES:
                    item = game(page, title)
                    reveal(page, item)
                    expect(item).to_have_count(1)
                page.mouse.wheel(0, -2 * page.viewport_size["height"])
                expect(page.get_by_role("textbox")).to_be_visible()
                capture(page, game(page, "Word Builder"), "web-game-library-en", evidence)
                search = page.get_by_role("textbox")
                search.focus()
                page.keyboard.insert_text("MEM04")
                expect(page.get_by_text("No games match these filters.", exact=True)).to_be_visible()
                expect(game(page, "Object Recall")).to_have_count(0)
                press(page, "Clear search")
                untimed = page.get_by_role("checkbox", name="Untimed scoring")
                expect(untimed).to_be_enabled()
                box = untimed.bounding_box()
                page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
                expect(untimed).to_be_checked()
                expect(game(page, "Reaction Tap")).to_have_count(0)
                expect(game(page, "Dual Task")).to_have_count(1)
                assert not external and not errors, (external, errors)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                press(narrow, "Trò chơi")
                search = narrow.get_by_role("textbox")
                expect(search).to_be_visible()
                search.focus()
                narrow.keyboard.insert_text("ma tran")
                match = game(narrow, "Ma trận quy luật")
                expect(match).to_have_count(1)
                expect(game(narrow, "Nhiệm vụ kép")).to_have_count(0)
                capture(narrow, match, "web-game-library-search-vi-dark", evidence)
                box = match.bounding_box()
                narrow.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
                expect(button(narrow, "Bắt đầu giải ma trận")).to_be_visible()
                assert not external and not errors, (external, errors)
                print(f"Chrome: confirmed {len(GAME_TITLES)} unique titles, the untimed filter and accent-insensitive Vietnamese search into Pattern Matrix.")
        finally:
            server.shutdown()


def android(serial, evidence):
    dump = "/data/local/tmp/cognivia-game-library.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return {node.get("content-desc") or node.get("text"): node
                for node in ElementTree.fromstring(adb("shell", "cat", dump)).iter("node")
                if node.get("content-desc") or node.get("text")}

    def tap(node):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    adb("shell", "am", "force-stop", "com.apps.winka.brainvolve")
    adb("shell", "am", "start", "-W", "-n", "com.apps.winka.brainvolve/.MainActivity")
    tap(nodes()["Games"])
    (evidence / "android-game-library.png").write_bytes(adb("exec-out", "screencap", "-p"))
    seen = set()
    for _ in range(6):
        current = nodes()
        for title in GAME_TITLES:
            if any(text.startswith(title) for text in current):
                seen.add(title)
        if seen == set(GAME_TITLES):
            candidate = next(row for label, row in current.items() if label.startswith("Dual Task"))
            tap(candidate)
            assert "Start dual task" in nodes()
            print("Android emulator: all ten games appear in the scrolling library and Dual Task opens from its tile.")
            return
        adb("shell", "input", "swipe", "510", "1790", "510", "1080", "370")
    raise AssertionError(f"Missing native game tiles: {set(GAME_TITLES) - seen}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", default="build/audit-evidence")
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, evidence)
    else:
        chrome(Path(args.build).resolve(), evidence)


if __name__ == "__main__":
    main()

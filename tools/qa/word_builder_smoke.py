"""Build accepted words from rendered trays using an independent letter counter."""

import argparse
import functools
import hashlib
import json
import re
import subprocess
import threading
import time
from collections import Counter
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from primary_navigation_smoke import tab
from settings_smoke import click
from training_setup_smoke import reveal, snapshot
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


ROOT = Path(__file__).resolve().parents[2]
TILE = re.compile(r"Tile (\d+) ([A-Z])")
VI_TILE = re.compile(r"Ô chữ (\d+) ([A-ZÀ-Ỹ])")

expect.set_options(timeout=20_000)
# The web build asks for more files at once than the default queue of five.
ThreadingHTTPServer.request_queue_size = 128


def beyond_fonts(requests):
    """Requests other than the fallback faces Flutter fetches for the names of the word languages."""
    fonts = [url for url in requests if url.startswith("https://fonts.gstatic.com/")]
    if fonts:
        print(f"Note: {len(fonts)} fallback font requests (blocked here) for scripts the build has no face for.")
    return [url for url in requests if url not in fonts]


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


def words(language):
    source = (ROOT / "lib/games/language/word_builder_content.dart").read_text(encoding="utf-8")
    return set(re.search(rf"const {language}Words = '''(.*?)'''", source, re.S)[1].split())


def solution(labels, pattern, language, minimum):
    tiles = {int(index): letter.casefold() for label in labels for index, letter in [pattern.search(label).groups()]}
    available = Counter(tiles.values())
    eligible = sorted((word for word in words(language) if len(word) >= minimum and not (Counter(word) - available)), key=lambda word: (len(word), word))
    assert eligible, (tiles, language)

    def path(word):
        unused = dict(tiles)
        result = []
        for letter in word:
            index = next(index for index, value in unused.items() if value == letter)
            result.append(index)
            del unused[index]
        return result

    return [(word, path(word)) for word in eligible]


def observe_active_time(page, evidence, wall_ms):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    archive = json.loads(saved.value.path().read_bytes())
    payload = archive["payload"]
    assert archive["version"] >= 14
    assert archive["sha256"] == hashlib.sha256(payload.encode()).hexdigest()
    row, = json.loads(payload)["sessions"]
    assert row["game"] == "LAN01" and row["language"] == "english"
    assert [len(tray) for tray in row["rounds"]] == [3, 3, 3, 3] and not row["draft"]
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
    snapshot(page, year, "web-word-builder-active-time-insights", evidence)
    print(f"Chrome: the backup saved {active_ms} ms across {wall_ms} ms wall time and matched offline Insights.")


def chrome(build, evidence, measure):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(browser, url, viewport={"width": 1260, "height": 850}, locale="en-US")

                def available(target, pattern):
                    controls = target.get_by_role("button", name=pattern)
                    expect(controls).to_have_count(5)
                    return [pattern.search(control.aria_snapshot()).group() for control in controls.all()]

                def build_word(target, labels, pattern, steps, submit):
                    indices = {int(pattern.search(label)[1]): label for label in labels}
                    for index in steps:
                        press(target, indices[index])
                    press(target, submit)

                open_game_page(page, "Play Word Builder")
                started = time.monotonic()
                press(page, "Start session")
                for index in range(4):
                    expect(page.get_by_text(f"Round {index + 1} of 4", exact=True)).to_be_visible()
                    # The tiles land where they stay before their places are read.
                    page.wait_for_timeout(900)
                    labels = available(page, TILE)
                    candidates = solution(labels, TILE, "english", 3)
                    assert len(candidates) >= 3
                    for offset, (_, steps) in enumerate(candidates[:3]):
                        build_word(page, labels, TILE, steps, "Check word")
                        expect(page.get_by_text(f"{offset + 1} of 3 words found", exact=True).first).to_be_visible()
                        if index == 0 and offset == 0:
                            capture(page, button(page, "Finish this tray"), "web-word-builder-active-en", evidence)
                            if measure:
                                page.wait_for_timeout(700)
                                press(page, "Pause")
                                expect(button(page, "Resume")).to_be_enabled()
                                page.wait_for_timeout(2200)
                            page.reload(wait_until="domcontentloaded")
                            enable_semantics(page)
                            open_game_page(page, "Play Word Builder")
                            expect(page.get_by_text("Tray 1 restored with one saved word.", exact=True)).to_be_visible()
                            capture(page, button(page, "Resume"), "web-word-builder-recovery-en", evidence)
                            press(page, "Resume")
                            expect(page.get_by_text("1 of 3 words found", exact=True)).to_be_visible()
                            assert available(page, TILE) == labels
                            build_word(page, labels, TILE, steps, "Check word")
                            expect(page.locator("flt-semantics span").filter(has_text="You already found that word.")).to_be_visible()
                            press(page, "Clear word")
                    if measure and index == 0:
                        page.wait_for_timeout(2200)
                    press(page, "See results" if index == 3 else "Next round")
                expect(page.get_by_text("100 / 100", exact=True)).to_be_visible()
                wall_ms = round((time.monotonic() - started) * 1000)
                expect(page.get_by_text("12 of 12 words found", exact=True)).to_be_visible()
                capture(page, button(page, "Play another session"), "web-word-builder-result-en", evidence)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                open_game_page(page, "Play Word Builder")
                press(page, "View last result")
                expect(page.get_by_text("100 / 100", exact=True)).to_be_visible()
                assert not beyond_fonts(external) and not errors, (external, errors)
                print("Chrome EN: recovered an accepted word in the same tray after reload, rejected a duplicate and reopened a persisted 100/100 result.")
                if measure:
                    observe_active_time(page, evidence, wall_ms)

                narrow, external, errors = start_page(browser, url, viewport={"width": 393, "height": 824}, locale="vi-VN", color_scheme="dark")
                open_game_page(narrow, "Chơi Ghép từ")
                press(narrow, "Thử một lượt tập")
                labels = available(narrow, VI_TILE)
                word, steps = next((word, steps) for word, steps in solution(labels, VI_TILE, "vietnamese", 2) if not word.isascii())
                build_word(narrow, labels, VI_TILE, steps, "Kiểm tra từ")
                expect(narrow.locator("flt-semantics span").filter(has_text=f"Đã chấp nhận từ {word.upper()}")).to_be_visible()
                capture(narrow, button(narrow, "Kết thúc bộ chữ này"), "web-word-builder-vi-dark", evidence)
                assert not beyond_fonts(external) and not errors, (external, errors)
                print(f"Chrome narrow dark VI: accepted the accented word {word} through positional tiles.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-words-qa.xml"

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
            for row in nodes():
                if caption(row) == label:
                    click(row)
                    return
            if scroll:
                adb("shell", "input", "swipe", "510", "1780", "510", "1050", "300")
        raise AssertionError(f"Control unavailable: {label}")

    def open_game():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
        tap("Play Word Builder", scroll=True)

    open_game()
    if any(caption(row) == "Discard saved session" for row in nodes()):
        tap("Discard saved session")
        tap("Discard saved session")
    tap("Start session")
    for index in range(4):
        rendered = nodes()
        assert any(f"Round {index + 1} of 4" in caption(row) for row in rendered)
        tiles = {int(match[1]): row for row in rendered if (match := TILE.fullmatch(caption(row)))}
        assert len(tiles) == 5, [caption(row) for row in rendered]
        tile_labels = {index: caption(row) for index, row in tiles.items()}
        candidates = solution(tile_labels.values(), TILE, "english", 3)
        for offset, (_, steps) in enumerate(candidates[:3]):
            for position in steps:
                tap(tile_labels[position])
            tap("Check word")
            assert any(f"{offset + 1} of 3 words found" in caption(row) for row in nodes())
            if index == 0 and offset == 0:
                open_game()
                assert any("Tray 1 restored with one saved word." in caption(row) for row in nodes())
                (evidence / "android-word-builder-recovery.png").write_bytes(adb("exec-out", "screencap", "-p"))
                tap("Resume")
                restored = nodes()
                assert any("1 of 3 words found" in caption(row) for row in restored)
                assert {int(match[1]): caption(row) for row in restored if (match := TILE.fullmatch(caption(row)))} == tile_labels
        tap("See results" if index == 3 else "Next round", scroll=True)
    assert any("100 / 100" in caption(row) for row in nodes())
    (evidence / "android-word-builder-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    open_game()
    tap("View last result")
    assert any("100 / 100" in caption(row) for row in nodes())
    print("Android emulator: kept the accepted word after force-stop and reopened the persisted 100/100 result.")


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

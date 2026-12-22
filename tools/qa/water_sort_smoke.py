"""Solve the visible Water Sort board using independent breadth-first search."""

import argparse
import functools
import hashlib
import json
import re
import subprocess
import threading
import time
from collections import deque
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from primary_navigation_smoke import tab
from settings_smoke import click
from training_setup_smoke import reveal, snapshot
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


TUBE_LABEL = re.compile(r"Tube ([1-5]): (empty|(?:circle|diamond|triangle)(?:, (?:circle|diamond|triangle))*)")


def parse(labels):
    parsed = sorted((int(number), () if colors == "empty" else tuple(colors.split(", ")))
                    for label in labels for number, colors in [TUBE_LABEL.search(label).groups()])
    assert [index for index, _ in parsed] == [1, 2, 3, 4, 5]
    return tuple(tube for _, tube in parsed)


def candidates(board):
    for source, contents in enumerate(board):
        if not contents:
            continue
        top = contents[-1]
        group = next((i for i, color in enumerate(reversed(contents)) if color != top), len(contents))
        for destination, target in enumerate(board):
            if source == destination or len(target) == 3 or (target and target[-1] != top):
                continue
            amount = min(3 - len(target), group)
            state = list(board)
            state[source] = contents[:-amount]
            state[destination] = target + contents[-amount:]
            yield (source + 1, destination + 1), tuple(state)


def solve(start):
    seen = {tuple(sorted(start))}
    queue = deque([(start, [])])
    while queue:
        board, moves = queue.popleft()
        if all(not tube or (len(tube) == 3 and len(set(tube)) == 1) for tube in board):
            return moves
        for move, result in candidates(board):
            canonical = tuple(sorted(result))
            if canonical not in seen:
                seen.add(canonical)
                queue.append((result, [*moves, move]))
    raise AssertionError(f"Unsolvable displayed arrangement: {start}")


def observe_active_time(page, evidence, wall_ms):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    archive = json.loads(saved.value.path().read_bytes())
    payload = archive["payload"]
    assert archive["version"] in (15, 18)
    assert archive["sha256"] == hashlib.sha256(payload.encode()).hexdigest()
    row, = json.loads(payload)["sessions"]
    assert row["game"] == "PRB02" and row["history"].count("~") == 1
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
    snapshot(page, year, "web-water-sort-active-time-insights", evidence)
    print(f"Chrome: v15 saved {active_ms} ms across {wall_ms} ms wall time and matched offline Insights.")


def chrome(build, evidence, measure):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(browser, url, viewport={"width": 1260, "height": 850}, locale="en-US")
                press(page, "Play Water Sort")
                started = time.monotonic()
                press(page, "Start puzzle")
                tubes = page.get_by_role("button", name=TUBE_LABEL)
                expect(tubes).to_have_count(5)
                initial = parse([control.aria_snapshot() for control in tubes.all()])
                path = solve(initial)
                assert len(path) >= 3
                capture(page, tubes.first, "web-water-sort-active-en", evidence)

                def pour(move):
                    for index in move:
                        control = page.get_by_role("button", name=re.compile(rf"^Tube {index}:"))
                        click(page, control)

                pour(path[0])
                expect(page.get_by_text("Pours: 1", exact=True)).to_be_visible()
                poured = parse([control.aria_snapshot() for control in tubes.all()])
                if measure:
                    page.wait_for_timeout(700)
                    press(page, "Pause")
                    expect(button(page, "Resume")).to_be_enabled()
                    page.wait_for_timeout(2200)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Play Water Sort")
                expect(page.get_by_text("Puzzle restored after one pour.", exact=True)).to_be_visible()
                capture(page, button(page, "Resume"), "web-water-sort-recovery-en", evidence)
                press(page, "Resume")
                expect(tubes).to_have_count(5)
                assert parse([control.aria_snapshot() for control in tubes.all()]) == poured
                press(page, "Undo pour")
                expect(button(page, "Undo pour")).to_be_disabled()
                assert parse([control.aria_snapshot() for control in tubes.all()]) == initial
                for count, move in enumerate(path, 2):
                    pour(move)
                    expect(page.get_by_text(f"Pours: {count}", exact=True)).to_be_visible()
                if measure:
                    page.wait_for_timeout(2200)
                press(page, "See results")
                wall_ms = round((time.monotonic() - started) * 1000)
                expect(page.get_by_role("heading", name="All colors sorted")).to_be_visible()
                expect(page.get_by_text(re.compile(rf"^{len(path) + 1} pours used · Reference solution: \d+ pours$"))).to_be_visible()
                capture(page, button(page, "Next puzzle"), "web-water-sort-result-en", evidence)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Play Water Sort")
                press(page, "View last result")
                expect(page.get_by_role("heading", name="All colors sorted")).to_be_visible()
                assert not external and not errors, (external, errors)
                print(f"Chrome EN: recovered the board and undo after reload, solved in {len(path)} pours plus the recorded undo, and reopened the result.")
                if measure:
                    observe_active_time(page, evidence, wall_ms)

                narrow, external, errors = start_page(browser, url, viewport={"width": 393, "height": 824}, locale="vi-VN", color_scheme="dark")
                press(narrow, "Chơi Rót nước theo màu")
                press(narrow, "Thử một lượt tập")
                capture(narrow, narrow.get_by_role("button", name=re.compile(r"^Ống 1:")), "web-water-sort-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print("Chrome narrow dark VI: rendered tube descriptions and shape-coded layers.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-water-qa.xml"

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
        tap("Play Water Sort", scroll=True)

    open_game()
    if any(caption(node) == "Discard saved session" for node in nodes()):
        tap("Discard saved session")
        tap("Discard saved session")
    tap("Start puzzle")
    tubes = {int(match[1]): node for node in nodes() if (match := TUBE_LABEL.match(caption(node)))}
    path = solve(parse(list(map(caption, tubes.values()))))
    (evidence / "android-water-sort-active.png").write_bytes(adb("exec-out", "screencap", "-p"))
    for index, (source, destination) in enumerate(path):
        current = {int(match[1]): node for node in nodes() if (match := TUBE_LABEL.match(caption(node)))}
        click(current[source])
        selected = next(node for node in nodes() if caption(node).startswith(f"Tube {destination}:"))
        click(selected)
        if index == 0:
            updated = [caption(row) for row in nodes() if TUBE_LABEL.match(caption(row))]
            open_game()
            assert any("Puzzle restored after one pour." == caption(row) for row in nodes())
            (evidence / "android-water-sort-recovery.png").write_bytes(adb("exec-out", "screencap", "-p"))
            tap("Resume")
            restored = [caption(row) for row in nodes() if TUBE_LABEL.match(caption(row))]
            assert parse(restored) == parse(updated)
    tap("See results")
    assert any("100 / 100" in caption(row) for row in nodes())
    (evidence / "android-water-sort-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    open_game()
    tap("View last result")
    assert any("100 / 100" in caption(row) for row in nodes())
    print(f"Android emulator: recovered the same native board after force-stop, solved in {len(path)} independent pours and reopened 100/100.")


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

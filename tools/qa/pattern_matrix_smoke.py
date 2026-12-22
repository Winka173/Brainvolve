"""Solve rendered matrices independently of the Flutter generator and scorer."""

import argparse
import functools
import re
import subprocess
import threading
import time
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


CELL = re.compile(r"Row ([1-3]), column ([1-3]): ([1-3] × (?:circle|triangle|square)(?:, (?:outline|solid|dotted))?)")
OPTION = re.compile(r"Option ([A-D]): ([1-3] × (?:circle|triangle|square)(?:, (?:outline|solid|dotted))?)")


def attributes(label):
    count, description = label.split(" × ")
    symbol, _, fill = description.partition(", ")
    return ("circle triangle square".split().index(symbol), int(count) - 1,
            *(() if not fill else ("outline solid dotted".split().index(fill),)))


def displayed_clues(labels):
    indexed = {(int(row) - 1) * 3 + int(column) - 1: attributes(tile)
               for label in labels for match in CELL.finditer(label)
               for row, column, tile in [match.groups()]}
    assert sorted(indexed) == list(range(8)), (indexed, labels)
    return tuple(indexed[index] for index in range(8))


def displayed_options(labels):
    options = {letter: attributes(tile) for label in labels if (match := OPTION.search(label))
               for letter, tile in [match.groups()]}
    assert sorted(options) == list("ABCD"), (options, labels)
    return options


def answer(clues, options, advanced):
    rules = (
        lambda a, b, c: a == b == c,
        lambda a, b, c: (b - a) % 3 == (c - b) % 3 == 1,
        lambda a, b, c: (a - b) % 3 == (b - c) % 3 == 1,
    )
    if advanced:
        rules += (lambda a, b, c: (a + b) % 3 == c,
                  lambda a, b, c: (a - b) % 3 == c)

    def works(matrix, lines):
        return all(
            any(all(rule(*(matrix[index][feature] for index in line)) for line in lines)
                for rule in rules)
            for feature in range(len(matrix[0]))
        )

    rows = ((0, 1, 2), (3, 4, 5), (6, 7, 8))
    columns = tuple(zip(*rows))
    correct = []
    for letter, tile in options.items():
        matrix = (*clues, tile)
        if works(matrix, rows) or works(matrix, columns):
            correct.append(letter)
    assert len(correct) == 1, (correct, clues, options)
    return correct[0]


def select_tier(page, label):
    control = page.get_by_role("checkbox", name=label)
    expect(control).to_be_visible()
    expect(control).to_be_enabled()
    control.scroll_into_view_if_needed()
    box = control.bounding_box()
    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
    expect(control).to_be_checked()


def chrome(build, evidence, measure):
    from training_time_smoke import read_completed_backup, verify_offline_activity

    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(browser, url, viewport={"width": 1260, "height": 850}, locale="en-US")
                press(page, "Play Pattern Matrix")
                select_tier(page, "Advanced")
                started = time.monotonic()
                press(page, "Start matrices")
                options = page.get_by_role("button", name=OPTION)

                def board():
                    expect(options).to_have_count(4)
                    labels = page.locator("body").aria_snapshot().splitlines()
                    return displayed_clues(labels), displayed_options([node.aria_snapshot() for node in options.all()])

                for round_number in range(1, 11):
                    expect(page.get_by_text(f"Round {round_number} of 10", exact=True)).to_be_visible()
                    clues, selection = board()
                    if round_number == 1:
                        capture(page, options.first, "web-pattern-matrix-active-en", evidence)
                    correct = answer(clues, selection, advanced=True)
                    control = page.get_by_role("button", name=re.compile(rf"^Option {correct}:"))
                    expect(control).to_be_enabled()
                    press(page, OPTION.search(control.aria_snapshot()).group())
                    progress = "Next round" if round_number < 10 else "See results"
                    expect(button(page, progress)).to_be_enabled()
                    assert "That tile completes the matrix." in page.locator("body").aria_snapshot()
                    if round_number == 1:
                        capture(page, button(page, progress), "web-pattern-matrix-review-en", evidence)
                        if measure:
                            page.wait_for_timeout(2200)
                    press(page, progress)
                    if round_number == 1:
                        expect(page.get_by_text("Round 2 of 10", exact=True)).to_be_visible()
                        before = board()
                        if measure:
                            page.wait_for_timeout(700)
                            press(page, "Pause")
                            expect(button(page, "Resume")).to_be_enabled()
                            page.wait_for_timeout(2200)
                        page.reload(wait_until="domcontentloaded")
                        enable_semantics(page)
                        press(page, "Play Pattern Matrix")
                        expect(page.get_by_text("Saved answers: 1.", exact=True)).to_be_visible()
                        capture(page, button(page, "Resume"), "web-pattern-matrix-recovery-en", evidence)
                        press(page, "Resume")
                        expect(page.get_by_text("Round 2 of 10", exact=True)).to_be_visible()
                        assert board() == before
                expect(page.get_by_text("100 / 100", exact=True)).to_be_visible()
                wall_ms = round((time.monotonic() - started) * 1000)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Play Pattern Matrix")
                press(page, "View last result")
                expect(page.get_by_text("100 / 100", exact=True)).to_be_visible()
                capture(page, button(page, "Play again"), "web-pattern-matrix-result-en", evidence)
                assert not external and not errors, (external, errors)
                print("Chrome EN: independently solved 10 advanced matrices, verified exact recovery and reopened 100/100.")
                if measure:
                    row = read_completed_backup(page, "PAT01", 16)
                    active_ms = row["activeMs"]
                    assert len(row["selections"]) == 10 and 700 <= active_ms <= wall_ms - 4000
                    verify_offline_activity(page, active_ms, "web-pattern-matrix-active-time-insights", evidence)
                    print(f"Chrome: v16 saved {active_ms} ms across {wall_ms} ms wall time and matched offline Insights.")

                narrow, external, errors = start_page(browser, url, viewport={"width": 393, "height": 824}, locale="vi-VN", color_scheme="dark")
                press(narrow, "Chơi Ma trận quy luật")
                select_tier(narrow, "Nâng cao")
                press(narrow, "Bắt đầu giải ma trận")
                capture(narrow, narrow.get_by_role("button", name=re.compile("^Phương án A")), "web-pattern-matrix-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print("Chrome narrow dark VI: rendered all three traits and localized option descriptions.")

                practice, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824}, locale="vi-VN", color_scheme="dark",
                )
                press(practice, "Chơi Ma trận quy luật")
                press(practice, "Luyện tập")
                instructions = practice.get_by_text(re.compile("Các hình lặp theo thứ tự tròn, tam giác, vuông")).first
                expect(instructions).to_be_visible()
                practice.wait_for_timeout(400)  # Allow the Flutter route and fallback check to settle.
                capture(practice, instructions, "web-pattern-matrix-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print("Chrome narrow dark VI: localized practice instructions rendered without external fonts.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-pattern-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return {row.get("content-desc") or row.get("text"): row
                for row in ElementTree.fromstring(adb("shell", "cat", dump)).iter("node")
                if row.get("content-desc") or row.get("text")}

    def click(node):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    def tap(label, scroll=False):
        for _ in range(6 if scroll else 1):
            found = nodes().get(label)
            if found is not None:
                click(found)
                return
            if scroll:
                adb("shell", "input", "swipe", "510", "1780", "510", "1050", "300")
        raise AssertionError(f"Control unavailable: {label}")

    def open_game():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
        tap("Play Pattern Matrix", scroll=True)

    def snapshot(label):
        (evidence / f"android-pattern-matrix-{label}.png").write_bytes(adb("exec-out", "screencap", "-p"))

    open_game()
    if "Discard saved session" in nodes():
        tap("Discard saved session")
        tap("Discard saved session")
    tap("Start matrices")
    before = None
    for round_number in range(1, 7):
        current = nodes()
        assert f"Round {round_number} of 6" in current
        clues, choices = displayed_clues(current), displayed_options(current)
        if round_number == 1:
            snapshot("active")
        if before is not None:
            assert before == (clues, choices)
            before = None
        correct = answer(clues, choices, advanced=False)
        control = next(row for label, row in current.items() if label.startswith(f"Option {correct}:"))
        click(control)
        tap("Next round" if round_number < 6 else "See results", scroll=True)
        if round_number == 1:
            next_puzzle = nodes()
            before = displayed_clues(next_puzzle), displayed_options(next_puzzle)
            open_game()
            assert "Saved answers: 1." in nodes()
            snapshot("recovery")
            tap("Resume")
    assert "100 / 100" in nodes()
    open_game()
    tap("View last result")
    assert "100 / 100" in nodes()
    snapshot("result")
    print("Android emulator: independently solved six starter matrices, verified exact force-stop recovery and reopened 100/100.")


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

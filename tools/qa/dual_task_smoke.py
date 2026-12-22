"""Exercise the two Dual Task channels from actual displayed cues."""

import argparse
import functools
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


TARGET = re.compile(r"Target at row ([1-3]), column ([1-3])")
SIGNAL = re.compile(r"Signal at row ([1-3]), column ([1-3])")
NUMBER = re.compile(r"Number ([1-9][0-9])\b")


def decode(labels):
    def read(pattern):
        values = {match.groups() for label in labels if (match := pattern.search(label))}
        assert len(values) == 1, (pattern, values, labels)
        return values.pop()
    return read(TARGET), read(SIGNAL), int(read(NUMBER)[0])


def choices(cues):
    target, signal, number = cues
    return "Same position" if target == signal else "Different positions", "Odd" if number % 2 else "Even"


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                viewport = {"width": 1260, "height": 850}
                page, external, errors = start_page(browser, url, viewport=viewport, locale="en-US")
                press(page, "Play Dual Task")
                press(page, "Start dual task")

                def board(screen):
                    expect(button(screen, "Odd")).to_be_enabled()
                    expect(button(screen, "Same position")).to_be_enabled()
                    labels = screen.locator("body").aria_snapshot().splitlines()
                    return decode(labels)

                for round_number in range(1, 9):
                    expect(page.get_by_text(f"Round {round_number} of 8", exact=True)).to_be_visible()
                    position, parity = choices(board(page))
                    if round_number == 1:
                        capture(page, button(page, parity), "web-dual-task-active-en", evidence)
                    press(page, parity)
                    expect(page.get_by_text("Answer recorded", exact=True).first).to_be_visible()
                    press(page, position)
                    progress = "Next round" if round_number < 8 else "See results"
                    expect(button(page, progress)).to_be_enabled()
                    review = page.locator("body").aria_snapshot()
                    assert f"Correct answer: {position}" in review and f"Correct answer: {parity}" in review
                    press(page, progress)
                    if round_number == 1:
                        before = board(page)
                        page.reload(wait_until="domcontentloaded")
                        enable_semantics(page)
                        press(page, "Play Dual Task")
                        expect(page.get_by_text("Saved pairs: 1.", exact=True)).to_be_visible()
                        capture(page, button(page, "Resume"), "web-dual-task-recovery-en", evidence)
                        press(page, "Resume")
                        assert board(page) == before
                expect(page.get_by_text("100 / 100", exact=True)).to_be_visible()
                assert page.locator("body").aria_snapshot().count("Correct: 8 / 8") >= 2
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Play Dual Task")
                press(page, "View last result")
                expect(page.get_by_text("100 / 100", exact=True)).to_be_visible()
                expect(page.get_by_text("100 / 100", exact=True)).to_be_visible()
                assert page.locator("body").aria_snapshot().count("Correct: 8 / 8") >= 2
                capture(page, button(page, "Play again"), "web-dual-task-result-en", evidence)
                assert not external and not errors, (external, errors)

                timed, external, errors = start_page(browser, url, viewport=viewport, locale="en-US")
                press(timed, "Play Dual Task")
                toggle = timed.get_by_role("switch", name=re.compile("Timed cues"))
                expect(toggle).to_be_enabled()
                box = toggle.bounding_box()
                timed.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
                expect(toggle).to_be_checked()
                press(timed, "Start dual task")
                expect(timed.get_by_text("Waiting for cue", exact=True).first).to_be_visible(timeout=3000)
                position, parity = choices(board(timed))
                press(timed, position)
                press(timed, parity)
                expect(button(timed, "Next round")).to_be_enabled()
                timed_review = timed.locator("body").aria_snapshot()
                assert f"Correct answer: {position}" in timed_review and f"Correct answer: {parity}" in timed_review
                capture(timed, button(timed, "Next round"), "web-dual-task-timed-review-en", evidence)
                assert not external and not errors, (external, errors)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824}, locale="vi-VN", color_scheme="dark"
                )
                narrow.mouse.move(180, 410)
                narrow.mouse.wheel(0, 590)
                press(narrow, "Chơi Nhiệm vụ kép")
                press(narrow, "Bắt đầu nhiệm vụ kép")
                capture(narrow, button(narrow, "Số lẻ"), "web-dual-task-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print("Chrome: solved eight pairs with 8/8 on each channel, verified both live timed targets and exact restart, and rendered narrow dark VI.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-dual-qa.xml"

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
            if (row := nodes().get(label)) is not None:
                click(row)
                return
            if scroll:
                adb("shell", "input", "swipe", "510", "1780", "510", "1050", "300")
        raise AssertionError(f"Control unavailable: {label}")

    def open_game():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
        tap("Play Dual Task", scroll=True)

    def snapshot(label):
        (evidence / f"android-dual-task-{label}.png").write_bytes(adb("exec-out", "screencap", "-p"))

    open_game()
    if "Discard saved session" in nodes():
        tap("Discard saved session")
        tap("Discard saved session")
    tap("Start dual task")
    before = None
    for round_number in range(1, 9):
        current = nodes()
        assert f"Round {round_number} of 8" in current, current
        observed = decode(current)
        if round_number == 1:
            snapshot("active")
        if before is not None:
            assert before == observed
            before = None
        position, parity = choices(observed)
        click(current[parity])
        tap(position)
        tap("Next round" if round_number < 8 else "See results", scroll=True)
        if round_number == 1:
            before = decode(nodes())
            open_game()
            assert "Saved pairs: 1." in nodes()
            snapshot("recovery")
            tap("Resume")
    assert "100 / 100" in nodes()
    open_game()
    tap("View last result")
    assert "100 / 100" in nodes()
    snapshot("result")
    print("Android emulator: solved eight pairs from rendered cues, restored the exact next pair and reopened 100/100.")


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

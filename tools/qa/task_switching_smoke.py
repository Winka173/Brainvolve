"""Read the active rule and grade the rendered Task Switching release."""

import argparse
import functools
import re
import subprocess
import threading
from collections import Counter
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from sequence_recall_smoke import semantic_text
from shape_sequence_smoke import ROOT, transfer
from training_setup_smoke import reveal
from web_smoke import QuietHandler, button, capture, enable_semantics, observe_errors, press, start_page


CUE = re.compile(r"^(Even or odd\?|Compare with 10) · Number (\d+)$")


def solve(cue):
    rule, number = CUE.fullmatch(cue).groups()
    number = int(number)
    assert 1 <= number <= 19 and number != 10
    if rule == "Even or odd?":
        answers = ("Even", "Odd")
        winner = number % 2
    else:
        answers = ("Below 10", "Above 10")
        winner = int(number > 10)
    return rule, answers[winner], answers[1 - winner]


def result(counts):
    return (f"Rule changed: {counts['correct switch']}/{counts['switch']} correct"
            f" · Same rule: {counts['correct repeat']}/{counts['repeat']} correct")


def chrome(build, evidence):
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
                press(page, "Play Task Switching")
                advanced = page.get_by_role("checkbox", name="Advanced", exact=True)
                expect(advanced).to_be_enabled()
                tile = advanced.bounding_box()
                page.mouse.click(tile["x"] + tile["width"] / 2, tile["y"] + tile["height"] / 2)
                expect(advanced).to_be_checked()
                expect(semantic_text(page, "18 rounds · 13 rule changes")).to_be_visible()
                press(page, "Start session")
                previous = None
                counts = Counter()
                seen = set()
                missed = False
                for index in range(1, 19):
                    expect(semantic_text(page, f"Round {index} of 18")).to_be_visible()
                    read_cue = semantic_text(page, CUE)
                    expect(read_cue).to_be_visible()
                    cue = read_cue.inner_text()
                    rule, answer, other = solve(cue)
                    seen.add(cue.rsplit(" ", 1)[1])
                    if index == 1:
                        capture(page, button(page, answer), "web-task-switching-cue-en", evidence)
                    change = previous is not None and rule != previous
                    previous = rule
                    group = "switch" if change else "repeat"
                    counts[group] += 1
                    mistake = change and not missed
                    if mistake:
                        missed = True
                        press(page, other)
                        feedback = f"You chose {other}. The correct answer is {answer}."
                    else:
                        counts["correct " + group] += 1
                        press(page, answer)
                        feedback = f"Correct. {answer}."
                    expect(semantic_text(page, feedback)).to_be_visible()
                    if mistake:
                        assert not errors, errors
                        context.set_offline(True)
                        response = page.reload(wait_until="domcontentloaded")
                        assert response and response.from_service_worker
                        enable_semantics(page)
                        press(page, "Play Task Switching")
                        press(page, "Resume")
                        expect(semantic_text(page, cue)).to_be_visible()
                        expect(semantic_text(page, feedback)).to_be_visible()
                        page.wait_for_timeout(250)
                        capture(page, button(page, "Next round"), "web-task-switching-recovered-en", evidence)
                    press(page, "Next round" if index < 18 else "See results")
                assert len(seen) == 18 and counts["switch"] == 13 and counts["correct switch"] == 12
                expect(semantic_text(page, result(counts))).to_be_visible()
                expect(semantic_text(page, "In-app score: 94/100")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "web-task-switching-result-en", evidence)
                assert len(errors) <= 1 and all(
                    message == "An unknown error occurred when fetching the script."
                    for message in errors
                ), errors
                context.set_offline(False)
                restored, _ = transfer(page, browser, url, viewport, game_id="MUL09", title="Task Switching", score=94)
                expect(semantic_text(restored, result(counts))).to_be_visible()

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                reveal(narrow, button(narrow, "Chơi Đổi quy tắc"))
                press(narrow, "Chơi Đổi quy tắc")
                press(narrow, "Thử một lượt tập")
                press(narrow, "Lẻ")
                press(narrow, "Vòng tiếp theo")
                expect(semantic_text(narrow, "So sánh với 10 · Số 8")).to_be_visible()
                press(narrow, "Nhỏ hơn 10")
                expect(semantic_text(narrow, "Đúng. Nhỏ hơn 10.")).to_be_visible()
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "web-task-switching-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 18 numbers and 13 rule changes, 94/100, exact offline review, v18 transfer and both rules in Vietnamese practice.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-task-switching-smoke.xml"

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
            if "Play Task Switching" in screen:
                break
            adb("shell", "input", "swipe", x, str(height * 3 // 4), x, str(height * 2 // 5), "300")
            screen = nodes()
        tap("Play Task Switching", screen)

    open_game()
    tap("Start session")
    previous = None
    counts = Counter()
    for index in range(1, 11):
        screen = nodes()
        assert f"Round {index} of 10" in screen, list(screen)
        cue, = [label for label in screen if CUE.fullmatch(label)]
        rule, answer, _ = solve(cue)
        change = previous is not None and rule != previous
        previous = rule
        group = "switch" if change else "repeat"
        counts[group] += 1
        counts["correct " + group] += 1
        tap(answer, screen)
        if index == 1:
            open_game()
            tap("Resume")
            review = nodes()
            assert cue in review and f"Correct. {answer}." in review
            (evidence / "android-task-switching-recovered.png").write_bytes(adb("exec-out", "screencap", "-p"))
        tap("Next round" if index < 10 else "See results")
    assert counts["switch"] == 4
    open_game()
    tap("View last result")
    finished = nodes()
    assert "In-app score: 100/100" in finished and result(counts) in finished
    (evidence / "android-task-switching-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print("Android emulator: 10 graded rounds, four changes and the exact review and 100/100 result after force-stop.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-task-switching")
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

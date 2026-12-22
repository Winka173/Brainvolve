"""Infer the next shape tile from the rendered rhythm and sequence."""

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
TILE = re.compile(r"^Option (\d+), (.+)$")
CUE = re.compile(r"^Position (\d+), (.+)$")
CYCLIC = ("Two tiles alternate.", "A group of three tiles repeats.",
          "Each of three tiles appears twice before the pattern repeats.",
          "Three tiles appear in order and then in reverse.")


def solve(labels, shown, rule):
    indexed = [(int(match[1]), match[2]) for cue in shown if (match := CUE.fullmatch(cue))]
    glyphs = [details for _, details in sorted(indexed)]
    assert len(glyphs) >= 5, shown
    if rule == CYCLIC[3]:
        expected = glyphs[5 - len(glyphs) % 6]
    else:
        cycle = (2, 3, 6)[CYCLIC.index(rule)]
        expected = glyphs[-cycle]
    matching, = [label for label in labels if (match := TILE.fullmatch(label)) and match[2] == expected]
    return matching, expected


def read_board(page):
    controls = button(page, TILE)
    expect(controls).to_have_count(4)
    labels = [control.get_attribute("aria-label") or control.inner_text().strip()
              for control in controls.all()]
    shown = semantic_text(page, CUE).all_text_contents()
    promise = semantic_text(page, re.compile(r"^(Two tiles|A group|Each of|Three tiles)"))
    expect(promise).to_be_visible()
    rule = promise.inner_text().strip()
    return labels, shown, rule


def transfer(page, browser, url, viewport, *, game_id="PAT02", title="Shape Sequence", score=90):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    data = saved.value.path().read_bytes()
    archive = json.loads(data)
    payload = json.loads(archive["payload"])
    assert archive["version"] == 18 and game_id in payload["games"]
    assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
    row, = payload["sessions"]
    assert row["game"] == game_id and row["completedMs"] and row["activeMs"] > 0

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
    press(restored, f"Play {title}")
    press(restored, "View last result")
    expect(semantic_text(restored, f"In-app score: {score}/100")).to_be_visible()
    assert not external and not errors, (external, errors)
    return restored, row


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
                press(page, "Play Shape Sequence")
                advanced = page.get_by_role("checkbox", name="Advanced", exact=True)
                expect(advanced).to_be_enabled()
                tile = advanced.bounding_box()
                page.mouse.click(tile["x"] + tile["width"] / 2, tile["y"] + tile["height"] / 2)
                expect(advanced).to_be_checked()
                press(page, "Start session")
                for index in range(1, 11):
                    expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
                    labels, shown, rule = read_board(page)
                    winner, detail = solve(labels, shown, rule)
                    choice = winner if index > 1 else next(label for label in labels if label != winner)
                    if index == 1:
                        capture(page, button(page, choice), "web-shape-sequence-board-en", evidence)
                    press(page, choice)
                    selected = TILE.fullmatch(choice)[1]
                    solution = TILE.fullmatch(winner)[1]
                    feedback = (f"Correct. Option {solution} follows the pattern." if choice == winner
                                else f"You chose option {selected}. Option {solution} follows the pattern.")
                    expect(semantic_text(page, feedback)).to_be_visible()
                    expect(semantic_text(page, f"The pattern returns to {detail}.")).to_be_visible()
                    if index == 1:
                        assert not errors, errors
                        context.set_offline(True)
                        response = page.reload(wait_until="domcontentloaded")
                        assert response and response.from_service_worker
                        enable_semantics(page)
                        press(page, "Play Shape Sequence")
                        press(page, "Resume")
                        assert read_board(page) == (labels, shown, rule)
                        expect(semantic_text(page, feedback)).to_be_visible()
                        page.wait_for_timeout(400)
                        capture(page, button(page, "Next round"), "web-shape-sequence-recovered-en", evidence)
                    press(page, "Next round" if index < 10 else "See results")
                expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
                page.wait_for_timeout(350)
                capture(page, button(page, "Set up a new session"), "web-shape-sequence-result-en", evidence)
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
                reveal(narrow, button(narrow, "Chơi Dãy hình theo quy luật"))
                press(narrow, "Chơi Dãy hình theo quy luật")
                press(narrow, "Thử một lượt tập")
                press(narrow, re.compile(r"^Phương án 2, "))
                expect(semantic_text(narrow, "Đúng. Phương án 2 theo đúng quy luật.")).to_be_visible()
                expect(semantic_text(narrow, "Quy luật đưa dãy trở lại ô 2 × hình tam giác.")).to_be_visible()
                narrow.wait_for_timeout(250)
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "web-shape-sequence-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: inferred ten unique next tiles from Advanced rhythms, 90/100 with one miss, exact offline review, v18 transfer and Vietnamese practice.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-shape-sequence-smoke.xml"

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
        for _ in range(7):
            if "Play Shape Sequence" in screen:
                break
            adb("shell", "input", "swipe", x, str(height * 3 // 4), x, str(height * 2 // 5), "300")
            screen = nodes()
        tap("Play Shape Sequence", screen)

    open_game()
    tap("Start session")
    for round_index in range(1, 7):
        screen = nodes()
        assert f"Round {round_index} of 6" in screen, list(screen)
        rule = next(name for name in screen if name in CYCLIC)
        choice, expected = solve(screen, screen, rule)
        slot = TILE.fullmatch(choice)[1]
        tap(choice, screen)
        feedback = f"Correct. Option {slot} follows the pattern."
        if round_index == 1:
            assert feedback in nodes()
            open_game()
            tap("Resume")
            review = nodes()
            assert feedback in review and f"The pattern returns to {expected}." in review
            (evidence / "android-shape-sequence-recovered.png").write_bytes(adb("exec-out", "screencap", "-p"))
        tap("Next round" if round_index < 6 else "See results")
    assert "In-app score: 100/100" in nodes()
    open_game()
    tap("View last result")
    assert "In-app score: 100/100" in nodes()
    (evidence / "android-shape-sequence-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print("Android emulator: independently solved six sequences at 100/100 and recovered the exact explanation and result after force-stop.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-shape-sequence")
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

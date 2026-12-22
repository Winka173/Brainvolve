"""Verify exact keyed multiplication, skips, streaks and checkpoint recovery."""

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
EXPRESSION = re.compile(r"^(\d+) times (\d+)$")


def puzzle(page):
    shown = semantic_text(page, EXPRESSION)
    expect(shown).to_be_visible()
    return tuple(map(int, EXPRESSION.fullmatch(shown.inner_text().strip()).groups()))


def transfer(page, browser, url, viewport, expected):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    data = saved.value.path().read_bytes()
    archive = json.loads(data)
    payload = json.loads(archive["payload"])
    assert archive["version"] == 18 and {"MEM02", "MEM03", "MAT03"}.issubset(payload["games"])
    assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
    row, = payload["sessions"]
    assert row["game"] == "MAT03" and row["completedMs"] and row["activeMs"] > 0

    fresh, external, errors = start_page(browser, url, viewport=viewport, locale="en-US")
    reveal(fresh, button(fresh, "Progress backup"))
    press(fresh, "Progress backup")
    with fresh.expect_file_chooser() as opened:
        press(fresh, "Open backup file")
    opened.value.set_files({
        "name": "brainvolve-progress.json", "mimeType": "application/json", "buffer": data,
    })
    press(fresh, "Merge with local progress")
    expect(fresh.get_by_text(re.compile(r"^Imported 1 .* Updated 0$")).last).to_be_visible()
    press(fresh, "Back")
    press(fresh, "Play Multiplication Rush")
    press(fresh, "View last result")
    expect(semantic_text(fresh, f"In-app score: {expected}/100")).to_be_visible()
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
                press(page, "Play Multiplication Rush")
                advanced = page.get_by_role("checkbox", name="Advanced", exact=True)
                expect(advanced).to_be_enabled()
                tile = advanced.bounding_box()
                page.mouse.click(tile["x"] + tile["width"] / 2, tile["y"] + tile["height"] / 2)
                expect(advanced).to_be_checked()
                press(page, "Start session")
                for round_index in range(1, 17):
                    expect(semantic_text(page, f"Round {round_index} of 16")).to_be_visible()
                    left, right = puzzle(page)
                    product = left * right
                    field = page.get_by_role("textbox", name="Enter the product", exact=True)
                    equation = f"{left} × {right} = {product}"
                    if round_index == 3:
                        press(page, "Skip this product")
                        feedback = f"Skipped. {equation}"
                    else:
                        expect(field).to_be_enabled()
                        field.click()
                        if round_index == 1:
                            page.keyboard.insert_text(f"-{product}")
                            expect(field).to_have_value("")
                            expect(button(page, "Check answer")).to_be_disabled()
                        submitted = product + (round_index == 2)
                        page.keyboard.insert_text(str(submitted))
                        expect(field).to_have_value(str(submitted))
                        if round_index == 1:
                            page.wait_for_timeout(250)
                            capture(page, button(page, "Check answer"), "web-multiplication-rush-board-en", evidence)
                        page.keyboard.press("Enter")
                        feedback = f"Correct. {equation}" if submitted == product else f"You entered {submitted}. {equation}"
                    expect(semantic_text(page, feedback)).to_be_visible()
                    if round_index == 1:
                        assert not errors, errors
                        context.set_offline(True)
                        response = page.reload(wait_until="domcontentloaded")
                        assert response and response.from_service_worker
                        enable_semantics(page)
                        press(page, "Play Multiplication Rush")
                        press(page, "Resume")
                        assert puzzle(page) == (left, right)
                        expect(semantic_text(page, feedback)).to_be_visible()
                        expect(semantic_text(page, "Streak 1 · Best 1")).to_be_visible()
                        page.wait_for_timeout(400)
                        capture(page, button(page, "Next round"), "web-multiplication-rush-recovered-review-en", evidence)
                    press(page, "Next round" if round_index < 16 else "See results")
                expect(semantic_text(page, "In-app score: 88/100")).to_be_visible()
                expect(semantic_text(page, "14 correct · 1 missed · 1 skipped · Best streak 13")).to_be_visible()
                page.wait_for_timeout(350)
                capture(page, button(page, "Set up a new session"), "web-multiplication-rush-result-en", evidence)
                assert len(errors) <= 1 and all(
                    message == "An unknown error occurred when fetching the script."
                    for message in errors
                ), errors
                context.set_offline(False)
                transfer(page, browser, url, viewport, 88)
                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                reveal(narrow, button(narrow, "Chơi Nhân liên tiếp"))
                press(narrow, "Chơi Nhân liên tiếp")
                press(narrow, "Thử một lượt tập")
                local_input = narrow.get_by_role("textbox", name="Nhập tích", exact=True)
                expect(local_input).to_be_enabled()
                local_input.click()
                narrow.keyboard.insert_text("42")
                press(narrow, "Kiểm tra đáp án")
                expect(semantic_text(narrow, "Đúng. 6 × 7 = 42")).to_be_visible()
                narrow.wait_for_timeout(250)
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "web-multiplication-rush-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: verified sixteen keyed products, one miss, one skip, the best streak, 88/100, exact offline recovery, v18 transfer and Vietnamese practice.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-multiplication-rush-smoke.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        tree = ElementTree.fromstring(adb("shell", "cat", dump))
        return {
            label: node
            for node in tree.iter("node")
            for label in (node.get("content-desc") or node.get("text") or node.get("class") or "").splitlines()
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
        if "Multiplication Rush" in screen and "Back" in screen:
            tap("Back", screen)
            screen = nodes()
        for _ in range(3):
            if "Play Multiplication Rush" in screen:
                break
            adb("shell", "input", "swipe", x, str(height * 3 // 4), x, str(height * 2 // 5), "300")
            screen = nodes()
        tap("Play Multiplication Rush", screen)

    open_game()
    opened = nodes()
    tap("Resume" if "Resume" in opened else "Start session", opened)
    for round_index in range(1, 9):
        screen = nodes()
        assert f"Round {round_index} of 8" in screen, list(screen)
        match = next((EXPRESSION.fullmatch(name) for name in screen if EXPRESSION.fullmatch(name)), None)
        assert match, list(screen)
        left, right = map(int, match.groups())
        correct = left * right
        tap("Enter the product" if "Enter the product" in screen else "android.widget.EditText", screen)
        adb("shell", "input", "text", str(correct))
        adb("shell", "input", "keyevent", "66")
        feedback = f"Correct. {left} × {right} = {correct}"
        if round_index == 1:
            assert feedback in nodes()
            open_game()
            tap("Resume")
            assert feedback in nodes()
            (evidence / "android-multiplication-rush-recovered.png").write_bytes(adb("exec-out", "screencap", "-p"))
        tap("Next round" if round_index < 8 else "See results")
    assert "In-app score: 100/100" in nodes()
    open_game()
    tap("View last result")
    assert "In-app score: 100/100" in nodes()
    (evidence / "android-multiplication-rush-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print("Android emulator: solved eight visible problems at 100/100 and recovered the exact graded round and result after force-stop.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-multiplication-rush")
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

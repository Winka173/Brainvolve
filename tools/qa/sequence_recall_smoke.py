"""Play Sequence Recall using rendered cues and verify recovery offline."""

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

from training_setup_smoke import reveal
from web_smoke import (
    QuietHandler, button, capture, enable_semantics, observe_errors, press, start_page,
)


ROOT = Path(__file__).resolve().parents[2]
CUE = re.compile(r"Position (\d+) of (\d+): ([1-8])")


def semantic_text(page, label):
    return page.get_by_text(label, exact=True).and_(page.locator("flt-semantics span"))


def visible_cue(page, position, total):
    pattern = re.compile(rf"^Position {position} of {total}: [1-8]$")
    node = semantic_text(page, pattern)
    expect(node).to_be_visible()
    current, length, digit = CUE.fullmatch(node.inner_text()).groups()
    assert (int(current), int(length)) == (position, total)
    return digit


def open_sequence(page):
    press(page, "Play Sequence Recall")


def transfer_result(page, browser, url, viewport, evidence):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    data = saved.value.path().read_bytes()
    envelope = json.loads(data)
    payload = json.loads(envelope["payload"])
    assert envelope["version"] == 18 and "MEM02" in payload["games"]
    assert envelope["sha256"] == hashlib.sha256(envelope["payload"].encode()).hexdigest()
    row, = payload["sessions"]
    assert row["game"] == "MEM02" and row["completedMs"] and row["activeMs"] > 0

    fresh, external, errors = start_page(browser, url, viewport=viewport, locale="en-US")
    reveal(fresh, button(fresh, "Progress backup"))
    press(fresh, "Progress backup")
    with fresh.expect_file_chooser() as opened:
        press(fresh, "Open backup file")
    opened.value.set_files({
        "name": "brainvolve-progress.json", "mimeType": "application/json", "buffer": data,
    })
    expect(button(fresh, "Merge with local progress")).to_be_enabled()
    capture(fresh, button(fresh, "Merge with local progress"), "web-sequence-backup-v18-en", evidence)
    press(fresh, "Merge with local progress")
    expect(fresh.get_by_text(re.compile(r"^Imported 1 .* Updated 0$")).last).to_be_visible()
    press(fresh, "Back")
    open_sequence(fresh)
    press(fresh, "View last result")
    expect(fresh.get_by_text("In-app score: 100/100", exact=True)).to_be_visible()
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
                open_sequence(page)
                press(page, "Start session")
                for round_index, total in enumerate((3, 3, 4, 4, 5), start=1):
                    expect(page.get_by_text(f"Round {round_index} of 5", exact=True)).to_be_visible()
                    cues = []
                    for position in range(1, total + 1):
                        cues.append(visible_cue(page, position, total))
                        if round_index == position == 1:
                            capture(page, button(page, "Show next number"), "web-sequence-cue-en", evidence)
                        press(page, "Recall the sequence" if position == total else "Show next number")
                    expect(semantic_text(page, CUE)).to_have_count(0)
                    if round_index == 1:
                        page.keyboard.press(cues[0])
                    else:
                        press(page, cues[0])
                    expect(semantic_text(page, f"1 of {total} numbers entered")).to_be_visible()
                    if round_index == 1:
                        assert not errors, errors
                        context.set_offline(True)
                        response = page.reload(wait_until="domcontentloaded")
                        assert response and response.from_service_worker
                        enable_semantics(page)
                        open_sequence(page)
                        press(page, "Resume")
                        expect(semantic_text(page, "1 of 3 numbers entered")).to_be_visible()
                        page.wait_for_timeout(400)
                        capture(page, button(page, cues[1]), "web-sequence-recovered-en", evidence)
                    for digit in cues[1:]:
                        press(page, digit)
                    press(page, "Check answer")
                    expect(semantic_text(page, f"{total} of {total} positions correct")).to_be_visible()
                    press(page, "Next round" if round_index < 5 else "See results")
                expect(page.get_by_text("In-app score: 100/100", exact=True)).to_be_visible()
                response = page.reload(wait_until="domcontentloaded")
                assert response and response.from_service_worker
                enable_semantics(page)
                open_sequence(page)
                press(page, "View last result")
                expect(page.get_by_text("5 of 5 rounds fully correct")).to_be_visible()
                page.wait_for_timeout(400)
                capture(page, button(page, "Set up a new session"), "web-sequence-result-en", evidence)
                # Chrome probes for a new worker on each disconnected reload.
                assert len(errors) <= 2 and all(
                    message == "An unknown error occurred when fetching the script."
                    for message in errors
                ), errors
                context.set_offline(False)
                transfer_result(page, browser, url, viewport, evidence)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                press(narrow, "Chơi Nhớ dãy số")
                press(narrow, "Thử một lượt tập")
                for label in ("Hiện số tiếp theo", "Hiện số tiếp theo", "Nhập lại dãy số"):
                    press(narrow, label)
                for digit in ("2", "4", "2"):
                    press(narrow, digit)
                press(narrow, "Kiểm tra đáp án")
                expect(semantic_text(narrow, "Đúng 3/3 vị trí")).to_be_visible()
                narrow.wait_for_timeout(250)
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "web-sequence-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)

                automatic, external, errors = start_page(
                    browser, url, viewport=viewport, locale="en-US",
                )
                open_sequence(automatic)
                automatic_picker = automatic.get_by_role("checkbox", name="Automatic")
                expect(automatic_picker).to_be_enabled()
                target = automatic_picker.bounding_box()
                automatic.mouse.click(target["x"] + target["width"]/2, target["y"] + target["height"]/2)
                expect(automatic_picker).to_be_checked()
                press(automatic, "Start session")
                expect(semantic_text(automatic, "0 of 3 numbers entered")).to_be_visible(timeout=9000)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 100/100, offline mid-recall recovery, v18 transfer, automatic cues, and Vietnamese practice.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-sequence-smoke.xml"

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
        tap("Play Sequence Recall")

    def snapshot(label):
        (evidence / f"android-sequence-{label}.png").write_bytes(adb("exec-out", "screencap", "-p"))

    open_game()
    tap("Start session")
    for round_index, total in enumerate((3, 3, 4, 4, 5), start=1):
        cues = []
        for position in range(1, total + 1):
            screen = nodes()
            matches = [m.groups() for label in screen if (m := CUE.fullmatch(label))]
            assert len(matches) == 1, list(screen)
            current, length, digit = matches[0]
            assert (int(current), int(length)) == (position, total)
            cues.append(digit)
            tap("Recall the sequence" if position == total else "Show next number", screen)
        tap(cues[0])
        if round_index == 1:
            open_game()
            tap("Resume")
            assert "1 of 3 numbers entered" in nodes()
            snapshot("recovered")
        for digit in cues[1:]:
            tap(digit)
        tap("Check answer")
        tap("Next round" if round_index < 5 else "See results")
    assert "In-app score: 100/100" in nodes()
    open_game()
    tap("View last result")
    assert "In-app score: 100/100" in nodes()
    snapshot("result")
    print("Android emulator: 100/100 from visible cues, exact first digit after force-stop, and recovered result.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-sequence-recall")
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

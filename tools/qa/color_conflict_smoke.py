"""Play rendered Color Conflict prompts on Chrome or a dedicated Android emulator."""

import argparse
import functools
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from web_smoke import QuietHandler, button, capture, press, start_page


STIMULUS = re.compile(r"Word: (Red|Blue|Green|Violet)\. Ink: (Red|Blue|Green|Violet)\.")
INK = "Match the ink color"
WORD = "Match the written word"


def answer(text):
    word, ink = STIMULUS.search(text).groups()
    assert (INK in text) != (WORD in text), text
    return ink if INK in text else word


def enable_switch(page, label):
    control = page.get_by_role("switch", name=re.compile(f"^{re.escape(label)}"))
    expect(control).to_be_visible()
    control.scroll_into_view_if_needed()
    box = control.bounding_box()
    assert box
    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
    expect(control).to_be_checked()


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
                press(page, "Play Color Conflict")
                press(page, "Try two examples")
                capture(page, page.get_by_role("heading", name=INK), "web-color-conflict-example-en", evidence)
                press(page, "Blue")
                expect(page.get_by_text("The matching answer was Red.", exact=True)).to_be_visible()
                press(page, "Next example")
                press(page, "Green")
                press(page, "Done")
                press(page, "Start game")
                for index in range(12):
                    expect(page.get_by_text(f"Card {index + 1} of 12", exact=True)).to_be_visible()
                    heading = page.get_by_role("heading", name=re.compile(r"^Match the "))
                    expect(heading).to_be_visible()
                    if index == 0:
                        capture(page, heading, "web-color-conflict-active-en", evidence)
                    press(page, answer(page.locator("body").aria_snapshot()))
                    expect(page.get_by_text("Correct", exact=True)).to_be_visible()
                    press(page, "See results" if index == 11 else "Next card")
                expect(page.get_by_text("In-app score: 100/100", exact=True)).to_be_visible()
                capture(page, button(page, "Play again"), "web-color-conflict-result-en", evidence)
                press(page, "Change settings")
                enable_switch(page, "Timed responses")
                expect(page.get_by_role("switch", name=re.compile(r"5\.5 seconds per card"))).to_be_visible()
                press(page, "Start game")
                expect(page.get_by_text(re.compile("^Time is up\\."))).to_be_visible(timeout=9000)
                capture(page, button(page, "Next card"), "web-color-conflict-timeout-en", evidence)
                assert not external and not errors, (external, errors)
                print("Chrome EN: both tutorial rules, 12 independently read prompts at 100/100, and a real timed deadline passed.")

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                press(narrow, "Chơi Xung đột màu sắc")
                enable_switch(narrow, "Gợi ý bằng hình")
                press(narrow, "Thử hai ví dụ")
                heading = narrow.get_by_role("heading", name="Chọn màu mực")
                capture(narrow, heading, "web-color-conflict-shape-vi-dark", evidence)
                press(narrow, "Đỏ")
                expect(narrow.get_by_text("Chính xác", exact=True)).to_be_visible()
                assert not external and not errors, (external, errors)
                print("Chrome narrow dark VI: switched on shape cues and answered the localized example correctly.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.example.cognivia"
    dump = "/data/local/tmp/cognivia-color-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return list(ElementTree.fromstring(adb("shell", "cat", dump)).iter("node"))

    def snapshot():
        return "\n".join(node.get("content-desc") or node.get("text") or "" for node in nodes())

    def tap(label, scroll=False):
        for _ in range(4 if scroll else 1):
            for node in nodes():
                if label in (node.get("content-desc"), node.get("text")):
                    x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
                    adb("shell", "input", "tap", str((x1+x2)//2), str((y1+y2)//2))
                    return
            if scroll:
                adb("shell", "input", "swipe", "510", "1780", "510", "1050", "300")
        raise AssertionError(f"Control unavailable: {label}")

    def capture_android(name):
        (evidence / f"{name}.png").write_bytes(adb("exec-out", "screencap", "-p"))

    adb("shell", "am", "force-stop", package)
    adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
    tap("Play Color Conflict", scroll=True)
    tap("Start game")
    for index in range(12):
        rendered = snapshot()
        assert f"Card {index+1} of 12" in rendered, rendered
        if index == 0:
            capture_android("android-color-conflict-active")
            tap("Pause")
            assert STIMULUS.search(snapshot()) is None
            tap("Resume")
            assert STIMULUS.search(snapshot()).group() == STIMULUS.search(rendered).group()
        tap(answer(rendered), scroll=True)
        tap("See results" if index == 11 else "Next card", scroll=True)
    assert "In-app score: 100/100" in snapshot()
    capture_android("android-color-conflict-result")
    print("Android emulator: paused and restored the original visible prompt, then answered all 12 cards independently at 100/100.")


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

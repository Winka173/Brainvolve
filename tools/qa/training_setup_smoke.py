"""Verify optional first-run setup, durable choices and a real free game in Chrome."""

import argparse
import functools
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from pattern_matrix_smoke import OPTION, answer, displayed_clues, displayed_options
from primary_navigation_smoke import selected, tab
from settings_smoke import click
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


def reveal(page, control):
    viewport = page.viewport_size
    page.mouse.move(viewport["width"] / 2, viewport["height"] / 2)
    for _ in range(4):
        if control.count():
            return
        page.mouse.wheel(0, viewport["height"] * 0.65)
        page.evaluate("new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)))")
    expect(control).to_be_visible()


def choose(page, label):
    choice = page.get_by_role("checkbox", name=label, exact=True)
    reveal(page, choice)
    click(page, choice)
    expect(choice).to_be_checked()


def snapshot(page, target, name, evidence):
    page.mouse.move(0, 0)
    page.wait_for_timeout(300)
    capture(page, target, name, evidence)


def run(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/"
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US"
                )
                expect(button(page, "Play Memory Grid")).to_be_enabled()
                press(page, "Training setup")
                choose(page, "Logic")
                choose(page, "3 minutes")
                suggestion = button(page, "Play Pattern Matrix")
                reveal(page, suggestion)
                snapshot(page, suggestion, "web-training-setup-en", evidence)
                press(page, "Play Pattern Matrix")
                expect(page.get_by_role("heading", name="Pattern Matrix", exact=True)).to_be_visible()
                press(page, "Start matrices")
                expect(page.get_by_role("button", name=OPTION)).to_have_count(4)
                labels = page.locator("body").aria_snapshot().splitlines()
                letter = answer(displayed_clues(labels), displayed_options(labels), advanced=False)
                control = page.get_by_role("button", name=re.compile(rf"^Option {letter}:"))
                press(page, OPTION.search(control.aria_snapshot()).group())
                expect(button(page, "Next round")).to_be_enabled()
                press(page, "Back")
                reveal(page, button(page, "Finish setup"))
                press(page, "Finish setup")
                selected(page, "Home")
                expect(button(page, "Training setup")).to_have_count(0)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                expect(button(page, "Language")).to_be_enabled()
                expect(button(page, "Training setup")).to_have_count(0)
                click(page, tab(page, "Train"))
                selected(page, "Train")
                card = page.get_by_role("banner", name=re.compile(r"^Suggested free game"))
                expect(card).to_have_accessible_name(re.compile(r"Aim for 3 minutes per session\."))
                click(page, card.get_by_role("button", name="Play Pattern Matrix", exact=True))
                expect(button(page, "Resume")).to_be_enabled()
                press(page, "Back")

                click(page, tab(page, "Home"))
                press(page, "Settings")
                reveal(page, button(page, "Training setup"))
                press(page, "Training setup")
                expect(page.get_by_role("checkbox", name="Logic", exact=True)).to_be_checked()
                choose(page, "6 minutes")
                expect(button(page, "Play Logic Grid")).to_be_enabled()
                assert not external and not errors, (external, errors)
                print("Chrome: solved a free matrix from the three-minute Logic recommendation, retained choices through reload, and edited the recommendation from Settings.")

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                press(narrow, "Thiết lập luyện tập")
                slide = narrow.get_by_role("heading", name="Thiết lập luyện tập", exact=True)
                snapshot(narrow, slide, "web-training-setup-vi-dark", evidence)
                skip = button(narrow, "Bỏ qua thiết lập")
                reveal(narrow, skip)
                press(narrow, "Bỏ qua thiết lập")
                selected(narrow, "Trang chủ")
                expect(button(narrow, "Chơi Ô nhớ vị trí")).to_be_enabled()
                expect(button(narrow, "Thiết lập luyện tập")).to_have_count(0)
                narrow.reload(wait_until="domcontentloaded")
                enable_semantics(narrow)
                expect(button(narrow, "Ngôn ngữ")).to_be_enabled()
                expect(button(narrow, "Thiết lập luyện tập")).to_have_count(0)
                assert not external and not errors, (external, errors)
                print("Chrome: narrow dark Vietnamese setup could be skipped without editing any choices. Free play remained available after reload.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.example.cognivia"
    dump = "/data/local/tmp/cognivia-training-setup-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return [(node.get("content-desc") or node.get("text") or "", node)
                for node in ElementTree.fromstring(adb("shell", "cat", dump)).iter("node")]

    def tap(label, scroll=False):
        for _ in range(5):
            found = next((node for text, node in nodes() if text.split("\n")[0] == label), None)
            if found is not None:
                x1, y1, x2, y2 = map(int, re.findall(r"\d+", found.get("bounds")))
                adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))
                return
            if scroll:
                adb("shell", "input", "swipe", "480", "1760", "480", "830", "350")
        raise AssertionError(f"Missing Android control {label!r}.")

    def relaunch():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")

    relaunch()
    if not any(text == "Training setup" for text, _ in nodes()):
        tap("Settings")
    tap("Training setup", scroll=True)
    tap("Logic", scroll=True)
    tap("3 minutes", scroll=True)
    tap("Accessibility preferences, Collapsed", scroll=True)
    for _ in range(5):
        if any(text == "Text size" for text, _ in nodes()):
            break
    else:
        raise AssertionError("The accessibility controls never expanded.")
    (evidence / "android-training-setup.png").write_bytes(adb("exec-out", "screencap", "-p"))
    tap("Finish setup", scroll=True)
    relaunch()
    assert all(text != "Training setup" for text, _ in nodes()), "Setup reappeared after saving."
    tap("Train")
    for _ in range(5):
        content = "\n".join(text for text, _ in nodes())
        if "Aim for 3 minutes per session." in content and "Play Pattern Matrix" in content:
            print("Android emulator: durable Logic and three-minute choices reopened the real Pattern Matrix suggestion after force-stop.")
            return
    raise AssertionError("Native Train did not recover saved onboarding preferences.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--evidence", default="build/audit-evidence")
    parser.add_argument("--emulator")
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, evidence)
    else:
        run(Path(args.build).resolve(), evidence)


if __name__ == "__main__":
    main()

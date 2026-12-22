"""Change real application preferences and verify them after restart."""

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


def click(page, target):
    expect(target).to_be_enabled()
    target.scroll_into_view_if_needed()
    box = target.bounding_box()
    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 500, "height": 920}, locale="en-US"
                )
                press(page, "Settings")

                def choice(label):
                    return page.get_by_role("checkbox", name=label, exact=True)

                click(page, choice("Tiếng Việt"))
                expect(page.get_by_role("heading", name="Cài đặt", exact=True)).to_be_visible()
                for label in ("Tối", "Lớn"):
                    option = choice(label)
                    click(page, option)
                    expect(option).to_be_checked()
                contrast = page.get_by_role("switch", name=re.compile(r"^Độ tương phản cao"))
                click(page, contrast)
                expect(contrast).to_be_checked()
                motion = page.get_by_role("switch", name=re.compile(r"^Giảm chuyển động"))
                click(page, motion)
                expect(motion).to_be_checked()
                expect(contrast).to_be_checked()
                expect(motion).to_be_enabled()
                capture(page, motion, "web-settings-configured-vi-dark", evidence)

                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Cài đặt")
                for label in ("Tiếng Việt", "Tối", "Lớn"):
                    expect(choice(label)).to_be_checked()
                expect(motion).to_be_checked()
                capture(page, motion, "web-settings-recovery-vi-dark", evidence)
                expect(contrast).to_be_checked()
                contrast.scroll_into_view_if_needed()
                page.mouse.move(0, 0)
                capture(page, contrast, "web-settings-contrast-vi-dark", evidence)
                press(page, "Sao lưu tiến độ")
                assert not external and not errors, (external, errors)
                print("Chrome: restored Vietnamese, dark theme, large text, high contrast and reduced motion after reload on an English light device.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-settings-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return [(row.get("content-desc") or row.get("text") or "", row)
                for row in ElementTree.fromstring(adb("shell", "cat", dump)).iter("node")]

    def click(node):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    def find(label, *, prefix=False, scroll=False, index=0):
        for _ in range(6 if scroll else 1):
            seen = [row for text, row in nodes() if (text.startswith(label) if prefix else text == label)]
            if len(seen) > index:
                return seen[index]
            if scroll:
                adb("shell", "input", "swipe", "510", "1790", "510", "1040", "370")
        raise AssertionError(f"Native setting unavailable: {label}")

    def start():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")

    start()
    click(find("Settings"))
    click(find("Tiếng Việt"))
    click(find("Tối"))
    click(find("Lớn", scroll=True))
    contrast_label = "Độ tương phản cao"
    contrast = find(contrast_label, prefix=True, scroll=True)
    if contrast.get("checked") != "true":
        click(contrast)
    motion = find("Giảm chuyển động", prefix=True, scroll=True)
    if motion.get("checked") != "true":
        click(motion)
    assert find("Giảm chuyển động", prefix=True, scroll=True).get("checked") == "true"
    start()
    click(find("Cài đặt"))
    for label in ("Tiếng Việt", "Tối", "Lớn"):
        control = find(label, scroll=True)
        assert control.get("selected") == "true" or control.get("checked") == "true", (label, control.attrib)
    assert find(contrast_label, prefix=True, scroll=True).get("checked") == "true"
    (evidence / "android-settings-contrast-vi-dark.png").write_bytes(adb("exec-out", "screencap", "-p"))
    click(find(contrast_label, prefix=True))
    assert find("Giảm chuyển động", prefix=True, scroll=True).get("checked") == "true"
    (evidence / "android-settings-recovery-vi-dark.png").write_bytes(adb("exec-out", "screencap", "-p"))
    click(find("Giảm chuyển động", prefix=True))
    for _ in range(3):
        adb("shell", "input", "swipe", "510", "550", "510", "1760", "330")
    click(find("Theo thiết bị", index=2, scroll=True))
    click(find("Theo thiết bị", index=1))
    click(find("Theo thiết bị"))
    start()
    find("Settings")
    print("Android emulator: restored all five settings after force-stop and returned the QA profile to device defaults.")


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

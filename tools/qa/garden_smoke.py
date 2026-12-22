"""Exercise actual Mind Garden placement, collision, inventory and restart."""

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

from settings_smoke import click
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


def show(page, name, direction=1):
    target = button(page, name)
    if target.is_visible():
        return target
    size = page.viewport_size
    page.mouse.move(size["width"] / 2, size["height"] * .7)
    for _ in range(8):
        page.mouse.wheel(0, direction * 430)
        if target.is_visible():
            return target
    expect(target).to_be_visible()
    return target


def choose(page, label, direction=1):
    show(page, label, direction)
    press(page, label)


def solve_memory(page):
    choose(page, "Play Memory Grid", -1)
    pace = page.get_by_role("switch", name=re.compile("Self-paced preview"))
    click(page, pace)
    press(page, "Start session")
    for index in range(1, 6):
        expect(page.get_by_text(f"Round {index} of 5", exact=True)).to_be_visible()
        marks = page.get_by_text(re.compile(r"^Row \d, column \d, marked$"))
        expect(marks).to_have_count(3)
        visible = marks.all_text_contents()
        press(page, "Hide marks")
        for mark in visible:
            press(page, mark.removesuffix(", marked"))
        press(page, "Check answer")
        press(page, "See results" if index == 5 else "Next round")
    press(page, "Done")


def backup_round_trip(page, browser, url, evidence):
    press(page, "Back")
    choose(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as downloaded:
        press(page, "Save backup file")
    raw = downloaded.value.path().read_bytes()
    envelope = json.loads(raw)
    assert envelope["version"] in (8, 18)
    assert envelope["sha256"] == hashlib.sha256(envelope["payload"].encode()).hexdigest()
    payload = json.loads(envelope["payload"])
    assert payload["garden"]["skills"] == 1
    assert len(payload["garden"]["layout"]) == 3
    assert len(payload["garden"]["previous"]) == 2

    restored, external, errors = start_page(
        browser, url, viewport={"width": 1160, "height": 1100}, locale="en-US"
    )
    choose(restored, "Progress backup")
    with restored.expect_file_chooser() as chooser:
        press(restored, "Open backup file")
    chooser.value.set_files({
        "name": "brainvolve-progress.json", "mimeType": "application/json", "buffer": raw,
    })
    merge = button(restored, "Merge with local progress")
    expect(merge).to_be_enabled()
    assert "3 placed items" in restored.locator("body").aria_snapshot()
    capture(restored, merge, "web-garden-backup-preview-en", evidence)
    press(restored, "Merge with local progress")
    expect(restored.get_by_text(re.compile("^Imported 1")).first).to_be_visible()
    press(restored, "Back")
    choose(restored, "Mind Garden")
    expect(button(restored, "Row 2, column 2: Flowers")).to_be_enabled()
    capture(restored, button(restored, "Row 2, column 2: Flowers"), "web-garden-backup-restored-en", evidence)
    choose(restored, "Undo last edit")
    expect(button(restored, "Row 2, column 2: Empty plot")).to_be_enabled()
    assert not external and not errors, (external, errors)
    print(f"Chrome: exported a checksummed v{envelope['version']} layout and recovered the earned inventory, three items and undo in a fresh browser profile.")


def chrome(build, evidence, check_backup):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1160, "height": 1100}, locale="en-US"
                )
                choose(page, "Mind Garden")
                expect(button(page, "Flowers")).to_be_disabled()
                press(page, "Back")
                solve_memory(page)
                choose(page, "Mind Garden")
                fern = "Fern · 2 available"
                stones = "Stones · 3 available"
                flowers = "Flowers · 2 available"
                expect(button(page, flowers)).to_be_enabled()
                expect(button(page, "Pond")).to_be_disabled()
                press(page, fern)
                choose(page, "Row 1, column 1: Empty plot")
                choose(page, "Place here")
                expect(button(page, "Row 1, column 1: Fern")).to_be_enabled()
                choose(page, stones, -1)
                choose(page, "Row 1, column 1: Fern")
                show(page, "Place here")
                collision = page.get_by_role(
                    "group", name="Another item uses this space. Choose another plot.", exact=True
                )
                expect(collision).to_be_visible()
                expect(button(page, "Place here")).to_be_disabled()
                choose(page, "Row 1, column 3: Empty plot", -1)
                choose(page, "Place here")
                expect(button(page, "Row 1, column 3: Stones")).to_be_enabled()
                choose(page, flowers, -1)
                choose(page, "Row 2, column 2: Empty plot")
                choose(page, "Place here")
                expect(button(page, "Row 2, column 2: Flowers")).to_be_enabled()
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                choose(page, "Mind Garden")
                for item in ("Row 1, column 1: Fern", "Row 1, column 3: Stones", "Row 2, column 2: Flowers"):
                    expect(button(page, item)).to_be_visible()
                capture(page, button(page, "Row 1, column 1: Fern"), "web-mind-garden-restored-en", evidence)
                if not check_backup:
                    choose(page, "Undo last edit")
                    expect(button(page, "Row 2, column 2: Empty plot")).to_be_visible()
                assert not external and not errors, (external, errors)
                print("Chrome: earned flowers from real completion, placed three items, rejected a collision, and recovered the layout across reload.")
                if check_backup:
                    backup_round_trip(page, browser, url, evidence)
        finally:
            server.shutdown()


def android(serial, evidence, leave_placed):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-garden-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return [(row.get("content-desc") or row.get("text") or "", row)
                for row in ElementTree.fromstring(adb("shell", "cat", dump)).iter("node")]

    def tap(node):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    def seek(label, direction):
        for _ in range(9):
            found = next((row for text, row in nodes() if text == label and row.get("clickable") == "true"), None)
            if found is not None:
                return found
            start, finish = (1740, 960) if direction == 1 else (640, 1720)
            adb("shell", "input", "swipe", "510", str(start), "510", str(finish), "350")
        raise AssertionError(f"Unable to reach native garden control {label}.")

    def restart():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
        tap(seek("Mind Garden", 1))

    restart()
    coordinate = "Row 1, column 1: "
    if any(text == coordinate + "Fern" for text, _ in nodes()):
        tap(seek(coordinate + "Fern", 1))
        tap(seek("Put away", 1))
        seek("Fern · 2 available", -1)
    tap(seek("Fern · 2 available", -1))
    tap(seek(coordinate + "Empty plot", 1))
    tap(seek("Place here", 1))
    restart()
    seek(coordinate + "Fern", 1)
    (evidence / "android-mind-garden-restored.png").write_bytes(adb("exec-out", "screencap", "-p"))
    if leave_placed:
        print("Android emulator: restored the fern after force-stop and retained it for the export check.")
    else:
        tap(seek("Undo last edit", 1))
        seek(coordinate + "Empty plot", -1)
        print("Android emulator: placed a fern through real controls, restored the plot after force-stop and applied durable undo.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", default="build/audit-evidence")
    parser.add_argument("--backup", action="store_true", help="Exercise v5 round-trip in Chrome, or retain the Android test plot for export.")
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, evidence, args.backup)
    else:
        chrome(Path(args.build).resolve(), evidence, args.backup)


if __name__ == "__main__":
    main()

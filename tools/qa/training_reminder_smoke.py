"""Exercise real training reminder UI and Android system delivery."""

import argparse
import functools
import re
import subprocess
import threading
import time
from datetime import datetime, timedelta
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from training_setup_smoke import reveal, snapshot
from web_smoke import QuietHandler, button, press, start_page

PACKAGE = "com.apps.winka.brainvolve"
PERMISSION = "android.permission.POST_NOTIFICATIONS"
MESSAGE = "Ready for a short training session?"


def web(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/"
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome")
                page, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824}, locale="en-US",
                )
                expect(button(page, "Play Memory Grid")).to_be_enabled()
                press(page, "Training setup")
                reminder = button(page, "Training reminders")
                reveal(page, reminder)
                press(page, "Training reminders")
                unsupported = page.get_by_text(
                    "Daily notifications are unavailable on this platform.", exact=True,
                )
                expect(unsupported).to_be_visible()
                expect(button(page, "Set daily reminder")).to_have_count(0)
                snapshot(page, unsupported, "web-training-reminder-unavailable", evidence)
                press(page, "Back")
                press(page, "Skip setup")
                press(page, "Settings")
                reveal(page, reminder)
                press(page, "Training reminders")
                expect(unsupported).to_be_visible()
                assert page.evaluate("Notification.permission") == "default"
                assert not external and not errors, (external, errors)
                print("Chrome: both entry points render the unsupported state with no permission prompt.")
        finally:
            server.shutdown()


def android(serial, evidence):
    dump = "/data/local/tmp/cognivia-training-reminder-qa.xml"

    def adb(*args):
        return subprocess.run(
            ["adb", "-s", serial, *args], check=True, capture_output=True,
        ).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return list(ElementTree.fromstring(adb("shell", "cat", dump)).iter("node"))

    def label(node):
        return node.get("content-desc") or node.get("text") or ""

    def tap_node(node):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    def find(prefix, scroll=False, resource=False):
        for _ in range(4):
            node = next(
                (node for node in nodes() if (
                    (node.get("resource-id") or "").rsplit("/", 1)[-1] if resource
                    else label(node).split("\n")[0]
                ) == prefix),
                None,
            )
            if node is not None:
                return node
            if scroll:
                adb("shell", "input", "swipe", "480", "1740", "480", "780", "350")
        raise AssertionError(f"Missing Android control {prefix!r}")

    def tap(text, scroll=False):
        tap_node(find(text, scroll))

    def capture_android(name):
        (evidence / f"android-training-reminder-{name}.png").write_bytes(adb("exec-out", "screencap", "-p"))

    def open_reminders():
        adb("shell", "am", "start", "-W", "-n", f"{PACKAGE}/.MainActivity")
        tap("Settings")
        tap("Training reminders", scroll=True)

    def select_time(control, goal):
        tap(control)
        tap("Switch to text input mode")
        wide = not any(label(node) == "AM" for node in nodes())
        hour = goal.hour if wide else (goal.hour % 12 or 12)
        for index, value in enumerate((str(hour), f"{goal.minute:02}")):
            fields = [node for node in nodes() if node.get("class") == "android.widget.EditText"]
            assert len(fields) == 2
            tap_node(fields[index])
            adb("shell", "input", "keyevent", "KEYCODE_MOVE_END", "KEYCODE_DEL", "KEYCODE_DEL")
            adb("shell", "input", "text", value)
        if not wide:
            tap("AM" if goal.hour < 12 else "PM")
        tap("OK")

    def clock():
        return datetime.fromisoformat(adb("shell", "date", "+%Y-%m-%dT%H:%M:%S%z").decode().strip())

    def expect_schedule(goal):
        labels = [label(node) for node in nodes()]
        wanted = f"{goal.hour % 12 or 12}:{goal.minute:02}" if any(
            "AM" in text or "PM" in text for text in labels if text.startswith("Daily around ")
        ) else f"{goal.hour:02}:{goal.minute:02}"
        assert any(text.startswith("Daily around ") and wanted in text for text in labels), labels

    def alarms():
        dump_text = adb("shell", "dumpsys", "alarm").decode(errors="replace")
        pending = re.split(r"(?m)^\s*(?:\d+ pending alarms|Pending alarm batches):", dump_text, maxsplit=1)
        assert len(pending) == 2, "Could not isolate the pending alarm list"
        return [
            line.strip() for line in pending[1].split("Past-due non-wakeup alarms:", 1)[0].splitlines()
            if f"tag=*walarm*:{PACKAGE}.TRAINING_REMINDER" in line
        ]

    original_permission = adb("shell", "dumpsys", "package", PACKAGE).decode()
    initial = next(line for line in original_permission.splitlines() if f"{PERMISSION}: granted=" in line)
    assert "granted=false" in initial and "USER_SET" not in initial, (
        "Run with an unused notification permission on a dedicated QA emulator.", initial
    )
    adb("shell", "am", "force-stop", PACKAGE)
    open_reminders()
    find("Reminders are off.")
    assert not alarms()
    tap("Set daily reminder")
    tap("Cancel")
    assert not alarms()
    tap("Set daily reminder")
    tap("OK")
    tap_node(find("permission_deny_button", resource=True))
    find("Open notification settings")
    assert not alarms()
    capture_android("permission-denied")
    print("Android: opening and canceling stayed opt-in. Native denial left no alarm.", flush=True)

    goal = clock() + timedelta(minutes=7)
    select_time("Set daily reminder", goal)
    tap_node(find("permission_allow_button", resource=True))
    expect_schedule(goal)
    assert len(alarms()) == 1, alarms()
    adb("shell", "am", "force-stop", PACKAGE)
    open_reminders()
    expect_schedule(goal)
    assert len(alarms()) == 1, alarms()

    next_goal = clock() + timedelta(minutes=2)
    select_time("Change reminder time", next_goal)
    expect_schedule(next_goal)
    assert len(alarms()) == 1, alarms()
    capture_android("scheduled")
    print(f"Android: restored {goal:%H:%M} after force-stop and replaced it with one {next_goal:%H:%M} alarm.", flush=True)

    original_airplane = adb("shell", "settings", "get", "global", "airplane_mode_on").strip() == b"1"
    original_wifi = adb("shell", "cmd", "wifi", "status").startswith(b"Wifi is enabled")
    try:
        if not original_airplane:
            adb("shell", "cmd", "connectivity", "airplane-mode", "enable")
        if original_wifi:
            adb("shell", "svc", "wifi", "disable")
        adb("shell", "input", "keyevent", "KEYCODE_HOME")
        deadline = time.monotonic() + 240
        while time.monotonic() < deadline:
            network = adb("shell", "dumpsys", "connectivity").decode(errors="replace")
            if "Active default network: none" not in network:
                time.sleep(2)
                continue
            notification = adb("shell", "dumpsys", "notification", "--noredact").decode(errors="replace")
            active = notification.split("Notification List:", 1)[-1].split("Lights List:", 1)[0]
            if f"pkg={PACKAGE} " in active and MESSAGE in active:
                break
            time.sleep(4)
        else:
            raise AssertionError("Android did not post the real notification in the observation window.")

        adb("shell", "cmd", "statusbar", "expand-notifications")
        find(MESSAGE)
        capture_android("system-delivery")
        assert len(alarms()) == 1, alarms()
        print("Android: the notification appeared in the system shade offline with the app backgrounded. One next-day alarm remained.", flush=True)
        tap(MESSAGE)
        find("Change reminder time")
        tap("Turn off reminders")
        find("Reminders are off.")
        assert not alarms()
        print("Android: notification tap returned to Cognivia. Turning off removed the pending alarm.", flush=True)
    finally:
        if not original_airplane:
            adb("shell", "cmd", "connectivity", "airplane-mode", "disable")
        if original_wifi:
            adb("shell", "svc", "wifi", "enable")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=Path("build/web"))
    parser.add_argument("--evidence", type=Path, default=Path("build/audit-evidence"))
    parser.add_argument("--emulator")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            parser.error("Choose a dedicated Android emulator serial.")
        android(args.emulator, args.evidence.resolve())
    else:
        web(args.build.resolve(), args.evidence.resolve())


if __name__ == "__main__":
    main()

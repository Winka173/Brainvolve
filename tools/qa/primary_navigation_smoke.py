"""Verify real primary tabs, keyboard access, and localized navigation in Chrome."""

import argparse
import functools
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from daily_training_smoke import solve_round
from settings_smoke import click
from web_smoke import QuietHandler, button, capture, focus_with_tab, press, start_page


def tab(page, label):
    return page.get_by_role("tab", name=re.compile(rf"^{re.escape(label)}(?:\s|$)"))


def selected(page, label):
    expect(tab(page, label)).to_have_attribute("aria-selected", "true")


def activity_summary(page, local_date_note):
    return page.get_by_role("group", name=re.compile(rf"^{re.escape(local_date_note)}"))


def run(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/"
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1280, "height": 860}, locale="en-US",
                )
                for name in ("Home", "Train", "Games", "Insights", "Journey"):
                    expect(tab(page, name)).to_be_visible()
                selected(page, "Home")
                focus_with_tab(page, tab(page, "Train"))
                page.keyboard.press("Enter")
                selected(page, "Train")
                expect(page.get_by_role("heading", name="Daily Training", exact=True)).to_be_visible()
                click(page, tab(page, "Insights"))
                press(page, "Training activity")
                activity = activity_summary(page, "Dates use your current time zone.")
                expect(activity).to_have_accessible_name(re.compile(r"No sessions were completed in this period\."))
                press(page, "Back")
                click(page, tab(page, "Games"))
                selected(page, "Games")
                memory = page.get_by_role("button", name=re.compile(r"^Memory Grid\b"))
                click(page, memory)
                expect(page.get_by_role("tablist")).to_have_count(0)
                click(page, page.get_by_role("switch", name=re.compile("Self-paced preview")))
                press(page, "Start session")
                for number in range(1, 6):
                    solve_round(page, number)
                expect(page.get_by_text("500 / 500", exact=True)).to_be_visible()
                press(page, "Done")
                selected(page, "Games")
                click(page, tab(page, "Insights"))
                selected(page, "Insights")
                record = page.get_by_role("heading", name=re.compile(r"^Memory Grid.*500 \/ 500", re.S))
                expect(record).to_be_visible()
                page.mouse.move(0, 0)
                page.wait_for_timeout(250)
                capture(page, record, "web-primary-navigation-insights-en", evidence)
                press(page, "Training activity")
                total = "- text: /1 session in this period 1 active day Active time .*Measured in 1 of 1 completed session\\./"
                expect(activity).to_match_aria_snapshot(total)
                expect(page.get_by_text(re.compile(r"\b1 completed session$")).first).to_be_visible()
                page.context.set_offline(True)
                try:
                    month = page.get_by_role("checkbox", name="Last 30 days")
                    click(page, month)
                    expect(month).to_be_checked()
                    expect(activity).to_match_aria_snapshot(total)
                    year = page.get_by_role("checkbox", name="Last 365 days")
                    click(page, year)
                    expect(year).to_be_checked()
                    expect(activity).to_match_aria_snapshot(total)
                    page.mouse.move(0, 0)
                    page.wait_for_timeout(300)
                    capture(page, year, "web-training-activity-en", evidence)
                finally:
                    page.context.set_offline(False)
                press(page, "Back")
                click(page, tab(page, "Journey"))
                selected(page, "Journey")
                expect(page.get_by_role("group", name=re.compile(r"^10 XP earned\b"))).to_be_visible()
                click(page, tab(page, "Home"))
                selected(page, "Home")
                expect(button(page, "Play Memory Grid")).to_be_enabled()
                assert not external and not errors, (external, errors)
                print("Chrome: keyboard reached Train, Games launched a real 500/500 session, and Insights and Journey reflected the same completion. Training activity went from empty to one completed day and refreshed two windows offline.")

                mobile, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824}, locale="vi-VN", color_scheme="dark",
                )
                for name in ("Trang chủ", "Luyện tập", "Trò chơi", "Thống kê", "Hành trình"):
                    expect(tab(mobile, name)).to_be_visible()
                click(mobile, tab(mobile, "Luyện tập"))
                selected(mobile, "Luyện tập")
                progress = mobile.get_by_text(re.compile("Đã hoàn thành 0.*Đã bỏ qua 0")).first
                expect(progress).to_be_visible()
                mobile.mouse.move(0, 0)
                mobile.wait_for_timeout(250)
                capture(mobile, progress, "web-primary-navigation-train-vi-dark", evidence)
                click(mobile, tab(mobile, "Thống kê"))
                press(mobile, "Hoạt động luyện tập")
                empty = activity_summary(mobile, "Ngày tính theo múi giờ hiện tại.")
                expect(empty).to_have_accessible_name(re.compile(r"Chưa có lượt chơi nào hoàn thành trong khoảng thời gian này\."))
                mobile.mouse.move(0, 0)
                mobile.wait_for_timeout(300)
                capture(mobile, empty, "web-training-activity-empty-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print("Chrome: five named tabs and the actual Daily Training page worked in the narrow Vietnamese theme.")
        finally:
            server.shutdown()


def android(serial, evidence, require_active_time=False):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-activity-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return [(row.get("content-desc") or row.get("text") or "", row)
                for row in ElementTree.fromstring(adb("shell", "cat", dump)).iter("node")]

    def tap(label):
        for _ in range(5):
            node = next((row for text, row in nodes() if text.split("\n")[0] == label), None)
            if node is not None:
                x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
                adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))
                return
        raise AssertionError(f"Missing Android control {label!r}.")

    def reopen_activity():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
        tap("Insights")
        tap("Training activity")

    def summary():
        for _ in range(5):
            text = "\n".join(text for text, _ in nodes())
            total = re.search(r"(\d+) sessions? in this period", text)
            active = re.search(r"(\d+) active days?", text)
            if total and active and re.search(r"[1-9]\d* completed sessions?", text):
                result = (int(total[1]), int(active[1]))
                assert result[0] >= result[1] >= 1, text
                if require_active_time:
                    duration = re.search(r"Active time · (\d+) min (\d+) sec", text)
                    coverage = re.search(r"Measured in (\d+) of (\d+) completed sessions?", text)
                    assert duration and coverage, text
                    assert 0 < int(coverage[1]) <= int(coverage[2]) == result[0]
                    return (*result, *(int(part) for part in duration.groups()), int(coverage[1]))
                return result
        raise AssertionError(f"Missing saved completions. Complete a real Android session first. {text}")

    reopen_activity()
    week = summary()
    tap("Last 30 days")
    month = summary()
    tap("Last 365 days")
    year = summary()
    assert week[0] <= month[0] <= year[0] and week[1] <= month[1] <= year[1], (week, month, year)
    filename = "android-training-time.png" if require_active_time else "android-training-activity.png"
    (evidence / filename).write_bytes(adb("exec-out", "screencap", "-p"))
    reopen_activity()
    assert summary() == week
    print(f"Android emulator: training activity reopened {week[0]} saved completions on {week[1]} active day(s) after force-stop.")
    if require_active_time:
        print(f"Android emulator: Insights restored {week[2]} min {week[3]} sec measured in {week[4]} of {week[0]} completions.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--evidence", default="build/audit-evidence")
    parser.add_argument("--emulator")
    parser.add_argument("--require-active-time", action="store_true")
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, evidence, args.require_active_time)
    else:
        run(Path(args.build).resolve(), evidence)


if __name__ == "__main__":
    main()

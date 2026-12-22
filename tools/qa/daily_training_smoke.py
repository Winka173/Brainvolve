"""Finish a real Daily Training activity after the browser origin goes offline."""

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

from game_library_smoke import GAME_TITLES
from web_smoke import (
    QuietHandler, button, capture, enable_semantics, observe_errors, press, resume_round, start_page,
)


def activities(page, action):
    controls = page.get_by_role("button", name=re.compile(rf"^{action} "))
    return [
        title
        for control in controls.all()
        for title in GAME_TITLES
        if f'"{action} {title}"' in control.aria_snapshot()
    ]


def solve_round(page, number):
    expect(page.get_by_text(f"Round {number} of 5", exact=True)).to_be_visible()
    marks = page.get_by_text(re.compile(r"^Row \d, column \d, marked$"))
    expect(marks).to_have_count(3)
    targets = marks.all_text_contents()
    press(page, "Hide marks")
    for target in targets:
        press(page, target.removesuffix(", marked"))
    press(page, "Check answer")
    expect(page.get_by_role("heading", name="All marks found", exact=True)).to_be_visible()
    press(page, "See results" if number == 5 else "Next round")


def transfer_progression(page, browser, handler, evidence):
    press(page, "Back")
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as download:
        press(page, "Save backup file")
    raw = download.value.path().read_bytes()
    archive = json.loads(raw)
    assert archive["version"] in (8, 18)
    payload = json.loads(archive["payload"])
    measured, = [entry for entry in payload["sessions"] if entry["game"] == "MEM01"]
    assert measured["completedMs"] is not None and measured["activeMs"] > 0
    assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
    reward, = payload["progression"]["rewards"]
    completed, = [entry for entry in payload["progression"]["activities"] if entry["state"] == "completed"]
    assert reward["game"] == completed["game"] == "MEM01" and reward["points"] == 10
    assert reward["id"] == completed["sessionId"]

    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            restored, external, errors = start_page(
                browser, f"http://127.0.0.1:{server.server_port}/",
                viewport={"width": 1100, "height": 860}, locale="en-US",
            )
            press(restored, "Progress backup")
            with restored.expect_file_chooser() as picker:
                press(restored, "Open backup file")
            picker.value.set_files({"name": "brainvolve-progress.json", "mimeType": "application/json", "buffer": raw})
            preview = restored.get_by_text(re.compile("Daily plans 1.*Journey records 1")).first
            expect(preview).to_be_visible()
            capture(restored, preview, "web-progression-backup-preview-en", evidence)
            press(restored, "Merge with local progress")
            expect(restored.get_by_text(re.compile("Imported 1.*Updated 0")).first).to_be_visible()
            press(restored, "Back")
            press(restored, "Daily Training")
            summary = restored.get_by_text(re.compile("1 completed.*2 skipped")).first
            expect(summary).to_be_visible()
            restored.wait_for_timeout(400)
            capture(restored, summary, "web-progression-backup-restored-en", evidence)
            press(restored, "Back")
            press(restored, "Journey")
            restored_xp = restored.get_by_role("group", name=re.compile(r"^10 XP earned\b"))
            expect(restored_xp).to_be_visible()
            assert not external and not errors, (external, errors)
            print("Chrome: exported the real daily plan and 10 XP from offline, then restored both in a fresh profile.")
        finally:
            server.shutdown()


def run(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/"
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                vietnamese, requests, failures = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                press(vietnamese, "Luyện tập hằng ngày")
                progress = vietnamese.get_by_text(re.compile("Đã hoàn thành 0.*Đã bỏ qua 0")).first
                expect(progress).to_be_visible()
                vietnamese.wait_for_timeout(400)
                capture(vietnamese, progress, "web-daily-training-vi-dark", evidence)
                assert not requests and not failures, (requests, failures)
                vietnamese.context.close()

                context = browser.new_context(viewport={"width": 1100, "height": 860}, locale="en-US")
                errors, external = [], []

                def open_plan():
                    page = context.new_page()
                    observe_errors(page, errors)
                    page.on("request", lambda request: external.append(request.url)
                            if request.url.startswith(("http:", "https:")) and not request.url.startswith(url) else None)
                    response = page.goto(url, wait_until="domcontentloaded")
                    if server.socket.fileno() < 0:
                        assert response and response.from_service_worker
                    enable_semantics(page)
                    press(page, "Daily Training")
                    expect(page.get_by_role("heading", name="Daily Training", exact=True)).to_be_visible()
                    return page

                page = open_plan()
                page.wait_for_function("navigator.serviceWorker.controller?.scriptURL.endsWith('/offline-worker.js')", timeout=20000)
                expect(page.get_by_role("button", name=re.compile(r"^Replace "))).to_have_count(3)
                original = activities(page, "Replace")
                candidate = next(title for title in original if title != "Memory Grid")
                for _ in range(9):
                    current = activities(page, "Replace")
                    press(page, "Replace " + candidate)
                    expect(button(page, "Replace " + candidate)).to_have_count(0)
                    replacement, = set(activities(page, "Replace")) - set(current)
                    if "Memory Grid" in activities(page, "Replace"):
                        break
                    candidate = replacement
                else:
                    raise AssertionError("Couldn't use the replacement menu to reach Memory Grid.")

                press(page, "Play Memory Grid")
                resume_round(page, 1)
                solve_round(page, 1)
                expect(page.get_by_text("Round 2 of 5", exact=True)).to_be_visible()
                marks = page.get_by_text(re.compile(r"^Row \d, column \d, marked$"))
                expect(marks).to_have_count(3)
                saved = set(marks.all_text_contents())

                server.shutdown()
                server.server_close()
                context.set_offline(True)
                page.close()
                page = open_plan()
                expect(button(page, "Resume Memory Grid")).to_be_enabled()
                page.wait_for_timeout(400)
                capture(page, button(page, "Resume Memory Grid"), "web-daily-training-resumed-en", evidence)
                press(page, "Resume Memory Grid")
                resume_round(page, 2)
                marks = page.get_by_text(re.compile(r"^Row \d, column \d, marked$"))
                expect(marks).to_have_count(3)
                assert saved == set(marks.all_text_contents())
                for number in range(2, 6):
                    solve_round(page, number)
                expect(page.get_by_text("500 / 500", exact=True)).to_be_visible()
                press(page, "Done")
                expect(page.get_by_text(re.compile("1 completed.*0 skipped")).first).to_be_visible()
                for count, title in enumerate(activities(page, "Skip"), 1):
                    press(page, "Skip " + title)
                    expect(page.get_by_text(re.compile(rf"1 completed.*{count} skipped")).first).to_be_visible()
                page.close()
                page = open_plan()
                summary = page.get_by_text(re.compile("1 completed.*2 skipped")).first
                expect(summary).to_be_visible()
                page.wait_for_timeout(400)
                capture(page, summary, "web-daily-training-complete-en", evidence)
                assert not external and all(error == "An unknown error occurred when fetching the script." for error in errors), (external, errors)
                print("Chrome: replaced a plan activity, cold-relaunched offline, resumed the same Memory Grid, scored 500/500, skipped two activities and reopened the final summary.")
                transfer_progression(page, browser, handler, evidence)
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-daily-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def controls():
        adb("shell", "uiautomator", "dump", dump)
        return {
            label: node for node in ElementTree.fromstring(adb("shell", "cat", dump)).iter("node")
            if node.get("package") == package and (label := node.get("content-desc") or node.get("text"))
        }

    def tap(label, nodes=None):
        if nodes is None:
            nodes = controls()
        assert label in nodes, (label, list(nodes))
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", nodes[label].get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    def launch_plan():
        adb("shell", "am", "force-stop", package)
        launch = adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity").decode()
        assert "LaunchState: COLD" in launch, launch
        tap("Daily Training")
        return controls()

    def solve(number, expected=None):
        preview = controls()
        targets = {label for label in preview if label.endswith(", marked")}
        assert len(targets) == 3 and f"Round {number} of 5" in preview, list(preview)
        if expected is not None:
            assert targets == expected, (targets, expected)
        tap("Hide marks", preview)
        recall = controls()
        for target in sorted(targets):
            tap(target.removesuffix(", marked"), recall)
        tap("Check answer", recall)
        grade = controls()
        assert "3/3 found · 0 extra" in grade, list(grade)
        tap("See results" if number == 5 else "Next round", grade)

    plan = launch_plan()
    for _ in range(9):
        if "Play Memory Grid" in plan or "Resume Memory Grid" in plan:
            break
        alternative = next(label for label in plan if label.startswith("Replace "))
        tap(alternative, plan)
        plan = controls()
    else:
        raise AssertionError("No eligible Memory Grid daily activity.")
    tap("Play Memory Grid" if "Play Memory Grid" in plan else "Resume Memory Grid", plan)
    tap("Resume")
    solve(1)
    next_board = {label for label in controls() if label.endswith(", marked")}
    assert len(next_board) == 3, next_board
    reopened = launch_plan()
    assert "Resume Memory Grid" in reopened, list(reopened)
    (evidence / "android-daily-training-resumed.png").write_bytes(adb("exec-out", "screencap", "-p"))
    tap("Resume Memory Grid", reopened)
    tap("Resume")
    for number in range(2, 6):
        solve(number, next_board if number == 2 else None)
    result = controls()
    assert any("500 / 500" in label for label in result), list(result)
    tap("Done", result)
    restored = controls()
    assert any("1 completed" in label for label in restored), list(restored)
    print("Android emulator: resumed the exact second daily board after force-stop, completed 500/500 and updated the plan.")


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

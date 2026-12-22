"""Play Memory Grid, measure visible practice, and restore the result in Chrome."""

import argparse
import functools
import hashlib
import json
import re
import threading
import time
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from daily_training_smoke import solve_round
from history_smoke import verify_files
from primary_navigation_smoke import tab
from settings_smoke import click
from training_setup_smoke import reveal, snapshot
from web_smoke import QuietHandler, button, enable_semantics, press, resume_round, start_page

MARK = re.compile(r"^Row \d, column \d, marked$")


def read_completed_backup(page, game_id, version):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    archive = json.loads(saved.value.path().read_bytes())
    payload = archive["payload"]
    assert archive["version"] in (version, 18)
    assert archive["sha256"] == hashlib.sha256(payload.encode()).hexdigest()
    row, = json.loads(payload)["sessions"]
    assert row["game"] == game_id and row["completedMs"] is not None
    return row


def verify_offline_activity(page, active_ms, capture_name, evidence):
    press(page, "Back")
    click(page, tab(page, "Insights"))
    press(page, "Training activity")
    page.context.set_offline(True)
    year = page.get_by_role("checkbox", name="Last 365 days")
    click(page, year)
    expect(year).to_be_checked()
    minutes, seconds = divmod(active_ms // 1000, 60)
    summary = f"- text: /Active time · {minutes} min {seconds} sec Measured in 1 of 1 completed session\\./"
    expect(page.locator("body")).to_match_aria_snapshot(summary)
    snapshot(page, year, capture_name, evidence)


def run(build, evidence, backup_output=None):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/"
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome")
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1280, "height": 900}, locale="en-US",
                )
                press(page, "Play Memory Grid")
                click(page, page.get_by_role("switch", name=re.compile("Self-paced preview")))
                started = time.monotonic()
                press(page, "Start session")
                marks = page.get_by_text(MARK)
                expect(marks).to_have_count(3)
                first = sorted(marks.all_text_contents())
                page.wait_for_timeout(1500)
                press(page, "Pause")
                expect(button(page, "Resume")).to_be_enabled()
                page.wait_for_timeout(6500)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Play Memory Grid")
                resume_round(page, 1)
                expect(marks).to_have_count(3)
                assert sorted(marks.all_text_contents()) == first
                for round_number in range(1, 6):
                    solve_round(page, round_number)
                expect(page.get_by_text("500 / 500", exact=True)).to_be_visible()
                wall_ms = round((time.monotonic() - started) * 1000)
                press(page, "Done")

                reveal(page, button(page, "Progress backup"))
                press(page, "Progress backup")
                press(page, "Prepare backup file")
                with page.expect_download() as download:
                    press(page, "Save backup file")
                raw = download.value.path().read_bytes()
                archive = json.loads(raw)
                assert archive["version"] in (8, 18)
                assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
                memory, = json.loads(archive["payload"])["sessions"]
                assert memory["game"] == "MEM01" and memory["completedMs"] is not None
                measured_ms = memory["activeMs"]
                assert 1500 <= measured_ms <= wall_ms - 6000, (measured_ms, wall_ms)
                minutes, seconds = divmod(measured_ms // 1000, 60)

                press(page, "Back")
                reveal(page, button(page, "Session history"))
                press(page, "Session history")
                press(page, "Export history")
                files = {}
                for extension in ("csv", "json"):
                    with page.expect_download() as download:
                        press(page, f"Save {extension.upper()}")
                    files[extension] = download.value.path().read_bytes()
                exported, = verify_files(files["csv"], files["json"], None)
                assert exported["session_id"] == memory["id"] and exported["active_ms"] == measured_ms
                press(page, "Back")
                press(page, "Back")
                click(page, tab(page, "Insights"))
                press(page, "Training activity")
                active = f"- text: /Active time · {minutes} min {seconds} sec Measured in 1 of 1 completed session\\./"
                expect(page.locator("body")).to_match_aria_snapshot(active)
                page.context.set_offline(True)
                window = page.get_by_role("checkbox", name="Last 365 days")
                click(page, window)
                expect(window).to_be_checked()
                expect(page.locator("body")).to_match_aria_snapshot(active)
                snapshot(page, window, "web-training-time-en", evidence)
                assert not external and not errors, (external, errors)

                restored, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                backup = button(restored, "Sao lưu tiến độ")
                reveal(restored, backup)
                press(restored, "Sao lưu tiến độ")
                with restored.expect_file_chooser() as chooser:
                    press(restored, "Mở tệp sao lưu")
                chooser.value.set_files({
                    "name": "brainvolve-progress.json", "mimeType": "application/json", "buffer": raw,
                })
                press(restored, "Gộp với tiến độ trên thiết bị")
                expect(restored.get_by_text("Đã nhập 1 · Đã cập nhật 0", exact=True).last).to_be_visible()
                press(restored, "Quay lại")
                click(restored, tab(restored, "Thống kê"))
                press(restored, "Hoạt động luyện tập")
                localized = f"- text: /Thời gian luyện tập · {minutes} phút {seconds} giây Đã đo thời gian ở 1\\/1 lượt hoàn thành\\./"
                expect(restored.locator("body")).to_match_aria_snapshot(localized)
                snapshot(restored, restored.get_by_role("heading", name="Hoạt động luyện tập"), "web-training-time-vi-dark-restored", evidence)
                assert not external and not errors, (external, errors)
                if backup_output is not None:
                    backup_output.write_bytes(raw)
                print(f"Chrome: scored 500/500 on the resumed board, measured {measured_ms} ms across {wall_ms} ms wall time and matched that duration in CSV, JSON, offline Insights and a v8 restore.")
        finally:
            server.shutdown()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=Path("build/web"))
    parser.add_argument("--evidence", type=Path, default=Path("build/audit-evidence"))
    parser.add_argument("--backup-output", type=Path)
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    run(args.build.resolve(), args.evidence.resolve(), args.backup_output)

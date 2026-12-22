"""Verify history shows only actual completed sessions from the local database."""

import argparse
import csv
import functools
import hashlib
import io
import json
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from game_library_smoke import GAME_TITLES
from settings_smoke import click
from training_setup_smoke import reveal, snapshot
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


def verify_files(csv_bytes, json_bytes, game_filter, *, multipart=False):
    document = json.loads(json_bytes)
    assert document["format"] == "cognivia-history" and document["version"] in (1, 2)
    assert document["game_filter"] == game_filter, document
    sessions = document["sessions"]
    table = list(csv.DictReader(io.StringIO(csv_bytes.decode("utf-8"))))
    assert sessions and table == [
        {key: "" if value is None else str(value) for key, value in record.items()}
        for record in sessions
    ]
    if multipart:
        assert document["version"] == 2 and all("active_ms" in row for row in sessions)
    elif document["version"] == 2:
        assert any(row["active_ms"] is not None for row in sessions), sessions
    else:
        assert all("active_ms" not in row for row in sessions), sessions
    for session in sessions:
        assert re.fullmatch(r"[0-9a-f]{32}", session["session_id"]), session
        assert session["completed_at_utc"].endswith("Z"), session
        assert 0 <= session["score"] <= session["maximum"], session
        if session.get("active_ms") is not None:
            assert isinstance(session["active_ms"], int) and 0 <= session["active_ms"] <= 86400000, session
    return sessions


def partitioned_history(page, fixture, evidence):
    archive = json.loads(fixture.read_bytes())
    assert archive["version"] in (8, 18)
    assert hashlib.sha256(archive["payload"].encode()).hexdigest() == archive["sha256"]
    row, = json.loads(archive["payload"])["sessions"]
    assert row["game"] == "MEM01" and row["activeMs"] > 0
    first = [{**row, "id": f"{index:032x}", "activeMs": row["activeMs"] if index % 2 == 0 else None}
             for index in range(1, 10001)]
    extra = {**row, "id": f"{10001:032x}"}
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    for rows in (first, [extra]):
        payload = json.dumps({"games": ["MEM01"], "sessions": rows}, separators=(",", ":"))
        data = json.dumps({"format": "cognivia-progress", "version": 8, "payload": payload,
                           "sha256": hashlib.sha256(payload.encode()).hexdigest()}, separators=(",", ":")).encode()
        with page.expect_file_chooser() as opened:
            press(page, "Open backup file")
        opened.value.set_files({"name": "brainvolve-progress.json", "mimeType": "application/json", "buffer": data})
        merge = button(page, "Merge with local progress")
        expect(merge).to_be_enabled(timeout=45000)
        press(page, "Merge with local progress")
        imported = "10,?000" if len(rows) > 1 else "1"
        expect(page.get_by_text(re.compile(rf"^Imported {imported} · Updated 0$")).last).to_be_visible(timeout=45000)
        expect(button(page, "Prepare backup file")).to_be_enabled()

    press(page, "Back")
    expect(page.get_by_role("heading", name="Progress backup", exact=True)).to_have_count(0)
    reveal(page, button(page, "Session history"))
    press(page, "Session history")
    press(page, "Export history")
    next_button = button(page, "Next part")
    expect(next_button).to_be_visible(timeout=45000)
    expect(next_button).to_be_disabled()
    expect(page.get_by_text("10,000 completed sessions", exact=True)).to_be_visible()
    snapshot(page, next_button, "web-history-part-1", evidence)
    page.context.set_offline(True)

    expected = [extra, *reversed(first)]
    offset = 0
    for number, count in enumerate((10000, 1), 1):
        expect(page.get_by_role("heading", name=f"Part {number}", exact=True)).to_be_visible(timeout=45000)
        files = {}
        for extension in ("csv", "json"):
            with page.expect_download(timeout=20000) as saved:
                press(page, f"Save {extension.upper()}")
            assert saved.value.suggested_filename == f"brainvolve-history-part-{number}.{extension}"
            files[extension] = saved.value.path().read_bytes()
            assert len(files[extension]) <= 4 * 1024 * 1024
        rows = verify_files(files["csv"], files["json"], None, multipart=True)
        assert len(rows) == count
        assert [(r["session_id"], r["score"], r["active_ms"]) for r in rows] == [
            (r["id"], 500, r["activeMs"]) for r in expected[offset:offset + count]
        ]
        offset += count
        if number == 1:
            press(page, "Next part")
    expect(next_button).to_have_count(0)
    expect(page.get_by_text("This is the last part. Use the same format as your earlier files.", exact=True)).to_be_visible()
    snapshot(page, button(page, "Save JSON"), "web-history-part-2", evidence)
    print("Chrome imported 10,001 tied results and exported 10,000 + 1 unique sessions into numbered CSV and JSON files offline.")


def check_trends(page, evidence):
    press(page, "Back")
    press(page, "Score trends")
    heading = page.get_by_role("heading", name="Score trends", exact=True)
    expect(heading).to_be_visible()
    expect(page.get_by_text("Complete two sessions with the same play conditions to see a trend.", exact=True).last).to_be_visible()
    snapshot(page, heading, "web-score-trends-single-session", evidence)
    press(page, "Back")
    page.mouse.move(0, 0)
    page.wait_for_timeout(350)
    press(page, "Back")
    press(page, "Play Memory Grid")
    pace = page.get_by_role("switch", name=re.compile("Self-paced preview"))
    if pace.get_attribute("aria-checked") != "true":
        click(page, pace)
    press(page, "Start session")
    for number in range(1, 6):
        expect(page.get_by_text(f"Round {number} of 5", exact=True)).to_be_visible()
        press(page, "Hide marks")
        press(page, "Check answer")
        press(page, "See results" if number == 5 else "Next round")
    expect(page.get_by_text("0 / 500", exact=True)).to_be_visible()
    press(page, "Done")
    page.reload(wait_until="domcontentloaded")
    enable_semantics(page)
    press(page, "Session history")
    click(page, page.get_by_role("checkbox", name="All games", exact=True))
    click(page, page.get_by_role("button", name="Memory Grid", exact=True))
    page.context.set_offline(True)
    press(page, "Score trends")
    expect(heading).to_be_visible()
    labels = page.locator("body")
    expect(labels).to_match_aria_snapshot("- heading /Starter.*Self-paced/")
    expect(labels).to_match_aria_snapshot("- text: /500 \\/ 500/")
    expect(labels).to_match_aria_snapshot("- text: /(?<!\\d)0 \\/ 500/")
    rendered = labels.aria_snapshot()
    assert re.findall(r"(?<!\d)(\d+) / 500", rendered) == ["500", "0"], rendered
    snapshot(page, heading, "web-score-trends-comparable-en", evidence)
    print("Chrome: a single session showed insufficient data. Two real comparable Memory Grid sessions appeared offline in chronological order at 500/500 and 0/500.")


def chrome(build, evidence, observe_trends=False, partition_fixture=None):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1080, "height": 880}, locale="en-US"
                )
                if partition_fixture is not None:
                    partitioned_history(page, partition_fixture, evidence)
                    assert not external and not errors, (external, errors)
                    return
                press(page, "Session history")
                expect(page.get_by_text("Completed sessions will appear here.", exact=True)).to_be_visible()
                press(page, "Export history")
                expect(page.get_by_role("heading", name="Export history", exact=True)).to_be_visible()
                expect(page.get_by_text("Completed sessions will appear here.", exact=True)).to_be_visible()
                expect(button(page, "Save CSV")).to_have_count(0)
                page.wait_for_timeout(350)
                press(page, "Back")
                page.mouse.move(0, 0)
                expect(page.get_by_role("heading", name="Export history", exact=True)).to_have_count(0)
                page.wait_for_timeout(350)
                press(page, "Back")
                press(page, "Play Memory Grid")
                pace = page.get_by_role("switch", name=re.compile("Self-paced preview"))
                click(page, pace)
                expect(pace).to_be_checked()
                press(page, "Start session")
                for round_number in range(1, 6):
                    expect(page.get_by_text(f"Round {round_number} of 5", exact=True)).to_be_visible()
                    marks = page.get_by_text(re.compile(r"^Row \d, column \d, marked$"))
                    expect(marks).to_have_count(3)
                    visible = marks.all_text_contents()
                    press(page, "Hide marks")
                    for mark in visible:
                        press(page, mark.removesuffix(", marked"))
                    press(page, "Check answer")
                    press(page, "See results" if round_number == 5 else "Next round")
                expect(page.get_by_text("500 / 500", exact=True)).to_be_visible()
                press(page, "Done")
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Session history")
                completed_memory = re.compile(r"^Memory Grid\b.*Starter.*Self-paced.*500 \/ 500", re.S)
                record = page.get_by_role("heading", name=completed_memory)
                expect(record).to_be_visible()
                capture(page, record, "web-session-history-en", evidence)
                click(page, page.get_by_role("checkbox", name="All games", exact=True))
                option = page.get_by_role("button", name="Logic Grid", exact=True)
                click(page, option)
                expect(page.get_by_text("Completed sessions will appear here.", exact=True)).to_be_visible()
                press(page, "Personal bests")
                title = page.get_by_role("heading", name="Personal bests", exact=True)
                expect(title).to_be_visible()
                expect(page.get_by_text("Complete a scored session to set a personal best for this game.", exact=True)).to_be_visible()
                press(page, "Back")
                click(page, page.get_by_role("checkbox", name="Logic Grid", exact=True))
                click(page, page.get_by_role("button", name="Memory Grid", exact=True))
                press(page, "Personal bests")
                expect(title).to_be_visible()
                expect(page.get_by_role("heading", name="Session history", exact=True)).to_have_count(0)
                best = page.get_by_role(
                    "heading", name=re.compile(r"^Memory Grid\b.*Starter.*Self-paced.*Scoring version 1.*500 \/ 500", re.S),
                )
                expect(best).to_be_visible()
                # The semantic tree changes before Flutter finishes painting the route.
                page.wait_for_timeout(400)
                capture(page, best, "web-personal-bests-en", evidence)
                press(page, "Back")
                press(page, "Export history")
                export_title = page.get_by_role("heading", name="Export history", exact=True)
                expect(export_title).to_be_visible()
                expect(button(page, "Save JSON")).to_be_enabled()
                page.wait_for_timeout(400)
                capture(page, button(page, "Save CSV"), "web-history-export-en", evidence)

                downloads = {}
                for extension in ("csv", "json"):
                    with page.expect_download(timeout=15000) as started:
                        press(page, f"Save {extension.upper()}")
                    download = started.value
                    assert download.suggested_filename == f"brainvolve-history.{extension}"
                    downloads[extension] = download.path().read_bytes()
                record, = verify_files(downloads["csv"], downloads["json"], "MEM01")
                assert (record["game_id"], record["score"], record["maximum"], record["timing"]) == ("MEM01", 500, 500, "selfPaced")
                assert record["active_ms"] > 0, record
                if observe_trends:
                    check_trends(page, evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome: 500/500 and {record['active_ms']} ms from actual self-paced play matched both real file downloads.")
        finally:
            server.shutdown()


def android(serial, evidence, required_games, export, expected_active_ms=None, observe_trends=False):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-history-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return [(row.get("content-desc") or row.get("text") or "", row)
                for row in ElementTree.fromstring(adb("shell", "cat", dump)).iter("node")]

    def tap(node):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    def swipe():
        adb("shell", "input", "swipe", "510", "1760", "510", "890", "380")

    def tap_label(label):
        for _ in range(5):
            found = next((node for text, node in nodes() if text == label), None)
            if found is not None:
                tap(found)
                return
        raise AssertionError(f"Missing Android control {label!r}.")

    def export_files():
        directory = "/sdcard/Download"
        files = {}
        tap_label("Export history")
        for extension in ("csv", "json"):
            previous = set(adb("shell", "ls", directory).decode().splitlines())
            tap_label(f"Save {extension.upper()}")
            for _ in range(5):
                if any(text == "Downloads" for text, _ in nodes()):
                    break
            else:
                raise AssertionError("Select Downloads on the QA emulator.")
            tap_label("SAVE")
            for _ in range(5):
                if any(text == "History file exported." for text, _ in nodes()):
                    break
            else:
                raise AssertionError("History export never confirmed the selected system file.")
            created = set(adb("shell", "ls", directory).decode().splitlines()) - previous
            filename, = [name for name in created if re.fullmatch(rf"brainvolve-history(?: \(\d+\))?\.{extension}", name)]
            files[extension] = adb("shell", "cat", f"'{directory}/{filename}'")
        sessions = verify_files(files["csv"], files["json"], None)
        assert any(row["game_id"] == "MEM01" and row["maximum"] == 500 for row in sessions), sessions
        (evidence / "android-history-export.png").write_bytes(adb("exec-out", "screencap", "-p"))
        print(f"Android DocumentsUI saved CSV and JSON with {len(sessions)} matching completed sessions.")
        if expected_active_ms is not None:
            measured = [row["active_ms"] for row in sessions if row.get("active_ms") is not None]
            assert sum(measured) == expected_active_ms, measured
            assert any(row["active_ms"] is None for row in sessions), sessions
            print(f"Android DocumentsUI exported {sum(measured)} ms in both history files, with older durations explicitly unknown.")

    def check_native_trends():
        tap_label("All games")
        tap_label("Memory Grid")
        tap_label("Score trends")
        content = "\n".join(text for text, _ in nodes())
        assert "Score trends" in content and "Scoring version 1" in content, content
        assert content.count("/ 500") >= 2, content
        (evidence / "android-score-trends-comparable.png").write_bytes(adb("exec-out", "screencap", "-p"))
        print("Android emulator: opened comparable saved Memory Grid scores from the title filter.")

    adb("shell", "am", "force-stop", package)
    adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
    for _ in range(12):
        route = next((node for text, node in nodes() if text == "Session history"), None)
        if route is not None:
            tap(route)
            break
        swipe()
    else:
        raise AssertionError("Couldn't reach Session history.")

    expected = set(required_games)
    seen = set()
    for index in range(12):
        content = [text for text, _ in nodes()]
        assert "Saved results couldn’t be opened." not in content
        if index == 0:
            (evidence / "android-session-history.png").write_bytes(adb("exec-out", "screencap", "-p"))
        seen.update(name for name in expected if any(text == name or text.startswith(name + "\n") for text in content))
        if seen == expected:
            assert any("/ 500" in text or "/ 100" in text for text in content), content
            print("Android emulator: actual completed session scores are visible in the history screen.")
            if export:
                adb("shell", "input", "swipe", "510", "450", "510", "1820", "250")
                export_files()
            if observe_trends:
                check_native_trends()
            return
        swipe()
    raise AssertionError(f"No completed rows for: {expected - seen}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--emulator")
    parser.add_argument("--export", action="store_true", help="Verify actual Android files in Downloads.")
    parser.add_argument("--observe-trends", action="store_true")
    parser.add_argument("--partition-fixture", type=Path, help="A real one-session v8 Memory Grid backup, for the isolated browser stress run.")
    parser.add_argument("--expected-active-ms", type=int, help="Check the Android totals against independently measured progress.")
    parser.add_argument("--evidence", default="build/audit-evidence")
    parser.add_argument("--require-games", nargs="+", choices=GAME_TITLES, default=["Memory Grid"])
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, evidence, args.require_games, args.export, args.expected_active_ms, args.observe_trends)
    else:
        chrome(Path(args.build).resolve(), evidence, args.observe_trends, args.partition_fixture)


if __name__ == "__main__":
    main()

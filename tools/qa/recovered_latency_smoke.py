"""Check accuracy and latency separately after reloading two timed games."""

import argparse
import functools
import hashlib
import json
import re
import threading
import time
from http.server import ThreadingHTTPServer
from pathlib import Path
from statistics import median

from playwright.sync_api import expect, sync_playwright

from color_conflict_smoke import STIMULUS, answer, enable_switch
from dual_task_smoke import choices, decode
from primary_navigation_smoke import tab
from settings_smoke import click
from training_setup_smoke import reveal, snapshot
from training_time_smoke import verify_offline_activity
from web_smoke import QuietHandler, button, enable_semantics, press, start_page


def export_row(page, game, timed=True):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    archive = json.loads(saved.value.path().read_bytes())
    payload = archive["payload"]
    assert archive["sha256"] == hashlib.sha256(payload.encode()).hexdigest()
    row, = json.loads(payload)["sessions"]
    assert row["game"] == game and row["completedMs"] is not None and row["timed"] == timed
    if game == "ATT02":
        assert archive["version"] in (11, 18) and row["activeMs"] > 0
    if game == "MUL01":
        assert 17 <= archive["version"] <= 18 and row["activeMs"] > 0
    return row


def play_color(page, evidence, timed=True):
    title = "Play Color Conflict"
    press(page, title)
    if timed:
        enable_switch(page, "Timed responses")
    started = time.monotonic()
    press(page, "Start game")
    cue = page.get_by_role("heading", name=re.compile(r"^Match the "))
    for card in range(1, 13):
        expect(page.get_by_text(f"Card {card} of 12", exact=True)).to_be_visible()
        expect(cue).to_be_visible()
        before = page.locator("body").aria_snapshot()
        if card == 2:
            page.wait_for_timeout(700)
            press(page, "Pause")
            expect(button(page, "Resume")).to_be_enabled()
            page.wait_for_timeout(2200)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, title)
            press(page, "Resume")
            expect(page.get_by_text(f"Card {card} of 12", exact=True)).to_be_visible()
            expect(cue).to_be_visible()
            after = page.locator("body").aria_snapshot()
            assert STIMULUS.search(before).group() == STIMULUS.search(after).group()
            assert answer(before) == answer(after)
        press(page, answer(page.locator("body").aria_snapshot()))
        press(page, "See results" if card == 12 else "Next card")
    score = page.get_by_text("In-app score: 100/100", exact=True)
    expect(score).to_be_visible()
    wall_ms = round((time.monotonic() - started) * 1000)
    filename = "web-color-conflict-restored-latency" if timed else "web-color-conflict-active-time-self-paced"
    snapshot(page, score, filename, evidence)
    shown = re.findall(r"Median correct response: (\d+) ms", page.locator("body").aria_snapshot())
    row = export_row(page, "ATT02", timed)
    responses = row["responses"]
    assert len(responses) == 12
    assert 700 <= row["activeMs"] <= wall_ms - 2000, (row["activeMs"], wall_ms)
    press(page, "Back")
    click(page, tab(page, "Insights"))
    press(page, "Training activity")
    page.context.set_offline(True)
    year = page.get_by_role("checkbox", name="Last 365 days")
    click(page, year)
    expect(year).to_be_checked()
    minutes, seconds = divmod(row["activeMs"] // 1000, 60)
    summary = f"- text: /Active time · {minutes} min {seconds} sec Measured in 1 of 1 completed session\\./"
    expect(page.locator("body")).to_match_aria_snapshot(summary)
    if timed:
        snapshot(page, year, "web-color-conflict-active-time-insights", evidence)
    print(f"Chrome Color Conflict ({'timed' if timed else 'self-paced'}): 100/100 and {row['activeMs']} ms across {wall_ms} ms wall time in v11.")
    if not timed:
        assert not shown
        assert all(choice is not None and latency is None and not eligible for choice, latency, eligible in responses)
        return
    assert all(choice is not None and latency is not None for choice, latency, _ in responses)
    assert [eligible for _, _, eligible in responses] == [True, False] + [True] * 10
    assert list(map(int, shown)) == [int(median(ms for _, ms, ok in responses if ok)) // 1000]
    print("Chrome timed Color Conflict: 100/100. Backup marked the reloaded card ineligible and the other 11 responses eligible.")


def play_dual(page, evidence, timed=True):
    title = "Play Dual Task"
    press(page, title)
    if timed:
        enable_switch(page, "Timed cues")
    started = time.monotonic()
    press(page, "Start dual task")

    def visible_pair():
        expect(button(page, "Same position")).to_be_enabled()
        expect(button(page, "Odd")).to_be_enabled()
        return decode(page.locator("body").aria_snapshot().splitlines())

    for pair in range(1, 9):
        expect(page.get_by_text(f"Round {pair} of 8", exact=True)).to_be_visible()
        cues = visible_pair()
        if pair == 2:
            page.wait_for_timeout(700)
            press(page, "Pause")
            expect(button(page, "Resume")).to_be_enabled()
            page.wait_for_timeout(2400)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, title)
            expect(page.get_by_text("Saved pairs: 1.", exact=True)).to_be_visible()
            press(page, "Resume")
            assert visible_pair() == cues
        for choice in choices(cues):
            press(page, choice)
        press(page, "See results" if pair == 8 else "Next round")
    score = page.get_by_text("100 / 100", exact=True)
    expect(score).to_be_visible()
    wall_ms = round((time.monotonic() - started) * 1000)
    if timed:
        snapshot(page, score, "web-dual-task-restored-latency", evidence)
    shown = re.findall(r"Median correct response: (\d+) ms", page.locator("body").aria_snapshot())
    row = export_row(page, "MUL01", timed)
    rounds = row["rounds"]
    assert len(rounds) == 8 and all(left is not None and right is not None for left, _, right, _ in rounds)
    active_ms = row["activeMs"]
    assert 700 <= active_ms <= wall_ms - 2200, (active_ms, wall_ms)
    mode = "timed" if timed else "self-paced"
    verify_offline_activity(page, active_ms, f"web-dual-task-active-time-{mode}", evidence)
    print(f"Chrome Dual Task ({mode}): 100/100 and {active_ms} ms across {wall_ms} ms wall time in v17.")
    if not timed:
        assert not shown
        assert all(left_ms is None and right_ms is None for _, left_ms, _, right_ms in rounds)
        return
    assert [(left_ms is None, right_ms is None) for _, left_ms, _, right_ms in rounds] == (
        [(False, False), (True, True)] + [(False, False)] * 6
    )
    expected = [median(row[column] for row in rounds if row[column] is not None) for column in (1, 3)]
    assert list(map(int, shown)) == expected, (shown, expected)
    print("Chrome timed Dual Task: 100/100. Backup kept both replayed answers with unknown latencies and preserved the other 14 latency samples.")


def run(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/"
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome")
                for play in (play_color, functools.partial(play_color, timed=False),
                             play_dual, functools.partial(play_dual, timed=False)):
                    page, external, errors = start_page(
                        browser, url, viewport={"width": 1260, "height": 900}, locale="en-US",
                    )
                    play(page, evidence)
                    assert not external and not errors, (external, errors)
        finally:
            server.shutdown()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=Path("build/web"))
    parser.add_argument("--evidence", type=Path, default=Path("build/audit-evidence"))
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    run(args.build.resolve(), args.evidence.resolve())

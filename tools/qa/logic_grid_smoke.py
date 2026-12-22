"""Solve the rendered Logic Grid clues and verify the game on Chrome and Android."""

import argparse
import functools
import hashlib
import itertools
import json
import re
import subprocess
import threading
import time
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from history_smoke import verify_files
from primary_navigation_smoke import tab
from settings_smoke import click
from training_setup_smoke import reveal, snapshot
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page

PEOPLE = ("Avery", "Kai", "Linh")
PETS = ("Cat", "Dog", "Rabbit")
HOUSES = ("House 1", "House 2", "House 3")
ITEM = "(" + "|".join((*PEOPLE, *PETS, *HOUSES)) + ")"
CLUES = [
    (re.compile(f"{ITEM} lives at {ITEM}\\."), lambda a, b: a == b),
    (re.compile(f"{ITEM} lives elsewhere than {ITEM}\\."), lambda a, b: a != b),
    (re.compile(f"{ITEM} and {ITEM} share the same house\\."), lambda a, b: a == b),
    (re.compile(f"{ITEM} and {ITEM} are in different houses\\."), lambda a, b: a != b),
    (re.compile(f"{ITEM} is at a lower house number than {ITEM}\\."), lambda a, b: a < b),
    (re.compile(f"{ITEM} and {ITEM} are next door to each other\\."), lambda a, b: abs(a - b) == 1),
]


def solve_visible_clues(text):
    constraints = [
        (left, right, agrees)
        for pattern, agrees in CLUES
        for left, right in set(pattern.findall(text))
    ]
    assert len(constraints) >= 3, text

    solutions = []
    for houses in itertools.permutations(range(3)):
        for pets in itertools.permutations(PETS):
            positions = dict(zip(PEOPLE, houses))
            positions.update(zip(HOUSES, range(3)))
            positions.update(zip(pets, houses))
            if all(agrees(positions[left], positions[right]) for left, right, agrees in constraints):
                solutions.append(list(zip(PEOPLE, (HOUSES[index] for index in houses), pets)))
    assert len(solutions) == 1, (text, solutions)
    return solutions[0]


def guide(page, evidence):
    press(page, "Practice with a guided puzzle")
    clue = page.get_by_role("heading", name=re.compile("^Clues"))
    expect(clue).to_be_visible()
    first = re.search(rf"({'|'.join(PEOPLE)}) lives at (House [1-3])", page.locator("body").aria_snapshot())
    assert first, page.locator("body").aria_snapshot()
    person, house = first.groups()
    assert "share the same house" not in page.locator("body").aria_snapshot()
    expect(button(page, f"Pet for {person}, Choose")).to_have_count(0)
    capture(page, button(page, f"House for {person}, Choose"), "web-logic-grid-practice-first-en", evidence)
    incorrect = next(name for name in HOUSES if name != house)
    press(page, f"House for {person}, Choose")
    option(page, incorrect)
    help_text = page.get_by_text(re.compile("^That choice conflicts with the highlighted clue")).first
    expect(help_text).to_be_visible()
    press(page, f"House for {person}, Choose")
    option(page, house)
    pet_control = button(page, f"Pet for {person}, Choose")
    expect(pet_control).to_be_enabled()
    second = re.search(rf"{person} and ({'|'.join(PETS)}) share the same house", page.locator("body").aria_snapshot())
    assert second, page.locator("body").aria_snapshot()
    press(page, f"Pet for {person}, Choose")
    option(page, second[1])
    expect(page.get_by_text(re.compile("^Use the remaining clues")).first).to_be_visible()
    for neighbor, place, animal in solve_visible_clues(page.locator("body").aria_snapshot()):
        if neighbor == person:
            continue
        press(page, f"House for {neighbor}, Choose")
        option(page, place)
        press(page, f"Pet for {neighbor}, Choose")
        option(page, animal)
    press(page, "Check answer")
    expect(page.get_by_text("Practice puzzle solved", exact=True).first).to_be_visible()
    capture(page, button(page, "Done with practice"), "web-logic-grid-practice-solved-en", evidence)
    press(page, "Done with practice")
    expect(button(page, "View last result")).to_have_count(0)
    print("Chrome: practiced two staged direct clues, checked an incorrect choice, solved the remaining puzzle and returned without saved practice results.")


def verify_measured_result(page, evidence, wall_ms):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    archive = json.loads(saved.value.path().read_bytes())
    assert archive["version"] in (10, 18)
    assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
    row, = json.loads(archive["payload"])["sessions"]
    assert row["game"] == "LOG01" and row["completedMs"] is not None
    assert 800 <= row["activeMs"] <= wall_ms - 3800, (row, wall_ms)
    minutes, seconds = divmod(row["activeMs"] // 1000, 60)
    press(page, "Back")
    click(page, tab(page, "Insights"))
    press(page, "Export history")
    downloads = {}
    for extension in ("csv", "json"):
        with page.expect_download() as saved:
            press(page, f"Save {extension.upper()}")
        downloads[extension] = saved.value.path().read_bytes()
    exported, = verify_files(downloads["csv"], downloads["json"], None)
    assert (exported["session_id"], exported["score"], exported["active_ms"]) == (row["id"], 100, row["activeMs"])
    press(page, "Back")
    press(page, "Training activity")
    page.context.set_offline(True)
    window = page.get_by_role("checkbox", name="Last 365 days")
    click(page, window)
    expect(window).to_be_checked()
    expected = f"- text: /Active time · {minutes} min {seconds} sec Measured in 1 of 1 completed session\\./"
    expect(page.locator("body")).to_match_aria_snapshot(expected)
    snapshot(page, window, "web-logic-grid-training-time", evidence)
    page.context.set_offline(False)
    print(f"Chrome: Logic Grid measured {row['activeMs']} ms across {wall_ms} ms wall time. v10, CSV and JSON matched the offline activity summary.")


def chrome(build, evidence, observe_active_time=False):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US",
                )
                press(page, "Play Logic Grid")
                guide(page, evidence)
                started = time.monotonic()
                press(page, "Start puzzle")
                expect(page.get_by_role("heading", name=re.compile("^Clues"))).to_be_visible()
                solution = solve_visible_clues(page.locator("body").aria_snapshot())
                capture(page, button(page, "House for Avery, Choose"), "web-logic-grid-en", evidence)
                person, house, pet = solution[0]
                press(page, f"House for {person}, Choose")
                option(page, house)
                press(page, f"Pet for {person}, Choose")
                option(page, pet)
                expect(button(page, f"Pet for {person}, {pet}")).to_be_enabled()
                if observe_active_time:
                    page.wait_for_timeout(900)
                    press(page, "Pause")
                    expect(button(page, "Resume")).to_be_enabled()
                    page.wait_for_timeout(4500)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Play Logic Grid")
                press(page, "Resume")
                expect(button(page, f"House for {person}, {house}")).to_be_enabled()
                expect(button(page, f"Pet for {person}, {pet}")).to_be_enabled()
                capture(page, button(page, f"House for {person}, {house}"), "web-logic-grid-restored-en", evidence)
                for person, house, pet in solution[1:]:
                    press(page, f"House for {person}, Choose")
                    option(page, house)
                    press(page, f"Pet for {person}, Choose")
                    option(page, pet)
                press(page, "Check answer")
                result = page.locator("flt-semantics span").filter(has_text="Puzzle solved · 100/100")
                expect(result).to_be_visible()
                wall_ms = round((time.monotonic() - started) * 1000)
                capture(page, button(page, "Next puzzle"), "web-logic-grid-solved-en", evidence)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Play Logic Grid")
                press(page, "View last result")
                expect(result).to_be_visible()
                assert not external, external
                assert not errors, errors
                print("Chrome: both assigned values survived reload. Solved the visible clues at 100/100 and reopened the persisted result after another reload.")
                if observe_active_time:
                    verify_measured_result(page, evidence, wall_ms)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824}, locale="vi-VN",
                    color_scheme="dark",
                )
                press(narrow, "Chơi Ô suy luận")
                press(narrow, "Bắt đầu giải")
                capture(narrow, narrow.get_by_role("heading", name=re.compile("^Gợi ý")),
                        "web-logic-grid-vi-dark", evidence)
                assert not external, external
                assert not errors, errors
                print("Chrome narrow Vietnamese dark: opened the localized clue board.")
        finally:
            server.shutdown()


def option(page, label):
    choice = page.get_by_text(label, exact=True).last
    if not choice.is_visible():
        choice = page.get_by_label(label, exact=True).last
    expect(choice).to_be_visible()
    box = choice.bounding_box()
    assert box
    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)


def android(serial, evidence, guided, observe_active_time=False):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-logic-qa.xml"

    def adb(*args):
        return subprocess.run(
            ["adb", "-s", serial, *args], check=True, capture_output=True,
        ).stdout

    def elements():
        adb("shell", "uiautomator", "dump", dump)
        return list(ElementTree.fromstring(adb("shell", "cat", dump)).iter("node"))

    def label_exists(label):
        return any(label in (node.get("content-desc"), node.get("text")) for node in elements())

    def reach(label, scroll=False, click=False):
        for _ in range(5 if scroll else 1):
            candidates = [
                node for node in elements()
                if node.get("content-desc") == label or node.get("text") == label
            ]
            if candidates:
                x1, y1, x2, y2 = map(int, re.findall(r"\d+", candidates[-1].get("bounds")))
                if click:
                    adb("shell", "input", "tap", str((x1+x2)//2), str((y1+y2)//2))
                return
            if scroll:
                adb("shell", "input", "swipe", "510", "1780", "510", "1000", "300")
        raise AssertionError(f"Control unavailable: {label}")

    def tap(label, scroll=False):
        reach(label, scroll=scroll, click=True)

    def screenshot(name):
        (evidence / name).write_bytes(adb("exec-out", "screencap", "-p"))

    def open_logic():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
        tap("Play Logic Grid")

    open_logic()
    if label_exists("Resume"):
        if observe_active_time:
            raise AssertionError("Use a QA emulator with no unfinished Logic Grid session.")
        tap("Discard saved session")
        tap("Discard saved session")
    if guided:
        tap("Practice with a guided puzzle", scroll=True)
        reach("House for Avery, Choose", scroll=True)
        screenshot("android-logic-grid-practice.png")
        tap("House for Avery, Choose")
        tap("House 1")
        tap("Pet for Avery, Choose", scroll=True)
        tap("Rabbit")
        clues = "\n".join(
            filter(None, (node.get("content-desc") or node.get("text") for node in elements()))
        )
        for person, house, pet in solve_visible_clues(clues):
            if person == "Avery":
                continue
            tap(f"House for {person}, Choose", scroll=True)
            tap(house)
            tap(f"Pet for {person}, Choose", scroll=True)
            tap(pet)
        tap("Check answer", scroll=True)
        assert label_exists("Practice puzzle solved")
        screenshot("android-logic-grid-practice-solved.png")
        tap("Done with practice")
        print("Android emulator: completed the guided starter and returned to setup.")
    tap("Start puzzle")
    clues = "\n".join(
        filter(None, (node.get("content-desc") or node.get("text") for node in elements()))
    )
    solution = solve_visible_clues(clues)
    screenshot("android-logic-grid.png")
    person, house, pet = solution[0]
    tap(f"House for {person}, Choose", scroll=True)
    tap(house)
    tap(f"Pet for {person}, Choose", scroll=True)
    tap(pet)
    reach(f"Pet for {person}, {pet}")
    if observe_active_time:
        adb("shell", "input", "keyevent", "KEYCODE_HOME")
        time.sleep(7)
    open_logic()
    tap("Resume")
    reach(f"House for {person}, {house}", scroll=True)
    reach(f"Pet for {person}, {pet}", scroll=True)
    screenshot("android-logic-grid-restored.png")
    for person, house, pet in solution[1:]:
        tap(f"House for {person}, Choose", scroll=True)
        tap(house)
        tap(f"Pet for {person}, Choose", scroll=True)
        tap(pet)
    tap("Check answer", scroll=True)
    tap_label = "Puzzle solved · 100/100"
    assert any(tap_label in (node.get("content-desc") or "") for node in elements())
    screenshot("android-logic-grid-solved.png")
    open_logic()
    tap("View last result")
    reach("Next puzzle", scroll=True)
    assert any(tap_label in (node.get("content-desc") or "") for node in elements())
    print("Android emulator: both selections survived a force-stop. Solved the visible clues at 100/100 and reopened the persisted result after a second force-stop.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--emulator")
    parser.add_argument("--guided", action="store_true", help="Run the native practice before scored play.")
    parser.add_argument("--observe-active-time", action="store_true")
    parser.add_argument("--evidence", default="build/audit-evidence")
    args = parser.parse_args()
    output = Path(args.evidence).resolve()
    output.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, output, args.guided, args.observe_active_time)
    else:
        chrome(Path(args.build).resolve(), output, args.observe_active_time)


if __name__ == "__main__":
    main()

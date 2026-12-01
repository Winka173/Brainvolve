"""Solve the rendered Logic Grid clues and verify the game on Chrome and Android."""

import argparse
import functools
import itertools
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from web_smoke import QuietHandler, button, capture, press, start_page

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


def chrome(build, evidence):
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
                press(page, "Start puzzle")
                expect(page.get_by_role("heading", name=re.compile("^Clues"))).to_be_visible()
                solution = solve_visible_clues(page.locator("body").aria_snapshot())
                capture(page, button(page, "House for Avery, Choose"), "web-logic-grid-en", evidence)
                for person, house, pet in solution:
                    press(page, f"House for {person}, Choose")
                    option(page, house)
                    press(page, f"Pet for {person}, Choose")
                    option(page, pet)
                press(page, "Check answer")
                result = page.locator("flt-semantics span").filter(has_text="Puzzle solved · 100/100")
                expect(result).to_be_visible()
                capture(page, button(page, "Next puzzle"), "web-logic-grid-solved-en", evidence)
                assert not external, external
                assert not errors, errors
                print("Chrome: solved an independently enumerated visible clue set through the actual dropdown controls, score 100/100.")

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


def android(serial, evidence):
    package = "com.example.cognivia"
    dump = "/data/local/tmp/cognivia-logic-qa.xml"

    def adb(*args):
        return subprocess.run(
            ["adb", "-s", serial, *args], check=True, capture_output=True,
        ).stdout

    def elements():
        adb("shell", "uiautomator", "dump", dump)
        return list(ElementTree.fromstring(adb("shell", "cat", dump)).iter("node"))

    def tap(label, scroll=False):
        for _ in range(5 if scroll else 1):
            candidates = [
                node for node in elements()
                if node.get("content-desc") == label or node.get("text") == label
            ]
            if candidates:
                x1, y1, x2, y2 = map(int, re.findall(r"\d+", candidates[-1].get("bounds")))
                adb("shell", "input", "tap", str((x1+x2)//2), str((y1+y2)//2))
                return
            if scroll:
                adb("shell", "input", "swipe", "510", "1780", "510", "1000", "300")
        raise AssertionError(f"Control unavailable: {label}")

    def screenshot(name):
        (evidence / name).write_bytes(adb("exec-out", "screencap", "-p"))

    adb("shell", "am", "force-stop", package)
    adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
    tap("Play Logic Grid")
    tap("Start puzzle")
    clues = "\n".join(
        filter(None, (node.get("content-desc") or node.get("text") for node in elements()))
    )
    solution = solve_visible_clues(clues)
    screenshot("android-logic-grid.png")
    for person, house, pet in solution:
        tap(f"House for {person}, Choose", scroll=True)
        tap(house)
        tap(f"Pet for {person}, Choose", scroll=True)
        tap(pet)
    tap("Check answer", scroll=True)
    tap_label = "Puzzle solved · 100/100"
    assert any(tap_label in (node.get("content-desc") or "") for node in elements())
    screenshot("android-logic-grid-solved.png")
    print("Android emulator: solved the visible clue set using the native app controls, score 100/100.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", default="build/audit-evidence")
    args = parser.parse_args()
    output = Path(args.evidence).resolve()
    output.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, output)
    else:
        chrome(Path(args.build).resolve(), output)


if __name__ == "__main__":
    main()

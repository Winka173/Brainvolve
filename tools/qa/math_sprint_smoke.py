"""Grade the displayed operations across complete sprints and a live deadline."""

import argparse
import functools
import operator
import re
import threading
import time
from collections import Counter
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


OPERATIONS = {"+": operator.add, "−": operator.sub, "×": operator.mul, "÷": operator.floordiv}


def read(page, index, count):
    expect(page.get_by_role("group", name=re.compile(rf"^Problem {index} of {count} Calculate"))).to_be_visible()
    snapshot = page.locator("body").aria_snapshot()
    cue = re.search(r"Calculate (\d+) ([+−×÷]) (\d+)", snapshot)
    assert cue, snapshot
    left, symbol, right = int(cue[1]), cue[2], int(cue[3])
    if symbol == "÷":
        assert right > 0 and left % right == 0
    return (left, symbol, right), OPERATIONS[symbol](left, right)


def answer(page, value):
    for digit in str(value):
        page.keyboard.press(digit)
    expect(page.get_by_role("group", name=re.compile(rf"Your answer · {value}(?!\d)"))).to_be_visible()
    page.keyboard.press("Enter")


def stepped(page, evidence):
    choose(page, "Standard")
    press(page, "Start session")
    for block in range(1, 4):
        expect(page.get_by_role("heading", name=f"Sprint {block} of 3", exact=True)).to_be_visible()
        press(page, "Start sprint")
        kinds = Counter()
        for index in range(1, 9):
            cue, wanted = read(page, index, 8)
            kinds[cue[1]] += 1
            if block == index == 1:
                capture(page, button(page, "Submit answer"), "preview-math-sprint-cue-en", evidence)
                wanted += 1
            answer(page, wanted)
        assert kinds == {"+": 2, "−": 2, "×": 2, "÷": 2}
        block_summary = "Correct · 7/8. Wrong · 1. Timeouts · 0." if block == 1 else "Correct · 8/8. Wrong · 0. Timeouts · 0."
        expect(semantic_text(page, block_summary)).to_be_visible()
        press(page, "Next sprint" if block < 3 else "See results")
    expect(semantic_text(page, "In-app score: 96/100")).to_be_visible()
    expect(semantic_text(page, "Correct · 23/24. Wrong · 1. Timeouts · 0.")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-math-sprint-result-en", evidence)


def timed(page, evidence):
    choose(page, "Timed")
    press(page, "Start session")
    expect(semantic_text(page, "Each problem stays open for 6.2 seconds.")).to_be_visible()
    press(page, "Start sprint")
    opening, _ = read(page, 1, 6)
    page.keyboard.press("9")
    draft = page.get_by_role("group", name=re.compile(r"Your answer · 9(?!\d)"))
    expect(draft).to_be_visible()
    page.wait_for_timeout(1600)
    press(page, "Pause")
    expect(button(page, "Resume")).to_be_visible()
    page.reload(wait_until="domcontentloaded")
    enable_semantics(page)
    page.wait_for_timeout(2200)
    expect(draft).to_have_count(0)
    resumed = time.monotonic()
    press(page, "Resume")
    assert read(page, 1, 6)[0] == opening
    expect(draft).to_be_visible()
    capture(page, button(page, "Submit answer"), "preview-math-sprint-recovered-en", evidence)
    _, wanted = read(page, 2, 6)
    duration = time.monotonic() - resumed
    assert 3.2 < duration < 5.8, duration
    expect(page.get_by_role("group", name=re.compile(r"Previous · Time expired\."))).to_be_visible()
    answer(page, wanted)
    for index in range(3, 7):
        answer(page, read(page, index, 6)[1])
    expect(semantic_text(page, "Correct · 5/6. Wrong · 0. Timeouts · 1.")).to_be_visible()
    capture(page, button(page, "Next sprint"), "preview-math-sprint-timeout-en", evidence)
    print(f"The resumed problem advanced after {duration:.2f}s.")


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Bắt đầu lượt")
    for digits in ("11", "0", "7"):
        for digit in digits:
            press(page, digit)
        press(page, "Nộp đáp án")
    expect(semantic_text(page, "Đúng · 2/3. Sai · 1. Hết giờ · 0.")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-math-sprint-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 920}, "light", stepped),
                    ("en-US", {"width": 1150, "height": 920}, "light", timed),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MAT08",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 24 independently solved operations at 96/100, resumed numeric draft, automatic timeout, 5/6 timed, rapid keyboard and Vietnamese results.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-math-sprint")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT08", title="Math Sprint", slug="math-sprint")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

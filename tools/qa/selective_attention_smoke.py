"""Grade the rendered target and cues independently and verify timed withholding."""

import argparse
import functools
import re
import threading
import time
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


TRAITS = re.compile(r"(Target|Cue) · (Circle|Square|Triangle|Diamond) · (Outline|Stripes|Dots|Solid)")
HIT = "Exact match. Your response was correct."
MISS = "You missed an exact match."
FALSE_ALARM = "The cue differed. Your response counted as a false alarm."
WITHHELD = "The cue differed. Skipping was correct."


def traits(page):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    pairs = {kind: (shape, texture) for kind, shape, texture in TRAITS.findall(snapshot)}
    assert set(pairs) == {"Target", "Cue"}, snapshot
    return pairs["Target"], pairs["Cue"]


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    missed = False
    alarm = False
    targets = 0
    distractors = set()
    target_identity = None
    schedule = []
    for index in range(1, 21):
        expect(semantic_text(page, f"Round {index} of 20")).to_be_visible()
        press(page, "Show cue")
        expect(button(page, "Respond")).to_be_enabled()
        target, cue = traits(page)
        if target_identity is None:
            target_identity = target
        assert target == target_identity
        matches = (target[0] == cue[0], target[1] == cue[1])
        valid = all(matches)
        schedule.append("1" if valid else "0")
        if valid:
            targets += 1
        else:
            distractors.add(matches)
        if valid and not missed:
            page.keyboard.press("s")
            expected = MISS
            missed = True
        elif not valid and not alarm:
            capture(page, button(page, "Respond"), "preview-selective-attention-cue-en", evidence)
            page.keyboard.press("r")
            expected = FALSE_ALARM
            alarm = True
        else:
            press(page, "Respond" if valid else "Skip cue")
            expected = HIT if valid else WITHHELD
        expect(semantic_text(page, expected)).to_be_visible()
        if expected == FALSE_ALARM:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(semantic_text(page, expected)).to_be_visible()
            assert traits(page) == (target, cue)
            capture(page, button(page, "Next round"), "preview-selective-attention-recovered-en", evidence)
        press(page, "Next round" if index < 20 else "See results")
    assert targets == 8 and missed and alarm
    assert distractors == {(True, False), (False, True), (False, False)}
    assert not re.search(r"0000|1111", "".join(schedule))
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    expect(semantic_text(page, "Targets hit · 7/8. Different cues skipped · 11/12. Misses · 1. False alarms · 1.")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-selective-attention-result-en", evidence)


def timed(page, evidence):
    choose(page, "Timed")
    press(page, "Start session")
    observed = set()
    for index in range(1, 4):
        expect(semantic_text(page, f"Round {index} of 12")).to_be_visible()
        press(page, "Show cue")
        expect(button(page, "Respond")).to_be_enabled()
        target, cue = traits(page)
        expect(button(page, "Skip cue")).to_have_count(0)
        if index == 1:
            page.wait_for_timeout(1250)
            press(page, "Pause")
            expect(button(page, "Resume")).to_be_visible()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            page.wait_for_timeout(2500)
            expect(button(page, "Respond")).to_have_count(0)
            resumed = time.monotonic()
            press(page, "Resume")
            expect(button(page, "Respond")).to_be_enabled()
            assert traits(page) == (target, cue)
        expected = MISS if target == cue else WITHHELD
        expect(semantic_text(page, expected)).to_be_visible(timeout=6000)
        if index == 1:
            elapsed = time.monotonic() - resumed
            assert 2.5 <= elapsed <= 4.15, elapsed
            print(f"Resumed cue closed after {elapsed:.2f}s.")
            capture(page, button(page, "Next round"), "preview-selective-attention-timed-en", evidence)
        observed.add(expected)
        if observed == {MISS, WITHHELD}:
            return
        press(page, "Next round")
    raise AssertionError(observed)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Hiện tín hiệu")
    press(page, "Phản hồi")
    expect(semantic_text(page, "Khớp hoàn toàn. Bạn đã phản hồi đúng.")).to_be_visible()
    press(page, "Vòng tiếp theo")
    press(page, "Hiện tín hiệu")
    press(page, "Phản hồi")
    expect(semantic_text(page, "Tín hiệu khác mục tiêu. Lượt này được tính là phản hồi nhầm.")).to_be_visible()
    capture(page, button(page, "Vòng tiếp theo"), "preview-selective-attention-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 900}, "light", english),
                    ("en-US", {"width": 1150, "height": 900}, "light", timed),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=ATT10",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 20 graded cues, eight targets and twelve distractors, 90/100 with one miss and one false alarm, v18 reload and actual timed withholding.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-attention-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-selective-attention")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="ATT10", title="Selective Attention", slug="selective-attention")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

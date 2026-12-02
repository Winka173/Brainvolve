"""Count the independently described patches, then verify entry and recovery."""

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


TARGETS = {
    "all flowers": r"(\d+) flowers?",
    "all stones": r"(\d+) stones?",
    "spots on mushrooms": r"Mushroom with (\d+) spots?",
    "slits on lanterns": r"Lantern with (\d+) slits?",
    "all reeds": r"(\d+) reeds?",
    "lily pads in ponds": r"Pond with (\d+) lily pads?",
}
PATCH = re.compile(r'Patch (\d+) · ([^"\n]+?)(?=\s+Patch \d+ ·|["\n]|$)')


def visible_total(page, size, expected_patches):
    snapshot = page.locator("body").aria_snapshot()
    target = re.search(r'heading "Count ([^"]+)"', snapshot).group(1)
    patches = PATCH.findall(snapshot)
    assert sorted(int(index) for index, _ in patches) == list(range(1, size + 1)), snapshot
    counts = [
        int(matches[1]) for _, label in patches
        if (matches := re.fullmatch(TARGETS[target], label.strip()))
    ]
    assert len(counts) == expected_patches, (target, patches)
    return sum(counts)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 11):
        expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
        press(page, "Show garden")
        expect(button(page, "Hide garden and answer")).to_be_visible()
        total = visible_total(page, 16, 5)
        if index == 1:
            capture(page, button(page, "Hide garden and answer"), "preview-target-counting-study-en", evidence)
        press(page, "Hide garden and answer")
        expect(page.get_by_role("group", name="Enter the total", exact=True)).to_be_visible()
        assert not PATCH.search(page.locator("body").aria_snapshot())
        answer = str(total + 1 if index == 1 else total)
        if index == 1:
            press(page, "9")
            expect(page.get_by_role("group", name="Your count · 9", exact=True)).to_be_visible()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(page.get_by_role("group", name="Your count · 9", exact=True)).to_be_visible()
            assert not PATCH.search(page.locator("body").aria_snapshot())
            capture(page, button(page, "Check count"), "preview-target-counting-recovered-en", evidence)
            page.keyboard.press("Backspace")
            expect(page.get_by_role("group", name="Enter the total", exact=True)).to_be_visible()
        for offset, digit in enumerate(answer):
            if index == 1:
                page.keyboard.press(digit)
            else:
                press(page, digit)
            expect(page.get_by_role("group", name=f"Your count · {answer[:offset + 1]}", exact=True)).to_be_visible()
        if index == 1:
            page.keyboard.press("Enter")
        else:
            press(page, "Check count")
        expect(semantic_text(page, f"Correct count · {total}")).to_be_visible()
        if index == 1:
            expect(semantic_text(page, f"You entered {answer}.")).to_be_visible()
        press(page, "Next round" if index < 10 else "See results")
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-target-counting-result-en", evidence)


def timed(page, evidence, *, reload_page):
    choose(page, "Timed")
    press(page, "Start session")
    expect(semantic_text(page, "The garden stays visible for 5.2 seconds.")).to_be_visible()
    press(page, "Show garden")
    page.wait_for_timeout(2000)
    assert PATCH.search(page.locator("body").aria_snapshot())
    press(page, "Pause")
    expect(button(page, "Resume")).to_be_visible()
    if reload_page:
        page.reload(wait_until="domcontentloaded")
        enable_semantics(page)
    page.wait_for_timeout(3000)
    assert not PATCH.search(page.locator("body").aria_snapshot())
    resumed = time.monotonic()
    press(page, "Resume")
    assert PATCH.search(page.locator("body").aria_snapshot())
    expect(page.get_by_role("group", name="Enter the total", exact=True)).to_be_visible(timeout=4300)
    elapsed = time.monotonic() - resumed
    assert 1.75 <= elapsed <= 4.65, elapsed
    assert not PATCH.search(page.locator("body").aria_snapshot())
    if reload_page:
        capture(page, button(page, "1"), "preview-target-counting-timed-en", evidence)
    return elapsed


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Hiện khu vườn")
    press(page, "Ẩn vườn và trả lời")
    press(page, "7")
    press(page, "Kiểm tra số đếm")
    expect(semantic_text(page, "Các ô mục tiêu · 2 + 1 + 3 = 6")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-target-counting-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1280, "height": 1150}, "light", english),
                    ("en-US", {"width": 1280, "height": 1150}, "light", functools.partial(timed, reload_page=False)),
                    ("en-US", {"width": 1280, "height": 1150}, "light", functools.partial(timed, reload_page=True)),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=ATT08",
                    )
                    elapsed = run(page, evidence)
                    if elapsed is not None:
                        print(f"Resumed garden hid after {elapsed:.2f}s.")
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 10 independent sums, 90/100, keyboard and touch entry, exact draft recovery, timed hide and Vietnamese review.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-attention-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-target-counting")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="ATT08", title="Target Counting", slug="target-counting")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

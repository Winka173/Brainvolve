"""Search every gear setting of each announced train with exact fractions and set a working one."""

import argparse
import functools
import itertools
import re
import threading
from fractions import Fraction
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page

SIZES = [8, 12, 16, 24, 36]
LANG = {
    "en": (r"^Make the last axle turn (\d+)(?:/(\d+))? turns (clockwise|anticlockwise)$", r"^Driver: (\d+) teeth",
           r"^(Driven|Driving) gear: (\d+) teeth$", "clockwise", "Idler before the last axle",
           lambda kind, t: f"{'Driven' if kind == 0 else 'Driving'} gear: {t} teeth"),
    "vi": (r"^Làm trục cuối quay (\d+)(?:/(\d+))? vòng (thuận chiều kim đồng hồ|ngược chiều kim đồng hồ)$",
           r"^Bánh dẫn: (\d+) răng", r"^(Bánh bị dẫn|Bánh dẫn tiếp): (\d+) răng$", "thuận chiều kim đồng hồ",
           "Bánh trung gian trước trục cuối",
           lambda kind, t: f"{'Bánh bị dẫn' if kind == 0 else 'Bánh dẫn tiếp'}: {t} răng"),
}


def texts(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())""")


def board(page, lang):
    target_re, driver_re, gear_re, cw, *_ = LANG[lang]
    target = driver = None
    gears = []
    headings = [h.inner_text().strip() for h in page.get_by_role("heading").all()]
    for t in texts(page) + headings:
        if m := re.match(target_re, t):
            target = (Fraction(int(m.group(1)), int(m.group(2) or 1)), m.group(3) == cw)
        if m := re.match(driver_re, t):
            driver = int(m.group(1))
        if m := re.match(gear_re, t):
            gears.append(int(m.group(2)))
    return target, driver, gears


def solve(target, driver, slots, wrong=False):
    axles = (slots + 1) // 2
    for combo in itertools.product(range(5), repeat=slots):
        for idler in (False, True):
            speed, current = Fraction(1), driver
            for a in range(axles):
                speed *= Fraction(current, SIZES[combo[2 * a]])
                if a < axles - 1:
                    current = SIZES[combo[2 * a + 1]]
            clockwise = (axles + idler) % 2 == 0
            hit = (speed, clockwise) == target
            if (not wrong and hit) or (wrong and not hit and idler):
                return list(combo), idler
    raise AssertionError("no setting")


def set_train(page, lang, combo, idler, keyboard=False, on_tap=None):
    *_, idler_label, name = LANG[lang]
    taps = 0
    for slot, want in enumerate(combo):
        while True:
            _, _, gears = board(page, lang)
            if gears[slot] == SIZES[want]:
                break
            # Several gears can share a label, so pick this slot's button by
            # its place among the gear buttons.
            gear = page.locator("flt-semantics[role=button]").filter(has_text=re.compile(LANG[lang][2])).nth(slot)
            if keyboard:
                gear.focus()
                page.keyboard.press("Enter")
                keyboard = False
            else:
                gear.click()
            # Wait until this slot shows the next size; labels can repeat
            # across slots, so read the slot itself.
            for _ in range(100):
                if board(page, lang)[2][slot] != gears[slot]:
                    break
                page.wait_for_timeout(50)
            assert board(page, lang)[2][slot] != gears[slot], (slot, gears)
            taps += 1
            if on_tap:
                on_tap(taps)
    switch = page.get_by_role("switch", name=idler_label).or_(page.get_by_role("checkbox", name=idler_label)).first
    if (switch.get_attribute("aria-checked") == "true") != idler:
        switch.click()
        expect(switch).to_have_attribute("aria-checked", "true" if idler else "false")


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 6):
        expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
        target, driver, gears = board(page, "en")
        assert target and driver and len(gears) == 5, (target, driver, gears)
        if index == 1:
            def recover(taps):
                if taps == 2:
                    page.wait_for_timeout(400)
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    capture(page, button(page, "Check gears"), "preview-gear-puzzle-recovered-en", evidence)
            set_train(page, "en", *solve(target, driver, len(gears), wrong=True), on_tap=recover)
        else:
            set_train(page, "en", *solve(target, driver, len(gears)), keyboard=index == 2)
        press(page, "Check gears")
        if index == 1:
            expect(page.get_by_role("heading", name=re.compile("^Not quite: the target was "))).to_be_visible()
        else:
            expect(page.get_by_role("heading", name="The gears turn as asked", exact=True)).to_be_visible()
        if index == 2:
            capture(page, button(page, "Next round"), "preview-gear-puzzle-correct-en", evidence)
        press(page, "Next round" if index < 5 else "See results")
    expect(semantic_text(page, "In-app score: 80/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-gear-puzzle-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    target, driver, gears = board(page, "vi")
    set_train(page, "vi", *solve(target, driver, len(gears)))
    press(page, "Kiểm tra bánh răng")
    expect(page.get_by_role("heading", name="Bánh răng quay đúng yêu cầu", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-gear-puzzle-practice-vi-dark", evidence)


def chrome(build_dir, evidence):
    handler = functools.partial(QuietHandler, directory=str(build_dir))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1300}, "light", english),
                    ("vi-VN", {"width": 393, "height": 1300}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=PRB13",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: five announced three-axle Advanced gear trains solved by exact-fraction "
                      "search over every setting, 80/100 after one deliberately wrong train, keyboard tap and exact "
                      "recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-problem-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-gear-puzzle")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PRB13", title="Gear Puzzle", slug="gear-puzzle")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

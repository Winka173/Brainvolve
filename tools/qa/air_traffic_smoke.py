"""Simulate every hold plan of each announced sky tick by tick and set a plan with no conflicts."""

import argparse
import functools
import itertools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page

STEPS = [(-1, 0), (0, 1), (1, 0), (0, -1)]
LANG = {
    "en": (r"^Aircraft ([A-Z]): enters row (\d+), column (\d+), flies (up|right|down|left), holds (\d+)$",
           ["up", "right", "down", "left"]),
    "vi": (r"^Máy bay ([A-Z]): vào hàng (\d+), cột (\d+), bay (lên|phải|xuống|trái), chờ (\d+)$",
           ["lên", "phải", "xuống", "trái"]),
}


def planes(page, lang):
    pattern, words = LANG[lang]
    found = {}
    for t in page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
            .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())"""):
        if m := re.match(pattern, t):
            found[m.group(1)] = ((int(m.group(2)) - 1, int(m.group(3)) - 1), words.index(m.group(4)), int(m.group(5)), t)
    return [found[k] for k in sorted(found)]


def timeline(start, heading, hold, size):
    dr, dc = STEPS[heading]
    r, c = start
    line, t = {}, hold
    while 0 <= r < size and 0 <= c < size:
        line[t] = (r, c)
        r, c, t = r + dr, c + dc, t + 1
    return line


def safe(ps, holds, size):
    lines = [timeline(p[0], p[1], h, size) for p, h in zip(ps, holds)]
    for a in range(len(lines)):
        for b in range(a + 1, len(lines)):
            for t, cell in lines[a].items():
                if lines[b].get(t) == cell:
                    return False
                if t - 1 in lines[a] and lines[b].get(t - 1) == cell and lines[b].get(t) == lines[a][t - 1]:
                    return False
    return True


def plans(ps, size, max_hold, want_safe):
    for holds in itertools.product(range(max_hold + 1), repeat=len(ps)):
        if safe(ps, holds, size) == want_safe and (want_safe or any(holds)):
            return list(holds)
    raise AssertionError("no plan")


def set_holds(page, lang, target, max_hold, keyboard=False, on_tap=None):
    taps = 0
    for i, want in enumerate(target):
        while True:
            label = planes(page, lang)[i][3]
            if planes(page, lang)[i][2] == want:
                break
            if keyboard:
                focus_with_tab(page, button(page, label))
                page.keyboard.press("Enter")
                keyboard = False
            else:
                press(page, label)
            expect(button(page, label)).to_have_count(0)
            taps += 1
            if on_tap:
                on_tap(taps)


def english(page, evidence, size=7, max_hold=3):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 5):
        expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
        ps = planes(page, "en")
        assert len(ps) == 5, ps
        if index == 1:
            def recover(taps):
                if taps == 1:
                    page.wait_for_timeout(400)
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    capture(page, button(page, "Release aircraft"), "preview-air-traffic-recovered-en", evidence)
            set_holds(page, "en", plans(ps, size, max_hold, False), max_hold, on_tap=recover)
            press(page, "Release aircraft")
            expect(page.get_by_role("heading", name="Two aircraft met", exact=True)).to_be_visible()
        else:
            set_holds(page, "en", plans(ps, size, max_hold, True), max_hold, keyboard=index == 2)
            expect(page.get_by_text("No conflicts", exact=True).first).to_be_visible()
            press(page, "Release aircraft")
            expect(page.get_by_role("heading", name="Every aircraft crossed safely", exact=True)).to_be_visible()
            if index == 2:
                capture(page, button(page, "Next round"), "preview-air-traffic-correct-en", evidence)
        press(page, "Next round" if index < 4 else "See results")
    expect(semantic_text(page, "In-app score: 75/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-air-traffic-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    ps = planes(page, "vi")
    set_holds(page, "vi", plans(ps, 3, 1, True), 1)
    press(page, "Cho máy bay xuất phát")
    expect(page.get_by_role("heading", name="Mọi máy bay đã bay qua an toàn", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-air-traffic-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=MUL03",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: three announced five-aircraft Advanced skies cleared by hold plans found "
                      "through independent tick-by-tick simulation, 75/100 after one deliberately conflicting plan, "
                      "keyboard tap and exact recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-multitask-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-air-traffic")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MUL03", title="Air Traffic", slug="air-traffic")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

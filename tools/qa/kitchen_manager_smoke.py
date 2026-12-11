"""Search every station plan of each announced service and assign one that gets every order out on time."""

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

LANG = {
    "en": r"^Order (\d+): (\d+) min, due by (\d+) · station ([A-Z]) · ready at (\d+), (late|on time)$",
    "vi": r"^Đơn (\d+): (\d+) phút, hạn (\d+) · quầy ([A-Z]) · xong lúc (\d+), (trễ|kịp giờ)$",
}


def orders(page, lang):
    found = {}
    for t in page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
            .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())"""):
        if m := re.match(LANG[lang], t):
            found[int(m.group(1)) - 1] = (int(m.group(2)), int(m.group(3)), ord(m.group(4)) - 65, t)
    return [found[i] for i in sorted(found)]


def on_time(os_, plan, stations):
    for s in range(stations):
        clock = 0
        for (prep, due, _, _), p in zip(os_, plan):
            if p == s:
                clock += prep
                if clock > due:
                    return False
    return True


def find_plan(os_, stations, good=True):
    for plan in itertools.product(range(stations), repeat=len(os_)):
        if on_time(os_, plan, stations) == good and (good or any(plan)):
            return list(plan)
    raise AssertionError("no plan")


def assign(page, lang, plan, stations, keyboard=False, on_tap=None):
    taps = 0
    for i, want in enumerate(plan):
        while True:
            current = orders(page, lang)[i]
            if current[2] == want:
                break
            label = current[3]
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


def english(page, evidence, stations=3):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 5):
        expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
        os_ = orders(page, "en")
        assert len(os_) == 7, os_
        if index == 1:
            def recover(taps):
                if taps == 1:
                    page.wait_for_timeout(400)
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    capture(page, button(page, "Serve orders"), "preview-kitchen-manager-recovered-en", evidence)
            assign(page, "en", find_plan(os_, stations, good=False), stations, on_tap=recover)
            press(page, "Serve orders")
            expect(page.get_by_role("heading", name=re.compile(r"^\d+ orders? (was|were) late$"))).to_be_visible()
        else:
            assign(page, "en", find_plan(os_, stations), stations, keyboard=index == 2)
            press(page, "Serve orders")
            expect(page.get_by_role("heading", name="Every order was on time", exact=True)).to_be_visible()
            if index == 2:
                capture(page, button(page, "Next round"), "preview-kitchen-manager-correct-en", evidence)
        press(page, "Next round" if index < 4 else "See results")
    expect(semantic_text(page, "In-app score: 75/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-kitchen-manager-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    os_ = orders(page, "vi")
    assign(page, "vi", find_plan(os_, 2), 2)
    press(page, "Phục vụ")
    expect(page.get_by_role("heading", name="Mọi đơn đều kịp giờ", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-kitchen-manager-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=MUL05",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: three announced seven-order Advanced services served on time by plans "
                      "found through exhaustive search, 75/100 after one deliberately late plan, keyboard tap and exact "
                      "recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-multitask-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-kitchen-manager")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MUL05", title="Kitchen Manager", slug="kitchen-manager")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

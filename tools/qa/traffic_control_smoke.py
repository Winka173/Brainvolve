"""Find a signal plan for each announced crossing by exhaustive simulation and run it step by step."""

import argparse
import functools
import itertools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from color_rush_smoke import announced
from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page

LANG = {
    "en": ("Car arrivals: ", r"(\w+) at steps ([\d, ]+|none)", ["North", "East", "South", "West"],
           r"Step (\d+) of (\d+) · waiting: .* · limit (\d+)", ("Green north and south", "Green east and west")),
    "vi": ("Lịch xe đến: ", r"(\w+) ở bước ([\d, ]+|không có)", ["Bắc", "Đông", "Nam", "Tây"],
           r"Bước (\d+)/(\d+) · đang chờ: .* · giới hạn (\d+)", ("Xanh bắc và nam", "Xanh đông và tây")),
}


def scenario(page, lang):
    prefix, lane_re, names, status_re, _ = LANG[lang]
    text = announced(page, prefix)
    status = next(m for t in page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())""") if (m := re.search(status_re, t)))
    ticks, capacity = int(status.group(2)), int(status.group(3))
    arrivals = [[0] * 4 for _ in range(ticks)]
    for lane, steps in re.findall(lane_re, text):
        for step in re.findall(r"\d+", steps):
            arrivals[int(step) - 1][names.index(lane)] = 1
    return arrivals, capacity, int(status.group(1))


def plan(arrivals, capacity):
    for combo in itertools.product([0, 1], repeat=len(arrivals)):
        q = [0, 0, 0, 0]
        ok = True
        for t, phase in enumerate(combo):
            for lane in range(4):
                q[lane] += arrivals[t][lane]
                if q[lane] > capacity:
                    ok = False
                if lane % 2 == phase and q[lane]:
                    q[lane] -= 1
        if ok and not any(q):
            return list(combo)
    raise AssertionError("no plan")


def run_plan(page, lang, steps, start=0, keyboard=False, limit=None):
    buttons = LANG[lang][4]
    for i, phase in enumerate(steps[start:limit]):
        label = buttons[phase]
        if keyboard and i == 0:
            focus_with_tab(page, button(page, label))
            page.keyboard.press("Enter")
        else:
            press(page, label)
        if start + i + 1 < len(steps):
            done = start + i + 1
            word = "Step" if lang == "en" else "Bước"
            sep = " of " if lang == "en" else "/"
            expect(page.get_by_text(re.compile(rf"^{word} {done}{sep}")).first).to_be_visible()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 5):
        expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
        arrivals, capacity, _ = scenario(page, "en")
        steps = plan(arrivals, capacity)
        if index == 1:
            run_plan(page, "en", steps, limit=3)
            page.wait_for_timeout(400)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(page.get_by_text(re.compile(r"^Step 3 of ")).first).to_be_visible()
            capture(page, button(page, "Give up this level"), "preview-traffic-control-recovered-en", evidence)
            press(page, "Give up this level")
            expect(page.get_by_role("heading", name="Cars are still waiting", exact=True)).to_be_visible()
        else:
            run_plan(page, "en", steps, keyboard=index == 2)
            expect(page.get_by_role("heading", name="Every lane is clear", exact=True)).to_be_visible()
            if index == 2:
                capture(page, button(page, "Next round"), "preview-traffic-control-correct-en", evidence)
        press(page, "Next round" if index < 4 else "See results")
    expect(semantic_text(page, "In-app score: 75/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-traffic-control-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    arrivals, capacity, _ = scenario(page, "vi")
    run_plan(page, "vi", plan(arrivals, capacity))
    expect(page.get_by_role("heading", name="Mọi làn đã thông", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-traffic-control-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=PRB12",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: three announced ten-step Advanced crossings cleared by plans found "
                      "through exhaustive simulation, one given up after a mid-scenario reload restored it, keyboard "
                      "step, 75/100.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-problem-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-traffic-control")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PRB12", title="Traffic Control", slug="traffic-control")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

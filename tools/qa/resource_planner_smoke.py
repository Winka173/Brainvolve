"""Find a feasible plan for each announced board by backtracking, then tap every door to its helper."""

import argparse
import functools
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
    "en": (r"^Helper (\d+) carries (.+), has (\d+) of (\d+) doors$",
           r"^Door (\d+) needs (.+?), given to (nobody|Helper \d+)$", "nobody", "Helper {}"),
    "vi": (r"^Người (\d+) giữ (.+), đã nhận (\d+)/(\d+) cửa$",
           r"^Cửa (\d+) cần (.+?), giao cho (chưa ai|Người \d+)$", "chưa ai", "Người {}"),
}


def labels(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())""")


def board(page, lang):
    helper_re, door_re, nobody, _ = LANG[lang]
    helpers, doors = {}, {}
    for label in labels(page):
        m = re.match(helper_re, label)
        if m:
            helpers[int(m.group(1)) - 1] = (set(m.group(2).split(", ")), int(m.group(4)))
        m = re.match(door_re, label)
        if m:
            given = None if m.group(3) == nobody else int(m.group(3).split()[-1]) - 1
            doors[int(m.group(1)) - 1] = (m.group(2), given, label)
    return [helpers[i] for i in sorted(helpers)], [doors[i] for i in sorted(doors)]


def plan(helpers, doors):
    used = [0] * len(helpers)
    out = []

    def go(d):
        if d == len(doors):
            return True
        for h, (keys, load) in enumerate(helpers):
            if doors[d][0] in keys and used[h] < load:
                used[h] += 1
                out.append(h)
                if go(d + 1):
                    return True
                out.pop()
                used[h] -= 1
        return False

    assert go(0), (helpers, doors)
    return out


def assign(page, lang, door, helper, keyboard=False):
    _, _, _, name = LANG[lang]
    while True:
        _, doors = board(page, lang)
        if doors[door][1] == helper:
            return
        label = doors[door][2]
        if keyboard:
            focus_with_tab(page, button(page, label))
            page.keyboard.press("Enter")
            keyboard = False
        else:
            press(page, label)
        expect(button(page, label)).to_have_count(0)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    wrong_done = captured = False
    for index in range(1, 6):
        expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
        helpers, doors = board(page, "en")
        target = plan(helpers, doors)
        for door, helper in enumerate(target):
            assign(page, "en", door, helper, keyboard=index == 2 and door == 0)
            if index == 1 and door == 2:
                page.wait_for_timeout(400)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                capture(page, button(page, "Clear plan"), "preview-resource-planner-recovered-en", evidence)
        missed = False
        if not wrong_done:
            # Move one door onto a helper who is already full, in the first
            # round where some door can be moved that way.
            used = [target.count(h) for h in range(len(helpers))]
            move = next(((d, h) for d in range(len(doors)) for h, (keys, load) in enumerate(helpers)
                         if h != target[d] and doors[d][0] in keys and used[h] == load), None)
            if move:
                assign(page, "en", *move)
                wrong_done = missed = True
        _, now = board(page, "en")
        assert now and all(d[1] is not None for d in now), (index, target, [d[2] for d in now])
        press(page, "Check plan")
        heading = "That plan does not work" if missed else "Every door is opened"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if not missed and wrong_done and not captured:
            captured = True
            capture(page, button(page, "Next round" if index < 5 else "See results"),
                    "preview-resource-planner-correct-en", evidence)
        press(page, "Next round" if index < 5 else "See results")
    assert wrong_done
    expect(semantic_text(page, "In-app score: 80/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-resource-planner-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    helpers, doors = board(page, "vi")
    for door, helper in enumerate(plan(helpers, doors)):
        assign(page, "vi", door, helper)
    press(page, "Kiểm tra kế hoạch")
    expect(page.get_by_role("heading", name="Mọi cửa đã được mở", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-resource-planner-practice-vi-dark", evidence)


def chrome(build_dir, evidence):
    handler = functools.partial(QuietHandler, directory=str(build_dir))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1400}, "light", english),
                    ("vi-VN", {"width": 393, "height": 1300}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=PRB07",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: five announced Advanced plans of eight doors and five helpers found by "
                      "independent backtracking and tapped into place, 80/100 after one deliberately overloaded "
                      "helper, keyboard tap and exact recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-problem-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-resource-planner")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PRB07", title="Resource Planner", slug="resource-planner")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

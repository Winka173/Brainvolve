"""Search a surviving service plan for each announced shift and run it tick by tick."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page

LANG = {
    "en": (r"^Subsystem ([A-Z]): load (\d+) of (\d+), rises (\d+) per tick$", r"^Tick (\d+) of (\d+)$", "Service {}"),
    "vi": (r"^Hệ thống ([A-Z]): tải (\d+)/(\d+), tăng (\d+) mỗi nhịp$", r"^Nhịp (\d+)/(\d+)$", "Bảo trì {}"),
}


def texts(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())""")


def room(page, lang):
    sys_re, tick_re, _ = LANG[lang]
    systems, tick, total = {}, None, None
    for t in texts(page):
        if m := re.match(sys_re, t):
            systems[m.group(1)] = (int(m.group(2)), int(m.group(3)), int(m.group(4)))
        if (m := re.match(tick_re, t)) and tick is None:
            tick, total = int(m.group(1)), int(m.group(2))
    return [systems[k] for k in sorted(systems)], tick, total


def plan(systems, ticks_left):
    dead = set()
    picks = []

    def go(t, loads):
        if t == ticks_left:
            return True
        key = (t, tuple(loads))
        if key in dead:
            return False
        for pick in range(len(systems)):
            nxt = [0 if i == pick else loads[i] + systems[i][2] for i in range(len(systems))]
            if any(nxt[i] >= systems[i][1] for i in range(len(systems))):
                continue
            picks.append(pick)
            if go(t + 1, nxt):
                return True
            picks.pop()
        dead.add(key)
        return False

    assert go(0, [s[0] for s in systems]), systems
    return picks


def serve(page, lang, picks, keyboard=False, on_tick=None):
    fmt = LANG[lang][2]
    for i, pick in enumerate(picks):
        _, tick, total = room(page, lang)
        label = fmt.format(chr(65 + pick))
        if keyboard and i == 0:
            button(page, label).focus()
            page.keyboard.press("Enter")
        else:
            press(page, label)
        if tick + 1 < total:
            pattern = rf"^Tick {tick + 1} of " if lang == "en" else rf"^Nhịp {tick + 1}/"
            expect(page.get_by_text(re.compile(pattern)).first).to_be_attached()
        if on_tick:
            on_tick(i + 1)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 4):
        expect(semantic_text(page, f"Round {index} of 3")).to_be_visible()
        systems, tick, total = room(page, "en")
        assert len(systems) == 4 and total == 12, (systems, total)
        if index == 1:
            # Take turns until something overloads; the generator rules out
            # that plan surviving.
            failed = page.get_by_role("heading", name="A subsystem overloaded: undo a tick", exact=True)
            for t in range(total):
                press(page, f"Service {chr(65 + t % 4)}")
                # Wait until this tick is applied: either it overloaded or
                # the tick counter moved on.
                expect(failed.or_(page.get_by_text(re.compile(rf"^Tick {t + 1} of "))).first).to_be_attached()
                if failed.count():
                    break
            expect(page.get_by_role("heading", name="A subsystem overloaded: undo a tick", exact=True)).to_be_visible()
            page.wait_for_timeout(400)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(page.get_by_role("heading", name="A subsystem overloaded: undo a tick", exact=True)).to_be_visible()
            capture(page, button(page, "Give up this level"), "preview-control-center-recovered-en", evidence)
            press(page, "Give up this level")
            expect(page.get_by_role("heading", name="Level left unsolved", exact=True)).to_be_visible()
        else:
            serve(page, "en", plan(systems, total), keyboard=index == 2)
            expect(page.get_by_role("heading", name="Every subsystem kept running", exact=True)).to_be_visible()
            if index == 2:
                capture(page, button(page, "Next round"), "preview-control-center-correct-en", evidence)
        press(page, "Next round" if index < 3 else "See results")
    expect(semantic_text(page, "In-app score: 67/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-control-center-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    systems, tick, total = room(page, "vi")
    serve(page, "vi", plan(systems, total))
    expect(page.get_by_role("heading", name="Mọi hệ thống vẫn hoạt động", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-control-center-practice-vi-dark", evidence)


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
                    ("vi-VN", {"width": 393, "height": 1200}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MUL10",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: two announced four-subsystem Advanced shifts kept running by plans "
                      "found through independent search, a round-robin shift overloaded and recovered after reload, "
                      "keyboard service, 67/100.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-multitask-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-control-center")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MUL10", title="Control Center", slug="control-center")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

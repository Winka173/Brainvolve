"""Simulate each announced circuit for every switch setting and set the switches to one that works."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, start_page, press

LANG = {
    "en": (r"^Lamp (\d+) shows (\w+), must be (on|off), now (on|off)$", r"^Switch ([A-Z]): (on|off)$", "on"),
    "vi": (r"^Đèn (\d+) theo (\w+), cần (bật|tắt), đang (bật|tắt)$", r"^Công tắc ([A-Z]): (bật|tắt)$", "bật"),
}


def texts(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())""")


def board(page, lang):
    lamp_re, switch_re, on_word = LANG[lang]
    gates, lamps, switches = {}, [], {}
    for t in texts(page):
        m = re.match(r"^(G\d+) = (NOT (\w+)|(\w+) (AND|OR|XOR) (\w+))$", t)
        if m:
            gates[m.group(1)] = ("NOT", m.group(3)) if m.group(3) else (m.group(5), m.group(4), m.group(6))
        m = re.match(lamp_re, t)
        if m:
            lamps.append((m.group(2), m.group(3) == on_word))
        m = re.match(switch_re, t)
        if m:
            switches[m.group(1)] = (m.group(2) == on_word, t)
    return gates, sorted(set(lamps)), switches


def evaluate(gates, setting):
    values = dict(setting)
    for name in sorted(gates, key=lambda g: int(g[1:])):
        g = gates[name]
        if g[0] == "NOT":
            values[name] = not values[g[1]]
        else:
            a, b = values[g[1]], values[g[2]]
            values[name] = {"AND": a and b, "OR": a or b, "XOR": a != b}[g[0]]
    return values


def settings(gates, lamps, switches):
    names = sorted(switches)
    good, bad = [], []
    for combo in itertools.product([False, True], repeat=len(names)):
        setting = dict(zip(names, combo))
        values = evaluate(gates, setting)
        (good if all(values[w] == want for w, want in lamps) else bad).append(setting)
    return good, bad


def set_switches(page, lang, want, keyboard=False, on_tap=None):
    taps = 0
    for name in sorted(want):
        _, _, switches = board(page, lang)
        state, label = switches[name]
        if state == want[name]:
            continue
        chip = page.get_by_role("checkbox", name=label, exact=True).first
        if keyboard:
            chip.focus()
            page.keyboard.press("Space")
            keyboard = False
        else:
            chip.click()
        expect(page.get_by_role("checkbox", name=label, exact=True)).to_have_count(0)
        taps += 1
        if on_tap:
            on_tap(taps)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        gates, lamps, switches = board(page, "en")
        good, bad = settings(gates, lamps, switches)
        assert good and lamps and gates, (gates, lamps)
        if index == 1:
            def recover(taps):
                if taps == 1:
                    page.wait_for_timeout(400)
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    capture(page, button(page, "Check circuit"), "preview-circuit-puzzle-recovered-en", evidence)
            wrong = next(s for s in bad if any(s.values()))
            set_switches(page, "en", wrong, on_tap=recover)
        else:
            set_switches(page, "en", good[0], keyboard=index == 2)
        press(page, "Check circuit")
        heading = "A lamp is wrong" if index == 1 else "Every lamp is right"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 2:
            capture(page, button(page, "Next round"), "preview-circuit-puzzle-correct-en", evidence)
        press(page, "Next round" if index < 6 else "See results")
    expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-circuit-puzzle-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    gates, lamps, switches = board(page, "vi")
    good, _ = settings(gates, lamps, switches)
    set_switches(page, "vi", good[0])
    press(page, "Kiểm tra mạch")
    expect(page.get_by_role("heading", name="Mọi đèn đều đúng", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-circuit-puzzle-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=PRB10",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: six announced five-gate Advanced circuits simulated for every "
                      "switch setting and set to a working one, 83/100 after one deliberately wrong setting, "
                      "keyboard toggle and exact recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-problem-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-circuit-puzzle")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PRB10", title="Circuit Puzzle", slug="circuit-puzzle")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

"""Plan each announced yard with the fewest switch flips, then flip and dispatch every train."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, start_page, press

LANG = {
    "en": (r"^Platform (\d+), (.+), (free|taken)$", r"^Switch (\d+): (left|right)$", "right",
           r"^Waiting: (.*)$", "Dispatch train", r"· (\d+) flips · (\d+) left$"),
    "vi": (r"^Sân ga (\d+), (.+), (trống|đã có tàu)$", r"^Ghi (\d+): (trái|phải)$", "phải",
           r"^Đang chờ: (.*)$", "Cho tàu chạy", r"· (\d+) lần gạt · còn (\d+)$"),
}


def texts(page):
    return page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())""")


def yard(page, lang):
    plat_re, sw_re, right, queue_re, *_ = LANG[lang]
    platforms, switches, queue = {}, {}, None
    for t in texts(page):
        if m := re.match(plat_re, t):
            platforms[int(m.group(1)) - 1] = m.group(2)
        if m := re.match(sw_re, t):
            switches[int(m.group(1)) - 1] = (m.group(2) == right, t)
        if (m := re.match(queue_re, t)) and queue is None:
            queue = [q for q in m.group(1).split(", ") if q]
    return [platforms[i] for i in sorted(platforms)], switches, queue


def path(platform, depth):
    out, node = {}, 0
    for level in range(depth - 1, -1, -1):
        right = platform >> level & 1 == 1
        out[node] = right
        node = 2 * node + (2 if right else 1)
    return out


def plan(platforms, trains):
    depth = (len(platforms)).bit_length() - 1
    best = [1 << 30, None]

    def go(t, on, chosen, cost):
        if cost >= best[0]:
            return
        if t == len(trains):
            best[:] = [cost, list(chosen)]
            return
        for p, colour in enumerate(platforms):
            if colour != trains[t] or p in chosen:
                continue
            nxt, extra = dict(on), 0
            for s, state in path(p, depth).items():
                if nxt.get(s, False) != state:
                    extra += 1
                nxt[s] = state
            go(t + 1, nxt, chosen + [p], cost + extra)

    go(0, {}, [], 0)
    return best[1], depth


def flip_to(page, lang, want):
    for s, state in sorted(want.items()):
        _, switches, _ = yard(page, lang)
        current, label = switches[s]
        if current != state:
            page.get_by_role("checkbox", name=label, exact=True).first.click()
            expect(page.get_by_role("checkbox", name=label, exact=True)).to_have_count(0)


def run_yard(page, lang, keyboard=False, on_dispatch=None, wrong=False):
    platforms, _, queue = yard(page, lang)
    chosen, depth = plan(platforms, queue)
    dispatch = LANG[lang][4]
    for i, p in enumerate(chosen):
        if wrong and i == 0:
            p = next(q for q, c in enumerate(platforms) if c != queue[0])
        flip_to(page, lang, path(p, depth))
        if keyboard and i == 0:
            button(page, dispatch).focus()
            page.keyboard.press("Enter")
        else:
            press(page, dispatch)
        if wrong:
            return
        if i + 1 < len(chosen):
            remaining = ", ".join(queue[i + 1:])
            prefix = "Waiting: " if lang == "en" else "Đang chờ: "
            expect(page.get_by_text(prefix + remaining, exact=True).first).to_be_attached()
        if on_dispatch:
            on_dispatch(i + 1)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 4):
        expect(semantic_text(page, f"Round {index} of 3")).to_be_visible()
        if index == 1:
            run_yard(page, "en", wrong=True)
            expect(page.get_by_role("heading", name="That platform was wrong or taken", exact=True)).to_be_visible()
            page.wait_for_timeout(400)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(page.get_by_role("heading", name="That platform was wrong or taken", exact=True)).to_be_visible()
            capture(page, button(page, "Give up this level"), "preview-train-dispatcher-recovered-en", evidence)
            press(page, "Give up this level")
            expect(page.get_by_role("heading", name="Level left unsolved", exact=True)).to_be_visible()
        else:
            run_yard(page, "en", keyboard=index == 2)
            expect(page.get_by_role("heading", name="Every train is parked", exact=True)).to_be_visible()
            if index == 2:
                capture(page, button(page, "Next round"), "preview-train-dispatcher-correct-en", evidence)
        press(page, "Next round" if index < 3 else "See results")
    expect(semantic_text(page, "In-app score: 67/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-train-dispatcher-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    run_yard(page, "vi")
    expect(page.get_by_role("heading", name="Mọi tàu đã vào ga", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-train-dispatcher-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=MUL04",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: two announced eight-train Advanced yards cleared within zero-slack flip "
                      "budgets by an independent fewest-flip plan, one wrong dispatch recovered after reload and given "
                      "up, keyboard dispatch, 67/100.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-multitask-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-train-dispatcher")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MUL04", title="Train Dispatcher", slug="train-dispatcher")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

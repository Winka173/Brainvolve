"""Solve each announced bridge map by backtracking under the puzzle rules, then tap every bridge in."""

import argparse
import functools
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
    "en": ("Island A at row ", r"Island ([A-Z]) at row (\d+), column (\d+) needs (\d+), has (\d+)",
           r"^([A-Z]) to ([A-Z]): (no bridge|1 bridge|2 bridges)$", {"no bridge": 0, "1 bridge": 1, "2 bridges": 2},
           lambda a, b, n: f"{a} to {b}: " + ["no bridge", "1 bridge", "2 bridges"][n]),
    "vi": ("Đảo A ở hàng ", r"Đảo ([A-Z]) ở hàng (\d+), cột (\d+) cần (\d+), có (\d+)",
           r"^([A-Z]) đến ([A-Z]): (\d) cầu$", None,
           lambda a, b, n: f"{a} đến {b}: {n} cầu"),
}


def board(page, lang):
    prefix, island_re, link_re, words, _ = LANG[lang]
    text = prefix + announced(page, prefix)
    islands = {name: ((int(r), int(c)), int(need)) for name, r, c, need, _ in re.findall(island_re, text)}
    labels = page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())""")
    links = []
    for label in labels:
        m = re.match(link_re, label)
        if m:
            count = words[m.group(3)] if words else int(m.group(3))
            links.append((m.group(1), m.group(2), count))
    return islands, links


def span(a, b):
    if a[0] == b[0]:
        return {(a[0], c) for c in range(min(a[1], b[1]) + 1, max(a[1], b[1]))}
    return {(r, a[1]) for r in range(min(a[0], b[0]) + 1, max(a[0], b[0]))}


def solve(islands, links):
    counts = [0] * len(links)
    degree = {name: 0 for name in islands}

    def joined():
        start = next(iter(islands))
        seen, stack = {start}, [start]
        while stack:
            i = stack.pop()
            for k, (a, b, _) in enumerate(links):
                if counts[k] and i in (a, b):
                    o = b if i == a else a
                    if o not in seen:
                        seen.add(o)
                        stack.append(o)
        return len(seen) == len(islands)

    def go(k):
        if k == len(links):
            return all(degree[n] == islands[n][1] for n in islands) and joined()
        a, b, _ = links[k]
        for n in range(3):
            if degree[a] + n > islands[a][1] or degree[b] + n > islands[b][1]:
                break
            if n and any(counts[j] and span(islands[links[j][0]][0], islands[links[j][1]][0])
                         & span(islands[a][0], islands[b][0]) for j in range(k)):
                break
            counts[k] = n
            degree[a] += n
            degree[b] += n
            if go(k + 1):
                return True
            degree[a] -= n
            degree[b] -= n
        counts[k] = 0
        return False

    assert go(0), (islands, links)
    return counts


def build(page, lang, target, keyboard=False, on_tap=None):
    *_, name = LANG[lang]
    taps = 0
    for k, want in enumerate(target):
        while True:
            _, links = board(page, lang)
            a, b, have = links[k]
            if have == want:
                break
            label = name(a, b, have)
            if keyboard:
                focus_with_tab(page, button(page, label))
                page.keyboard.press("Enter")
                keyboard = False
            else:
                press(page, label)
            expect(button(page, name(a, b, (have + 1) % 3))).to_have_count(1)
            taps += 1
            if on_tap:
                on_tap(taps)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 6):
        expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
        islands, links = board(page, "en")
        target = solve(islands, links)
        if index == 1:
            def recover(taps):
                if taps == 3:
                    page.wait_for_timeout(400)
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    capture(page, button(page, "Check bridges"), "preview-bridge-builder-recovered-en", evidence)
            wrong = list(target)
            first = next(k for k, n in enumerate(wrong) if n)
            wrong[first] -= 1
            build(page, "en", wrong, on_tap=recover)
        else:
            build(page, "en", target, keyboard=index == 2)
        press(page, "Check bridges")
        heading = "Those bridges break a rule" if index == 1 else "Every island is linked"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 2:
            capture(page, button(page, "Next round"), "preview-bridge-builder-correct-en", evidence)
        press(page, "Next round" if index < 5 else "See results")
    expect(semantic_text(page, "In-app score: 80/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-bridge-builder-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    islands, links = board(page, "vi")
    build(page, "vi", solve(islands, links))
    press(page, "Kiểm tra cầu")
    expect(page.get_by_role("heading", name="Mọi đảo đã được nối", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-bridge-builder-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=PRB09",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: five announced nine-island Advanced maps solved by independent "
                      "backtracking under the bridge rules and tapped in, 80/100 after one deliberately missing "
                      "bridge, keyboard tap and exact recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-problem-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-bridge-builder")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PRB09", title="Bridge Builder", slug="bridge-builder")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

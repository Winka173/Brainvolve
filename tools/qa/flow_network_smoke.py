"""Solve each announced flow board with an independent path search, then draw every path by taps."""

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
    "en": (r"^Row (\d+), column (\d+): (.+)$", r"^(.+) end$", "Row {}, column {}: {}"),
    "vi": (r"^Hàng (\d+), cột (\d+): (.+)$", r"^đầu (.+)$", "Hàng {}, cột {}: {}"),
}


def board(page, lang):
    pattern, end_re, _ = LANG[lang]
    labels = page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent)""")
    cells, ends = {}, {}
    for label in labels:
        match = re.match(pattern, label)
        if match:
            r, c, state = match.groups()
            cell = (int(r) - 1, int(c) - 1)
            cells[cell] = state
            end = re.match(end_re, state)
            if end:
                ends.setdefault(end.group(1), []).append(cell)
    n = max(r for r, _ in cells) + 1
    return n, cells, ends


def search(n, ends):
    pairs = sorted(ends.items(), key=lambda kv: abs(kv[1][0][0] - kv[1][1][0]) + abs(kv[1][0][1] - kv[1][1][1]))
    blocked = {cell for _, (a, b) in pairs for cell in (a, b)}
    taken = set()
    found = {}

    def paths(a, b, limit):
        stack = [(a, [a])]
        while stack:
            cell, path = stack.pop()
            if len(path) > limit:
                continue
            r, c = cell
            for nxt in [(r - 1, c), (r, c + 1), (r + 1, c), (r, c - 1)]:
                if not (0 <= nxt[0] < n and 0 <= nxt[1] < n) or nxt in path:
                    continue
                if nxt == b:
                    yield path + [b]
                elif nxt not in blocked and nxt not in taken:
                    stack.append((nxt, path + [nxt]))

    def place(i):
        if i == len(pairs):
            return True
        name, (a, b) = pairs[i]
        for limit in range(2, n * n + 1):
            for path in paths(a, b, limit):
                if len(path) != limit:
                    continue
                taken.update(path[1:-1])
                found[name] = path
                if place(i + 1):
                    return True
                taken.difference_update(path[1:-1])
            if limit > 14:
                break
        return False

    assert place(0), ends
    return found


def draw(page, lang, wrong=False, keyboard=False, on_tap=None):
    _, _, fmt = LANG[lang]
    n, _, ends = board(page, lang)
    solution = search(n, ends)
    taps = 0
    for index, (name, path) in enumerate(solution.items()):
        cells = path[:-1] if wrong and index == 0 else path
        for cell in cells:
            _, current, _ = board(page, lang)
            label = fmt.format(cell[0] + 1, cell[1] + 1, current[cell])
            if keyboard:
                focus_with_tab(page, button(page, label))
                page.keyboard.press("Enter")
                keyboard = False
            else:
                press(page, label)
            if not current[cell].endswith("end") and not current[cell].startswith("đầu"):
                expect(button(page, label)).to_have_count(0)
            taps += 1
            if on_tap:
                on_tap(taps)
    return len(solution)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 6):
        expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
        if index == 1:
            def recover(taps):
                if taps == 4:
                    page.wait_for_timeout(400)
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    capture(page, button(page, "Check paths"), "preview-flow-network-recovered-en", evidence)
            draw(page, "en", wrong=True, on_tap=recover)
        else:
            pairs = draw(page, "en", keyboard=index == 2)
            expect(page.get_by_text(re.compile(f"^{pairs} of {pairs} pairs joined"))).to_have_count(1)
        press(page, "Check paths")
        heading = "Some pairs are not joined" if index == 1 else "Every pair is joined"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 2:
            capture(page, button(page, "Next round"), "preview-flow-network-correct-en", evidence)
        press(page, "Next round" if index < 5 else "See results")
    expect(semantic_text(page, "In-app score: 80/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-flow-network-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    draw(page, "vi")
    press(page, "Kiểm tra đường")
    expect(page.get_by_role("heading", name="Mọi cặp đã được nối", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-flow-network-practice-vi-dark", evidence)


def chrome(build_dir, evidence):
    handler = functools.partial(QuietHandler, directory=str(build_dir))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1100}, "light", english),
                    ("vi-VN", {"width": 393, "height": 1000}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=PRB04",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: five announced 7x7 Advanced boards solved by an independent path "
                      "search and drawn by taps, 80/100 after one deliberately unfinished path, keyboard tap and "
                      "exact recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-problem-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-flow-network")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PRB04", title="Flow Network", slug="flow-network")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

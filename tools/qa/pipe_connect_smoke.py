"""Solve each announced pipe board by backtracking over rotations, then turn every tile into place."""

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
    "en": (r"^Row (\d+), column (\d+): opens (.+), (joined|not joined)$", ["up", "right", "down", "left"], "Row {}, column {}: opens {}, {}"),
    "vi": (r"^Hàng (\d+), cột (\d+): mở (.+), (đã nối|chưa nối)$", ["lên", "phải", "xuống", "trái"], "Hàng {}, cột {}: mở {}, {}"),
}


def tiles(page, lang):
    pattern, words, _ = LANG[lang]
    labels = page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => n.getAttribute('aria-label') || n.textContent)""")
    found = {}
    for label in labels:
        match = re.match(pattern, label)
        if match:
            r, c, opens, state = match.groups()
            found[(int(r) - 1, int(c) - 1)] = (frozenset(words.index(w) for w in opens.split(", ")), state)
    n = max(r for r, _ in found) + 1
    return n, found


def rotate(sides):
    return frozenset((s + 1) % 4 for s in sides)


def solve(n, start):
    choice = {}

    def fits(r, c, o):
        if (r == 0 and 0 in o) or (c == 0 and 3 in o) or (r == n - 1 and 2 in o) or (c == n - 1 and 1 in o):
            return False
        if r > 0 and ((2 in choice[(r - 1, c)]) != (0 in o)):
            return False
        if c > 0 and ((1 in choice[(r, c - 1)]) != (3 in o)):
            return False
        return True

    def joined():
        seen, stack = {(0, 0)}, [(0, 0)]
        while stack:
            r, c = stack.pop()
            for side, (dr, dc) in enumerate([(-1, 0), (0, 1), (1, 0), (0, -1)]):
                nxt = (r + dr, c + dc)
                if side in choice[(r, c)] and nxt in choice and nxt not in seen:
                    seen.add(nxt)
                    stack.append(nxt)
        return len(seen) == n * n

    cells = [(r, c) for r in range(n) for c in range(n)]

    def place(i):
        if i == len(cells):
            return joined()
        r, c = cells[i]
        o, tried = start[(r, c)], set()
        for _ in range(4):
            if o not in tried and fits(r, c, o):
                tried.add(o)
                choice[(r, c)] = o
                if place(i + 1):
                    return True
            tried.add(o)
            o = rotate(o)
        choice.pop((r, c), None)
        return False

    assert place(0)
    return choice


def build(page, lang, wrong=False, keyboard=False, on_tap=None):
    _, words, fmt = LANG[lang]
    n, found = tiles(page, lang)
    solution = solve(n, {cell: tile[0] for cell, tile in found.items()})
    if wrong:
        cell = next(c for c, o in solution.items() if rotate(rotate(o)) != o)
        solution[cell] = rotate(solution[cell])
    taps = 0
    for cell in sorted(found):
        while True:
            n_, current = tiles(page, lang)
            opens, state = current[cell]
            if opens == solution[cell]:
                break
            name = fmt.format(cell[0] + 1, cell[1] + 1, ", ".join(words[s] for s in sorted(opens)), state)
            if keyboard:
                focus_with_tab(page, button(page, name))
                page.keyboard.press("Enter")
                keyboard = False
            else:
                press(page, name)
            expect(button(page, name)).to_have_count(0)
            taps += 1
            if on_tap:
                on_tap(taps)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 6):
        expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
        if index == 1:
            def recover(taps):
                if taps == 6:
                    page.wait_for_timeout(400)
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    capture(page, button(page, "Check network"), "preview-pipe-connect-recovered-en", evidence)
            build(page, "en", wrong=True, on_tap=recover)
        else:
            build(page, "en", keyboard=index == 2)
        if index > 1:
            expect(semantic_text(page, "36 of 36 pipes joined to the source")).to_be_visible()
        press(page, "Check network")
        heading = "Some pipes are loose" if index == 1 else "Every pipe is joined"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 2:
            capture(page, button(page, "Next round"), "preview-pipe-connect-correct-en", evidence)
        press(page, "Next round" if index < 5 else "See results")
    expect(semantic_text(page, "In-app score: 80/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-pipe-connect-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    build(page, "vi")
    press(page, "Kiểm tra mạng")
    expect(page.get_by_role("heading", name="Mọi ống đã được nối", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-pipe-connect-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=PRB03",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: five announced 6x6 Advanced pipe boards solved by an independent "
                      "backtracking solver and turned into place, 80/100 after one deliberately misturned tile, "
                      "keyboard turn and exact recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-problem-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-pipe-connect")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PRB03", title="Pipe Connect", slug="pipe-connect")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

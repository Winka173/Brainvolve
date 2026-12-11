"""Solve each announced sliding puzzle optimally with IDA* and tap the tiles in order."""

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

LANG = {"en": (r"^Rows: (.+) · (\d+) moves$", "gap", "Tile {} at row {}, column {}"),
        "vi": (r"^Các hàng: (.+) · (\d+) bước$", "trống", "Ô {} ở hàng {}, cột {}")}


def board(page, lang):
    pattern, gap, _ = LANG[lang]
    for text in page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
            .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())"""):
        m = re.match(pattern, text)
        if m:
            rows = [row.split() for row in m.group(1).split(" · ")]
            return [0 if v == gap else int(v) for row in rows for v in row], len(rows), int(m.group(2))
    raise AssertionError("no board")


def solve(start, n):
    goal = list(range(1, n * n)) + [0]

    def h(b):
        return sum(abs(i // n - (t - 1) // n) + abs(i % n - (t - 1) % n) for i, t in enumerate(b) if t)

    path = []

    def search(b, g, bound, prev):
        f = g + h(b)
        if f > bound:
            return f
        if b == goal:
            return True
        best = 1 << 30
        gap = b.index(0)
        r, c = divmod(gap, n)
        for cell in [gap - n if r else -1, gap + n if r < n - 1 else -1, gap - 1 if c else -1, gap + 1 if c < n - 1 else -1]:
            if cell < 0 or cell == prev:
                continue
            nb = b[:]
            nb[gap], nb[cell] = nb[cell], 0
            path.append(cell)
            t = search(nb, g + 1, bound, gap)
            if t is True:
                return True
            best = min(best, t)
            path.pop()
        return best

    bound = h(start)
    while True:
        t = search(start, 0, bound, -1)
        if t is True:
            return path
        bound = t


def play(page, lang, taps, limit=None):
    *_, fmt = LANG[lang]
    for i, cell in enumerate(taps[:limit]):
        b, n, moves = board(page, lang)
        label = fmt.format(b[cell], cell // n + 1, cell % n + 1)
        if i == 0 and lang == "en":
            focus_with_tab(page, button(page, label))
            page.keyboard.press("Enter")
        else:
            press(page, label)
        if i + 1 < len(taps):
            expect(page.get_by_text(re.compile(rf"· {moves + 1} (moves|bước)$")).first).to_be_visible()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 4):
        expect(semantic_text(page, f"Round {index} of 3")).to_be_visible()
        b, n, _ = board(page, "en")
        taps = solve(b, n)
        if index == 1:
            play(page, "en", taps, limit=3)
            page.wait_for_timeout(400)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(page.get_by_text(re.compile(r"· 3 moves$")).first).to_be_visible()
            capture(page, button(page, "Give up this level"), "preview-sliding-puzzle-recovered-en", evidence)
            press(page, "Give up this level")
            expect(page.get_by_role("heading", name="Level left unsolved", exact=True)).to_be_visible()
        else:
            play(page, "en", taps)
            expect(page.get_by_role("heading", name=f"Solved in {len(taps)} moves", exact=True)).to_be_visible()
            if index == 2:
                capture(page, button(page, "Next round"), "preview-sliding-puzzle-correct-en", evidence)
        press(page, "Next round" if index < 3 else "See results")
    expect(semantic_text(page, "In-app score: 67/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-sliding-puzzle-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    b, n, _ = board(page, "vi")
    taps = solve(b, n)
    play(page, "vi", taps)
    expect(page.get_by_role("heading", name=f"Đã giải trong {len(taps)} bước", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-sliding-puzzle-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=PRB11",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: two announced 4x4 Advanced puzzles solved optimally by IDA* and "
                      "tapped in, one abandoned after a mid-puzzle reload restored it, keyboard tap, 67/100.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-problem-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-sliding-puzzle")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PRB11", title="Sliding Puzzle", slug="sliding-puzzle")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

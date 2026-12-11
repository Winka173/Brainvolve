"""Solve each announced light board with an independent GF(2) solver and press within the move budget."""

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
    "en": (r"^Light at row (\d+), column (\d+), (on|off)$", "on", "Light at row {}, column {}, {}",
           r"^Switch every light off in (\d+) moves or fewer$", r"· (\d+) moves · (\d+) left$"),
    "vi": (r"^Đèn ở hàng (\d+), cột (\d+), (sáng|tắt)$", "sáng", "Đèn ở hàng {}, cột {}, {}",
           r"^Tắt mọi đèn trong tối đa (\d+) bước$", r"· (\d+) bước · còn (\d+)$"),
}


def board(page, lang):
    pattern, on_word, *_ = LANG[lang]
    lights = {}
    for t in page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
            .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())"""):
        if m := re.match(pattern, t):
            lights[(int(m.group(1)) - 1, int(m.group(2)) - 1)] = (m.group(3) == on_word, t)
    n = max(r for r, _ in lights) + 1
    return n, lights


def budget(page, lang):
    for h in page.get_by_role("heading").all():
        if m := re.match(LANG[lang][3], h.inner_text().strip()):
            return int(m.group(1))
    raise AssertionError("no budget")


def fewest(n, lights):
    cells = n * n
    rows = []
    for i in range(cells):
        r, c = divmod(i, n)
        row = 0
        for p in range(cells):
            pr, pc = divmod(p, n)
            if abs(pr - r) + abs(pc - c) <= 1:
                row |= 1 << p
        rows.append([row, int(lights[(r, c)][0])])
    pivots, rank = [], 0
    for col in range(cells):
        pivot = next((i for i in range(rank, cells) if rows[i][0] >> col & 1), None)
        if pivot is None:
            continue
        rows[rank], rows[pivot] = rows[pivot], rows[rank]
        for i in range(cells):
            if i != rank and rows[i][0] >> col & 1:
                rows[i][0] ^= rows[rank][0]
                rows[i][1] ^= rows[rank][1]
        pivots.append(col)
        rank += 1
    assert all(rows[i][1] == 0 for i in range(rank, cells)), "unsolvable"
    free = [c for c in range(cells) if c not in pivots]
    best = None
    for combo in itertools.product([0, 1], repeat=len(free)):
        x = dict(zip(free, combo))
        for i, col in enumerate(pivots):
            v = rows[i][1]
            for c in free:
                if rows[i][0] >> c & 1 and x[c]:
                    v ^= 1
            x[col] = v
        presses = [c for c in range(cells) if x[c]]
        if best is None or len(presses) < len(best):
            best = presses
    return best


def press_cells(page, lang, cells, keyboard=False, on_tap=None):
    *_, fmt, _, status = LANG[lang]
    for i, cell in enumerate(cells):
        n, lights = board(page, lang)
        r, c = divmod(cell, n)
        label = lights[(r, c)][1]
        if keyboard and i == 0:
            focus_with_tab(page, button(page, label))
            page.keyboard.press("Enter")
        else:
            press(page, label)
        if i + 1 < len(cells):
            expect(page.get_by_text(re.compile(rf"· {i + 1} (moves|bước) ·")).first).to_be_visible()
        if on_tap:
            on_tap(i + 1)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 5):
        expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
        n, lights = board(page, "en")
        best = fewest(n, lights)
        assert budget(page, "en") == len(best), (budget(page, "en"), best)
        if index == 1:
            def recover(taps):
                if taps == 2:
                    page.wait_for_timeout(400)
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    capture(page, button(page, "Give up this level"), "preview-limited-moves-recovered-en", evidence)
            # Press the first cell repeatedly, wasting the budget.
            press_cells(page, "en", [0] * budget(page, "en"), on_tap=recover)
            expect(page.get_by_text("No moves left: undo or restart.")).to_be_visible()
            press(page, "Give up this level")
            expect(page.get_by_role("heading", name="Level left unsolved", exact=True)).to_be_visible()
        else:
            press_cells(page, "en", best, keyboard=index == 2)
            expect(page.get_by_role("heading", name=f"Solved in {len(best)} moves", exact=True)).to_be_visible()
            if index == 2:
                capture(page, button(page, "Next round"), "preview-limited-moves-correct-en", evidence)
        press(page, "Next round" if index < 4 else "See results")
    expect(semantic_text(page, "In-app score: 75/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-limited-moves-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    n, lights = board(page, "vi")
    best = fewest(n, lights)
    press_cells(page, "vi", best)
    expect(page.get_by_role("heading", name=f"Đã giải trong {len(best)} bước", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-limited-moves-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=PRB15",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: three announced 5x5 Advanced boards solved in exactly their zero-slack "
                      "budgets by an independent GF(2) solver, one abandoned after spending its budget and a "
                      "mid-board reload, keyboard press, 75/100.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-problem-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-limited-moves")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PRB15", title="Limited Moves", slug="limited-moves")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

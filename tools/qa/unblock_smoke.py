"""Solve each announced Unblock board with an independent breadth-first search and play it with chips, keys and buttons."""

import argparse
import functools
import re
import threading
from collections import deque
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page

LANG = {
    "en": (r"^(Target block|Block (\d+)): (row (\d+), columns (\d+) to (\d+)|column (\d+), rows (\d+) to (\d+))$",
           " · {} slides", {"up": "Slide up", "down": "Slide down", "left": "Slide left", "right": "Slide right"}),
    "vi": (r"^(Khối mục tiêu|Khối (\d+)): (hàng (\d+), cột (\d+) đến (\d+)|cột (\d+), hàng (\d+) đến (\d+))$",
           " · {} lần trượt", {"up": "Trượt lên", "down": "Trượt xuống", "left": "Trượt trái", "right": "Trượt phải"}),
}


def chips(page, lang):
    pattern = LANG[lang][0]
    texts = page.evaluate("""() => [...document.querySelectorAll('flt-semantics')]
        .map(n => n.getAttribute('aria-label') || n.textContent)""")
    blocks = {}
    for text in texts:
        m = re.match(pattern, text.strip())
        if not m:
            continue
        index = 0 if m.group(2) is None else int(m.group(2))
        if m.group(4):
            blocks[index] = (text.strip(), (int(m.group(4)) - 1, int(m.group(5)) - 1, int(m.group(6)) - int(m.group(5)) + 1, True))
        else:
            blocks[index] = (text.strip(), (int(m.group(8)) - 1, int(m.group(7)) - 1, int(m.group(9)) - int(m.group(8)) + 1, False))
    return [blocks[i] for i in sorted(blocks)]


def solve(blocks):
    def cells(b):
        r, c, n, across = b
        return [(r, c + k) if across else (r + k, c) for k in range(n)]

    start = tuple(blocks)
    parent = {start: None}
    queue = deque([start])
    while queue:
        state = queue.popleft()
        if state[0][1] + state[0][2] == 6:
            path = []
            while parent[state]:
                state, move = parent[state]
                path.append(move)
            return path[::-1]
        taken = {cell for b in state for cell in cells(b)}
        for i, (r, c, n, across) in enumerate(state):
            for by in (-1, 1):
                lead = (r, c + (n if by > 0 else -1)) if across else (r + (n if by > 0 else -1), c)
                if not (0 <= lead[0] < 6 and 0 <= lead[1] < 6) or lead in taken:
                    continue
                moved = (r, c + by, n, True) if across else (r + by, c, n, False)
                nxt = state[:i] + (moved,) + state[i + 1:]
                if nxt not in parent:
                    parent[nxt] = (state, (i, by))
                    queue.append(nxt)
    raise AssertionError("unsolvable")


def chip(page, label):
    return page.get_by_role("checkbox", name=label, exact=True).first


def select(page, label):
    chip(page, label).click()


def play(page, lang, moves, limit=None):
    _, counter, buttons = LANG[lang]
    keys = {("across", 1): ("ArrowRight", "right"), ("across", -1): ("ArrowLeft", "left"),
            ("down", 1): ("ArrowDown", "down"), ("down", -1): ("ArrowUp", "up")}
    selected = 0
    for step, (block, by) in enumerate(moves[:limit]):
        current = chips(page, lang)
        if block != selected:
            select(page, current[block][0])
            selected = block
            name = current[block][0].split(": ", 1)[0]
            status = "Selected: " if lang == "en" else "Đang chọn: "
            expect(page.get_by_text(re.compile("^" + re.escape(status + name) + " · ")).first).to_be_visible()
        axis = "across" if current[block][1][3] else "down"
        key, word = keys[(axis, by)]
        if step % 2:
            # Keys reach the board only while focus stays inside the app.
            chip(page, chips(page, lang)[block][0]).focus()
            page.keyboard.press(key)
        else:
            press(page, buttons[word])
        expect(page.get_by_text(re.compile(re.escape(counter.format(step + 1)) + "$")).first).to_be_visible()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 5):
        expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
        moves = solve([b for _, b in chips(page, "en")])
        if index == 1:
            play(page, "en", moves, limit=3)
            page.wait_for_timeout(400)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(page.get_by_text(re.compile(r" · 3 slides$")).first).to_be_visible()
            capture(page, button(page, "Give up this level"), "preview-unblock-recovered-en", evidence)
            press(page, "Give up this level")
            expect(page.get_by_role("heading", name="Level left unsolved", exact=True)).to_be_visible()
        else:
            play(page, "en", moves)
            expect(page.get_by_role("heading", name=f"Solved in {len(moves)} moves", exact=True)).to_be_visible()
            if index == 2:
                capture(page, button(page, "Next round"), "preview-unblock-correct-en", evidence)
        press(page, "Next round" if index < 4 else "See results")
    expect(semantic_text(page, "In-app score: 75/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-unblock-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    moves = solve([b for _, b in chips(page, "vi")])
    play(page, "vi", moves)
    expect(page.get_by_role("heading", name=f"Đã giải trong {len(moves)} bước", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-unblock-practice-vi-dark", evidence)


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
                    ("vi-VN", {"width": 393, "height": 1400}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=PRB06",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: three announced eight-blocker Advanced boards solved by an independent "
                      "breadth-first search in the fewest slides, played with chips, arrow keys and buttons, one "
                      "abandoned after a mid-board reload, 75/100.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-problem-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-unblock")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PRB06", title="Unblock", slug="unblock")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

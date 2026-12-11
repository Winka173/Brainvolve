"""Solve each announced Sokoban level with an independent breadth-first search and play it by key and button."""

import argparse
import functools
import re
import threading
from collections import deque
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from color_rush_smoke import announced
from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page

LANG = {
    "en": ("Row-column positions. You: ", r"(.+)\. Boxes: (.+)\. Goals: (.+)\. Inner walls: (.+)\.$", "none"),
    "vi": ("Vị trí hàng-cột. Bạn: ", r"(.+)\. Hộp: (.+)\. Đích: (.+)\. Tường bên trong: (.+)\.$", "không có"),
}
MOVES = {"up": (-1, 0, "ArrowUp"), "right": (0, 1, "ArrowRight"), "down": (1, 0, "ArrowDown"), "left": (0, -1, "ArrowLeft")}


def cells(text):
    return {tuple(int(v) for v in item.split("-")) for item in text.split()}


def level(page, lang, n):
    prefix, pattern, none = LANG[lang]
    player, boxes, goals, walls = re.fullmatch(pattern, announced(page, prefix)).groups()
    walls = set() if walls == none else cells(walls)
    walls |= {(r, c) for r in range(n) for c in range(n) if r in (0, n - 1) or c in (0, n - 1)}
    return next(iter(cells(player))), frozenset(cells(boxes)), frozenset(cells(goals)), walls


def solve(player, boxes, goals, walls):
    start = (player, boxes)
    parent = {start: None}
    queue = deque([start])
    while queue:
        state = queue.popleft()
        pos, bx = state
        if bx <= goals:
            path = []
            while parent[state]:
                state, move = parent[state]
                path.append(move)
            return path[::-1]
        for name, (dr, dc, _) in MOVES.items():
            ahead = (pos[0] + dr, pos[1] + dc)
            if ahead in walls:
                continue
            nb = bx
            if ahead in bx:
                beyond = (ahead[0] + dr, ahead[1] + dc)
                if beyond in walls or beyond in bx:
                    continue
                nb = (bx - {ahead}) | {beyond}
            nxt = (ahead, frozenset(nb))
            if nxt not in parent:
                parent[nxt] = (state, name)
                queue.append(nxt)
    raise AssertionError("unsolvable")


def play(page, moves, by_button=False):
    for i, move in enumerate(moves):
        if by_button or i % 3 == 0:
            press(page, f"Move {move}")
        else:
            page.keyboard.press(MOVES[move][2])
        if i + 1 < len(moves):
            expect(page.get_by_text(re.compile(rf" · {i + 1} moves$")).first).to_be_visible()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 5):
        expect(semantic_text(page, f"Round {index} of 4")).to_be_visible()
        start = level(page, "en", 7)
        moves = solve(*start)
        if index == 1:
            play(page, moves[:3])
            page.wait_for_timeout(400)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(page.get_by_text(re.compile(r" · 3 moves$")).first).to_be_visible()
            capture(page, button(page, "Give up this level"), "preview-sokoban-recovered-en", evidence)
            press(page, "Give up this level")
            expect(page.get_by_role("heading", name="Level left unsolved", exact=True)).to_be_visible()
        else:
            # Focus the board so arrow keys reach it, then mix keys and buttons.
            button(page, "Move up").focus()
            play(page, moves)
            expect(page.get_by_role("heading", name=f"Solved in {len(moves)} moves", exact=True)).to_be_visible()
            if index == 2:
                capture(page, button(page, "Next round"), "preview-sokoban-correct-en", evidence)
        press(page, "Next round" if index < 4 else "See results")
    expect(semantic_text(page, "In-app score: 75/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-sokoban-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    start = level(page, "vi", 5)
    moves = solve(*start)
    names = {"up": "lên", "right": "phải", "down": "xuống", "left": "trái"}
    for move in moves:
        press(page, f"Đi {names[move]}")
    expect(page.get_by_role("heading", name=f"Đã giải trong {len(moves)} bước", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-sokoban-practice-vi-dark", evidence)


def chrome(build_dir, evidence):
    handler = functools.partial(QuietHandler, directory=str(build_dir))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1200}, "light", english),
                    ("vi-VN", {"width": 393, "height": 1100}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=PRB05",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: three announced three-box Advanced levels solved by an independent "
                      "breadth-first search and played with arrow keys and buttons, one level abandoned after a "
                      "mid-level reload, 75/100.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-problem-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-sokoban")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PRB05", title="Sokoban", slug="sokoban")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

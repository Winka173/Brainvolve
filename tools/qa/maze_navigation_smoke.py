"""Explore each maze using only the announced position and open ways, then check route scoring."""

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

STEP = {"Up": (-1, 0), "Right": (0, 1), "Down": (1, 0), "Left": (0, -1)}
BACK = {"Up": "Down", "Down": "Up", "Left": "Right", "Right": "Left"}
KEYS = {"Up": "ArrowUp", "Right": "ArrowRight", "Down": "ArrowDown", "Left": "ArrowLeft"}
PATTERN = re.compile(
    r"^Maze, (\d+) by \1\. You are at row (\d+), column (\d+)\. "
    r"The exit is at row (\d+), column (\d+)\. Open ways: (.+)\.$"
)


def state(page):
    control = page.get_by_role("img", name=re.compile(r"^Maze, "))
    label = control.get_attribute("aria-label")
    match = PATTERN.match(label or "")
    assert match, label
    size, row, column, exit_row, exit_column = map(int, match.groups()[:5])
    ways = [] if match.group(6) == "none" else match.group(6).split(", ")
    return (row, column), (exit_row, exit_column), ways


def move(page, way, keyboard=False):
    before = state(page)[0]
    if keyboard:
        page.keyboard.press(KEYS[way])
    else:
        press(page, way)
    dr, dc = STEP[way]
    expected = (before[0] + dr, before[1] + dc)
    expect(page.get_by_role("img", name=re.compile(
        rf"^Maze, \d+ by \d+\. You are at row {expected[0]}, column {expected[1]}\."
    ))).to_have_count(1)


def explore(page, *, on_step=None):
    """Depth-first search guided only by the accessible description."""
    position, goal, _ = state(page)
    visited = {position}
    path = []
    moves = 0
    edges = set()
    while position != goal:
        _, _, ways = state(page)
        for way in ways:
            dr, dc = STEP[way]
            edges.add(frozenset({position, (position[0] + dr, position[1] + dc)}))
        fresh = [w for w in ways if (position[0] + STEP[w][0], position[1] + STEP[w][1]) not in visited]
        if fresh:
            way = fresh[0]
            path.append(way)
        else:
            way = BACK[path.pop()]
        move(page, way)
        moves += 1
        position = state(page)[0]
        visited.add(position)
        if on_step:
            on_step(moves)
    return moves, edges, goal


def bfs(edges, start, goal):
    frontier, seen = [start], {start: 0}
    while frontier:
        nxt = []
        for cell in frontier:
            for edge in edges:
                if cell in edge:
                    other = next(iter(edge - {cell}), cell)
                    if other not in seen:
                        seen[other] = seen[cell] + 1
                        nxt.append(other)
        frontier = nxt
    return seen[goal]


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    earned = 0.0
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        start = state(page)[0]
        if index == 2:
            _, _, ways = state(page)
            move(page, ways[0], keyboard=True)
            press(page, "Give up and show a route")
            expect(page.get_by_role("heading", name="Route not finished", exact=True)).to_be_visible()
            press(page, "Next round")
            continue

        def recover(moves):
            if index == 1 and moves == 5:
                saved = page.get_by_role("img", name=re.compile(r"^Maze, ")).get_attribute("aria-label")
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(page.get_by_role("img", name=re.compile(r"^Maze, "))).to_have_attribute("aria-label", saved)
                capture(page, button(page, "Give up and show a route"), "preview-maze-navigation-recovered-en", evidence)

        moves, edges, goal = explore(page, on_step=recover)
        expect(page.get_by_role("heading", name="Exit reached", exact=True)).to_be_visible()
        review = page.get_by_text(re.compile(r"^Your route: \d+ steps · Shortest route: \d+ steps$")).and_(
            page.locator("flt-semantics span"))
        steps, shortest = map(int, re.findall(r"\d+", review.inner_text()))
        assert steps == moves, (steps, moves)
        assert shortest <= bfs(edges, start, goal) <= steps, (shortest, steps)
        earned += shortest / steps
        if index == 3:
            capture(page, button(page, "Next round"), "preview-maze-navigation-review-en", evidence)
        press(page, "Next round" if index < 6 else "See results")
    score = round(100 * earned / 6)
    expect(semantic_text(page, f"In-app score: {score}/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-maze-navigation-result-en", evidence)
    return score


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    for way in ["Phải", "Xuống", "Xuống", "Phải"]:
        press(page, way)
    expect(page.get_by_role("heading", name="Đã tới lối ra", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-maze-navigation-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                score = None
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1100}, "light", english),
                    ("vi-VN", {"width": 393, "height": 900}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=SPA11",
                    )
                    score = run(page, evidence) or score
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: five advanced mazes explored to the exit from the accessible "
                      f"description alone, one keyboard move and give-up, exact mid-route recovery, score {score}/100 "
                      "matching the announced routes.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-spatial-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-maze-navigation")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPA11", title="Maze Navigation", slug="maze-navigation")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

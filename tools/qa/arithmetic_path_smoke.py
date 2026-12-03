"""Search actual rendered paths with rational arithmetic and exercise the route controls."""

import argparse
import functools
import re
import threading
from fractions import Fraction
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page


def integer(value):
    return Fraction(value.replace("−", "-"))


def display(value):
    return str(value).replace("-", "−")


def apply(value, symbol, operand):
    match symbol:
        case "+":
            return value + operand
        case "−":
            return value - operand
        case "×":
            return value * operand
        case "÷":
            return value / operand
    raise AssertionError(symbol)


def search(start, goal, wanted, count, opening, board, *, solve):
    def extend(path, total):
        row, column = path[-1]
        if len(path) == count + 1:
            correct = path[-1] == goal and total == wanted
            return (path, total) if correct == solve else None
        distance = abs(row - goal[0]) + abs(column - goal[1])
        if solve and distance > count + 1 - len(path):
            return None
        for cell in ((row + 1, column), (row, column + 1), (row - 1, column), (row, column - 1)):
            if cell in path or cell not in board or (cell == goal and len(path) != count):
                continue
            _, symbol, operand = board[cell]
            found = extend(path + [cell], apply(total, symbol, operand))
            if found:
                return found
        return None

    return extend([start], opening)


def read_board(page):
    snap = " ".join(page.locator("body").aria_snapshot().split())
    target = integer(re.search(r'heading "Target · (−?[\d/]+)"', snap)[1])
    root = re.search(r'button "Row (\d+), column (\d+) · Start at (\d+)"', snap)
    start = tuple(map(int, root.groups()[:2]))
    opening = Fraction(root[3])
    board = {}
    goal = None
    for row, col, finish, symbol, operand in re.findall(r'button "Row (\d+), column (\d+) · (Finish · )?([+−×÷]) (\d+)"', snap):
        cell = int(row), int(col)
        board[cell] = (f"Row {row}, column {col} · {finish}{symbol} {operand}", symbol, int(operand))
        if finish:
            goal = cell
    assert len(board) == 24 and goal is not None, snap
    return start, goal, target, 10, opening, board


def current(page, value, moves, count):
    expect(semantic_text(page, f"Current value · {display(value)}. Moves · {moves}/{count}.")).to_be_visible()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        start, goal, wanted, count, opening, board = read_board(page)
        solution, exact = search(start, goal, wanted, count, opening, board, solve=True)
        assert exact == wanted
        path, planned = search(start, goal, wanted, count, opening, board, solve=False) if index == 1 else (solution, exact)
        value = opening
        for step, cell in enumerate(path[1:], start=1):
            label, operation, operand = board[cell]
            if index == 1 and step == 1:
                focus_with_tab(page, button(page, label))
                page.keyboard.press("Enter")
            else:
                press(page, label)
            value = apply(value, operation, operand)
            current(page, value, step, count)
            if index == 1 and step == 1:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                current(page, value, 1, count)
                expect(button(page, f"{label} · move 1")).to_be_disabled()
                capture(page, button(page, "Undo move"), "preview-arithmetic-path-recovered-en", evidence)
                press(page, "Undo move")
                current(page, opening, 0, count)
                press(page, label)
                current(page, value, 1, count)
        assert value == planned
        press(page, "Check route")
        if index == 1:
            heading = "The route reached a different value" if path[-1] == goal else "The route stopped short of the finish"
            expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
            assert "One valid route" in page.locator("body").aria_snapshot()
            capture(page, button(page, "Next round"), "preview-arithmetic-path-review-en", evidence)
        else:
            expect(page.get_by_role("heading", name="Target reached", exact=True)).to_be_visible()
        press(page, "Next round" if index < 6 else "See results")
    expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-arithmetic-path-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    for row, col, amount, last in [(1, 2, 2, False), (2, 2, 2, False), (2, 3, 5, False), (3, 3, 2, False), (4, 3, 4, False), (4, 4, 3, True)]:
        end = "Đích · " if last else ""
        press(page, f"Hàng {row}, cột {col} · {end}+ {amount}")
    press(page, "Kiểm tra đường đi")
    expect(page.get_by_role("heading", name="Đã đạt mục tiêu", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-arithmetic-path-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 980}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MAT19",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: six independently solved ten-move paths, exact intermediate arithmetic, 83/100, keyboard, durable undo and Vietnamese review.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-arithmetic-path")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT19", title="Arithmetic Path", slug="arithmetic-path")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

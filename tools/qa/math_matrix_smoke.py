"""Solve rendered arithmetic matrices from their clue sums and visible givens."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


def integer(label):
    return int(label.replace("−", "-"))


def shown(value):
    return str(value).replace("-", "−")


def cell(row, column, value):
    return f"Row {row}, column {column} · {value}"


def solve(system, count):
    rows = [[Fraction(value) for value in row] for row in system]
    for column in range(count):
        pivot_index = next((index for index in range(column, len(rows)) if rows[index][column]), None)
        if pivot_index is None:
            return None
        rows[column], rows[pivot_index] = rows[pivot_index], rows[column]
        pivot = rows[column]
        lead = pivot[column]
        rows[column] = [value / lead for value in pivot]
        for index, row in enumerate(rows):
            if index != column and row[column]:
                rows[index] = [a - row[column] * b for a, b in zip(row, rows[column])]
    assert all(row[-1] == 0 for row in rows[count:])
    assert all(row[-1].denominator == 1 for row in rows[:count])
    return [int(row[-1]) for row in rows[:count]]


def rendered_system(page):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    cells = [(int(row), int(col), value) for row, col, value in re.findall(r'cell "Row (\d+), column (\d+) · (−?\d+|empty)"', snapshot)]
    assert len(cells) == 25, snapshot
    blanks = [(row, col) for row, col, value in cells if value == "empty"]
    assert len(blanks) == 10, snapshot

    def equation(predicate, value):
        known = sum(integer(given) for row, col, given in cells if predicate(row, col) and given != "empty")
        return [int(predicate(row, col)) for row, col in blanks] + [integer(value) - known]

    rows = re.findall(r'cell "Row (\d+) sum · (−?\d+)"', snapshot)
    columns = re.findall(r'cell "Column (\d+) sum · (−?\d+)"', snapshot)
    diagonals = re.search(r"Diagonal from top left · (−?\d+)\. Diagonal from top right · (−?\d+)\.", snapshot)
    assert len(rows) == len(columns) == 5 and diagonals, snapshot
    system = [equation(lambda r, c: r == int(row), value) for row, value in rows]
    system += [equation(lambda r, c: c == int(col), value) for col, value in columns]
    assert solve(system, len(blanks)) is None
    system += [equation(lambda r, c: r == c, diagonals[1]), equation(lambda r, c: r + c == 6, diagonals[2])]
    return list(zip(blanks, solve(system, len(blanks))))


def keyboard_entry(page, row, column, value):
    press(page, cell(row, column, "empty"))
    expect(page.get_by_role("group", name=re.compile(rf"Editing row {row}, column {column} · empty"))).to_be_visible()
    for key in str(value):
        page.keyboard.press(key)
    expect(button(page, cell(row, column, shown(value)))).to_be_visible()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for number in range(1, 7):
        expect(semantic_text(page, f"Round {number} of 6")).to_be_visible()
        plan = rendered_system(page)
        for index, ((row, column), solution) in enumerate(plan):
            wrong = index == 0 and number == 1
            value = (-18 if solution == -19 else -19) if wrong else solution
            keyboard_entry(page, row, column, value)
            if wrong:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(button(page, cell(row, column, shown(value)))).to_be_enabled()
                expect(page.get_by_role("group", name=re.compile(rf"Editing row {row}, column {column} · {shown(value)}"))).to_be_visible()
                capture(page, button(page, "Check matrix"), "preview-math-matrix-recovered-en", evidence)
                correction = f"Row {row}, column {column} · you entered {shown(value)}. Correct value · {shown(solution)}."
        press(page, "Check matrix")
        if number == 1:
            expect(semantic_text(page, correction)).to_be_visible()
            capture(page, button(page, "Next round"), "preview-math-matrix-review-en", evidence)
        else:
            expect(semantic_text(page, "All cells are correct.")).to_be_visible()
        press(page, "Next round" if number < 6 else "See results")
    expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
    assert "Correct cells · 59/60" in page.locator("body").aria_snapshot()
    capture(page, button(page, "Set up a new session"), "preview-math-matrix-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "1")
    press(page, "5")
    press(page, "Hàng 1, cột 2 · trống")
    press(page, "6")
    press(page, "Hàng 2, cột 2 · trống")
    press(page, "1")
    press(page, "Kiểm tra ma trận")
    expect(semantic_text(page, "Hàng 1, cột 1 · bạn nhập 15. Giá trị đúng · 3.")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-math-matrix-practice-vi-dark", evidence)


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
                    page, external, errors = start_page(browser, url, viewport=viewport, locale=locale, color_scheme=scheme, entry="?game=MAT17")
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: six independently solved matrices, unique diagonal constraints, 59/60 cells at 83/100, rapid signed entry, exact recovery and Vietnamese corrections.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-math-matrix")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT17", title="Math Matrix", slug="math-matrix")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

"""Reconstruct the rendered marked mosaic with an independent exact-fit search."""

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


DIRECTIONS = ["triangle up", "triangle right", "triangle down", "triangle left"]
VI_DIRECTIONS = ["tam giác hướng lên", "tam giác hướng phải", "tam giác hướng xuống", "tam giác hướng trái"]


def mark(name, dots, directions):
    if name in directions:
        return "triangle", int(dots), directions.index(name)
    return name, int(dots), 0


def turned(piece):
    last_row = max(row for row, col in piece)
    return {
        (col, last_row + 1 - row): (kind, dots, (direction + 1) % 4 if kind == "triangle" else 0)
        for (row, col), (kind, dots, direction) in piece.items()
    }


def assemble(pieces, target, size):
    candidates = []
    for original in pieces:
        piece = original
        local = []
        for times in range(4):
            for row in range(1, size + 1):
                for column in range(1, size + 1):
                    shifted = {(row + dr - 1, column + dc - 1): glyph for (dr, dc), glyph in piece.items()}
                    if all(target.get(coordinate) == glyph for coordinate, glyph in shifted.items()):
                        local.append((row, column, times, set(shifted)))
            piece = turned(piece)
        candidates.append(local)

    def search(index, covered):
        if index == len(pieces):
            return [] if covered == set(target) else None
        for row, column, turns, coordinates in candidates[index]:
            if coordinates & covered:
                continue
            next_steps = search(index + 1, covered | coordinates)
            if next_steps is not None:
                return [(row, column, turns), *next_steps]
        return None

    return search(0, set())


def collect(page, vietnamese=False):
    snapshot = page.locator("body").aria_snapshot()
    if vietnamese:
        anchor, piece, point = "Ô đặt hàng", "Mảnh", "Hàng"
        col = "cột"
        dots, suffix = "có", "chấm"
        available, empty, directions = "chưa đặt", "trống", VI_DIRECTIONS
    else:
        anchor, piece, point = "Anchor row", "Piece", "Row"
        col = "column"
        dots, suffix = "with", "dots"
        available, empty, directions = "available", "empty", DIRECTIONS
    target = {
        (int(r), int(c)): mark(name, number, directions)
        for r, c, name, number in re.findall(rf'button "{anchor} (\d+), {col} (\d+) · (.+?) {dots} (\d+) {suffix} · {empty}"', snapshot)
    }
    parts = [
        {(int(r), int(c)): mark(name, number, directions)
         for r, c, name, number in re.findall(rf"{point} (\d+), {col} (\d+) · (.+?) {dots} (\d+) {suffix}", group)}
        for _, group in sorted(re.findall(rf'button "{piece} (\d+) · {available} · ([^"\n]+)"', snapshot))
    ]
    return target, parts


def anchor_control(page, prefix, row, column):
    return page.get_by_role("button", name=re.compile(rf"^{prefix} {row}, (?:column|cột) {column} · "))


def place(page, prefix, row, column):
    control = anchor_control(page, prefix, row, column)
    expect(control).to_be_visible()
    control.scroll_into_view_if_needed()
    rect = control.bounding_box()
    page.mouse.click(rect["x"] + rect["width"] / 2, rect["y"] + rect["height"] / 2)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 7):
        expect(semantic_text(page, f"Round {index} of 6")).to_be_visible()
        target, pieces = collect(page)
        assert len(target) == 36 and len(pieces) == 5 and all(pieces), page.locator("body").aria_snapshot()
        solution = assemble(pieces, target, 6)
        assert solution, (pieces, target)
        if index == 1:
            bad_column = next(column for column in range(1, 7) if any(
                target.get((row, column + offset - 1)) != glyph for (row, offset), glyph in pieces[0].items()
            ))
            focus_with_tab(page, anchor_control(page, "Anchor row", 1, bad_column))
            page.keyboard.press("Enter")
            expect(semantic_text(page, "Turn the piece or choose another anchor to align the marks.")).to_be_visible()
        for part, (row, col, turns) in enumerate(solution[:1] if index == 1 else solution, start=1):
            for _ in range(turns):
                press(page, "Turn clockwise")
            place(page, "Anchor row", row, col)
            expect(semantic_text(page, f"Pieces placed · {part}/5")).to_be_visible()
        if index == 1:
            press(page, "Turn clockwise")
            expect(semantic_text(page, "Piece 2 · 90 degrees")).to_be_visible()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(semantic_text(page, "Piece 2 · 90 degrees")).to_be_visible()
            expect(semantic_text(page, "Pieces placed · 1/5")).to_be_visible()
            capture(page, button(page, "Check assembly"), "preview-shape-assembly-recovered-en", evidence)
            current = re.search(r'button "(Piece 1 · placed · [^"\n]+)"', page.locator("body").aria_snapshot())[1]
            press(page, current)
            press(page, "Remove piece")
            expect(semantic_text(page, "Pieces placed · 0/5")).to_be_visible()
        press(page, "Check assembly")
        result = "Part of the mosaic is uncovered" if index == 1 else "Mosaic completed"
        expect(page.get_by_role("heading", name=result, exact=True)).to_be_visible()
        if index == 2:
            capture(page, button(page, "Next round"), "preview-shape-assembly-complete-en", evidence)
        press(page, "Next round" if index < 6 else "See results")
    expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-shape-assembly-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    target, pieces = collect(page, vietnamese=True)
    assert len(target) == 16 and len(pieces) == 3
    for row, col, turns in assemble(pieces, target, 4):
        for _ in range(turns):
            press(page, "Xoay theo chiều kim đồng hồ")
        place(page, "Ô đặt hàng", row, col)
    press(page, "Kiểm tra hình ghép")
    expect(page.get_by_role("heading", name="Đã ghép xong hình", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-shape-assembly-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=SPA06",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: six independent marked-mosaic covers, 83/100 after an intentionally empty grid, blocked mismatches and recovered placement and orientation.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-spatial-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-shape-assembly")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPA06", title="Shape Assembly", slug="shape-assembly")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

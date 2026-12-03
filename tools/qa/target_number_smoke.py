"""Solve each rendered target independently with all visible numbers exactly once."""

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


TILE = re.compile(r'button "Tile (\d+) · (−?[\d/]+)(?: · operand \d+)?"')
TARGET = re.compile(r'heading "Target · (−?[\d/]+)"')
SIGNS = {"Add": "+", "Subtract": "−", "Multiply": "×", "Divide": "÷"}


def exact(label):
    return Fraction(label.replace("−", "-"))


def rendered(value):
    return str(value).replace("-", "−")


def tile(lane, value):
    return f"Tile {lane} · {rendered(value)}"


def review_text(page):
    return " ".join(page.locator("body").aria_snapshot().split())


def solve(tiles, target):
    ids = list(tiles)

    @functools.cache
    def values(mask):
        if mask.bit_count() == 1:
            lane = ids[mask.bit_length() - 1]
            return {tiles[lane]: lane}
        return {value: node for value, node in candidates(mask)}

    def candidates(mask):
        left_mask = (mask - 1) & mask
        while left_mask:
            right_mask = mask ^ left_mask
            if left_mask < right_mask:
                for left, left_node in values(left_mask).items():
                    for right, right_node in values(right_mask).items():
                        yield left + right, ("Add", left_node, right_node)
                        yield left - right, ("Subtract", left_node, right_node)
                        yield right - left, ("Subtract", right_node, left_node)
                        yield left * right, ("Multiply", left_node, right_node)
                        if right:
                            yield left / right, ("Divide", left_node, right_node)
                        if left:
                            yield right / left, ("Divide", right_node, left_node)
            left_mask = (left_mask - 1) & mask

    full = (1 << len(ids)) - 1
    return next(node for value, node in candidates(full) if value == target)


def operate(name, left, right):
    match name:
        case "Add":
            return left + right
        case "Subtract":
            return left - right
        case "Multiply":
            return left * right
        case "Divide":
            return left / right
    raise AssertionError(name)


def play(page, initial, node):
    if isinstance(node, int):
        return node, initial[node], rendered(initial[node])
    operation, left, right = node
    left_id, left_value, left_label = play(page, initial, left)
    right_id, right_value, right_label = play(page, initial, right)
    left_button = tile(left_id, left_value)
    right_button = tile(right_id, right_value)
    press(page, left_button)
    expect(button(page, f"{left_button} · operand 1")).to_be_visible()
    press(page, right_button)
    press(page, operation)
    value = operate(operation, left_value, right_value)
    return left_id, value, f"({left_label} {SIGNS[operation]} {right_label})"


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    fractions = 0
    for round_number in range(1, 7):
        expect(semantic_text(page, f"Round {round_number} of 6")).to_be_visible()
        snapshot = page.locator("body").aria_snapshot()
        target = exact(TARGET.search(snapshot)[1])
        tiles = {int(lane): exact(value) for lane, value in TILE.findall(snapshot)}
        assert len(tiles) == 6, snapshot
        solution = solve(tiles, target)
        fractions += target.denominator != 1
        if round_number == 1:
            first, second = list(tiles)[:2]
            focus_with_tab(page, button(page, tile(first, tiles[first])))
            page.keyboard.press("Enter")
            press(page, tile(second, tiles[second]))
            press(page, "Subtract")
            combined = tiles[first] - tiles[second]
            leftover = next(lane for lane in tiles if lane not in {first, second})
            press(page, tile(first, combined))
            press(page, tile(leftover, tiles[leftover]))
            expect(button(page, f"{tile(leftover, tiles[leftover])} · operand 2")).to_be_enabled()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(button(page, f"{tile(first, combined)} · operand 1")).to_be_visible()
            expect(button(page, f"{tile(leftover, tiles[leftover])} · operand 2")).to_be_visible()
            capture(page, button(page, "Undo combination"), "preview-target-number-recovered-en", evidence)
            press(page, "Undo combination")
            expect(button(page, tile(second, tiles[second]))).to_be_visible()
            ids = iter(tiles)
            wrong = next(ids)
            for lane in ids:
                wrong = "Add", wrong, lane
            _, result, expression = play(page, tiles, wrong)
            assert result != target
            press(page, "Check result")
            expect(page.get_by_role("heading", name=f"Target · {rendered(target)}. Your result · {rendered(result)}", exact=True)).to_be_visible()
            assert "One way to reach the target" in review_text(page)
            capture(page, button(page, "Next round"), "preview-target-number-review-en", evidence)
        else:
            _, result, expression = play(page, tiles, solution)
            assert result == target
            press(page, "Check result")
            expect(page.get_by_role("heading", name=f"Target reached · {rendered(target)}", exact=True)).to_be_visible()
        assert f"{expression} = {rendered(result)}" in review_text(page)
        press(page, "Next round" if round_number < 6 else "See results")
    assert fractions >= 1
    expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-target-number-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    for first, second, op in [("Ô 2 · 8", "Ô 1 · 3", "Cộng"), ("Ô 3 · 4", "Ô 4 · 2", "Trừ"), ("Ô 2 · 11", "Ô 3 · 2", "Trừ")]:
        press(page, first)
        press(page, second)
        press(page, op)
    press(page, "Kiểm tra kết quả")
    expect(page.get_by_role("heading", name="Đã đạt mục tiêu · 9", exact=True)).to_be_visible()
    assert "((8 + 3) − (4 − 2)) = 9" in review_text(page)
    capture(page, button(page, "Kết thúc luyện tập"), "preview-target-number-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1020}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MAT15",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: six independently solved targets using all tiles, 83/100, exact fractions, keyboard, durable undo and a Vietnamese alternate solution.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-math-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-target-number")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MAT15", title="Target Number", slug="target-number")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

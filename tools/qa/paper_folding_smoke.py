"""Simulate forward layer stacking from actual folds, then grade the unfolded sheet."""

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


DIRECTIONS = {
    "Fold the right half to the left.": "left",
    "Fold the left half to the right.": "right",
    "Fold the bottom half upward.": "up",
    "Fold the top half downward.": "down",
}
BOUNDS = re.compile(r"Visible sheet · rows (\d+) through (\d+), columns (\d+) through (\d+)\.")


def observed_bounds(snapshot):
    last = BOUNDS.findall(snapshot)[-1]
    return tuple(map(int, last))


def fold(bounds, layered, direction):
    top, bottom, left, right = bounds
    row_cut, col_cut = (top + bottom) // 2, (left + right) // 2
    for origin, (row, col) in layered.items():
        if (direction == "left" and col > col_cut) or (direction == "right" and col <= col_cut):
            layered[origin] = row, left + right - col
        if (direction == "up" and row > row_cut) or (direction == "down" and row <= row_cut):
            layered[origin] = top + bottom - row, col
    positions = list(layered.values())
    return min(r for r, _ in positions), max(r for r, _ in positions), min(c for _, c in positions), max(c for _, c in positions)


def label(position, suffix="unmarked"):
    row, col = position
    return f"Row {row}, column {col} · {suffix}"


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    directions_seen = set()
    for board in range(1, 9):
        expect(semantic_text(page, f"Round {board} of 8")).to_be_visible()
        expected_bounds = (1, 8, 1, 8)
        layered = {(row, col): (row, col) for row in range(1, 9) for col in range(1, 9)}
        for step in range(1, 4):
            expect(page.get_by_role("heading", name=f"Fold {step} of 3", exact=True)).to_be_visible()
            page.wait_for_function("""expected => Array.from(document.querySelectorAll('flt-semantics')).some(node =>
                (node.getAttribute('aria-label') || node.textContent || '').includes(expected))""",
                arg=f"Visible sheet · rows {expected_bounds[0]} through {expected_bounds[1]}, columns {expected_bounds[2]} through {expected_bounds[3]}.")
            snapshot = page.locator("body").aria_snapshot()
            current = observed_bounds(snapshot)
            assert current == expected_bounds, (current, expected_bounds, snapshot)
            direction, = {direction for wording, direction in DIRECTIONS.items() if wording in snapshot}
            directions_seen.add(direction)
            expected_bounds = fold(expected_bounds, layered, direction)
            press(page, "Fold sheet")
        expect(page.get_by_role("heading", name="The folded sheet is punched", exact=True)).to_be_visible()
        expect(button(page, "Mark the unfolded sheet")).to_be_enabled()
        expected_sheet = f"Visible sheet · rows {expected_bounds[0]} through {expected_bounds[1]}, columns {expected_bounds[2]} through {expected_bounds[3]}."
        page.wait_for_function("""expected => Array.from(document.querySelectorAll('flt-semantics')).some(node => {
            const label = node.getAttribute('aria-label') || node.textContent || '';
            return label.includes(expected) && label.includes('Punch at row');
        })""", arg=expected_sheet)
        snapshot = page.locator("body").aria_snapshot()
        punches = {(int(r), int(c)) for r, c in re.findall(r"Punch at row (\d+), column (\d+)\.", snapshot)}
        assert len(punches) == 2 and observed_bounds(snapshot) == expected_bounds, snapshot
        exact = {position for position, folded in layered.items() if folded in punches}
        assert len(exact) == 16
        if board == 1:
            page.wait_for_timeout(200)  # Capture the 180 ms Canvas transition after it settles.
            capture(page, button(page, "Mark the unfolded sheet"), "preview-paper-folding-punched-en", evidence)
        press(page, "Mark the unfolded sheet")
        expect(page.get_by_role("heading", name="Mark every hole in the unfolded sheet", exact=True)).to_be_visible()
        if board == 1:
            correct = min(exact)
            miss = max(exact)
            extra = min(layered.keys() - exact)
            expect(button(page, label(correct))).to_be_enabled()
            focus_with_tab(page, button(page, label(correct)))
            page.keyboard.press("Enter")
            press(page, label(extra))
            expect(button(page, label(extra, "marked"))).to_be_visible()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(button(page, label(correct, "marked"))).to_be_enabled()
            expect(button(page, label(extra, "marked"))).to_be_enabled()
            capture(page, button(page, "Review the folded sheet"), "preview-paper-folding-recovered-en", evidence)
            page.evaluate("window.dispatchEvent(new Event('blur'))")
            expect(page.get_by_role("heading", name="Session paused", exact=True)).to_be_visible()
            page.evaluate("window.dispatchEvent(new Event('focus'))")
            press(page, "Resume")
            expect(button(page, label(correct, "marked"))).to_be_enabled()
            wanted = exact - {correct, miss}
        else:
            wanted = exact
        for position in sorted(wanted):
            press(page, label(position))
        press(page, "Check holes")
        expect(page.get_by_role("heading", name="Review the unfolded holes", exact=True)).to_be_visible()
        if board == 1:
            expect(button(page, label(miss, "hole missed"))).to_be_visible()
            expect(button(page, label(extra, "marked in error"))).to_be_visible()
            capture(page, button(page, "Next round"), "preview-paper-folding-review-en", evidence)
        for position in exact - ({miss} if board == 1 else set()):
            expect(button(page, label(position, "hole found"))).to_be_visible()
        press(page, "Next round" if board < 8 else "See results")
    assert len(directions_seen) == 4
    expect(semantic_text(page, "In-app score: 98/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-paper-folding-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    assert "Gấp nửa trái sang phải." in page.locator("body").aria_snapshot()
    press(page, "Gấp giấy")
    press(page, "Đánh dấu trên tờ giấy đã mở")
    press(page, "Hàng 2, cột 1 · chưa đánh dấu")
    press(page, "Kiểm tra vị trí lỗ")
    expect(button(page, "Hàng 2, cột 4 · lỗ bị bỏ sót")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-paper-folding-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=SPA04",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: eight independently unfolded sheets, 127/128 holes with one extra, 98/100, keyboard, rapid marks and exact recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-spatial-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-paper-folding")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPA04", title="Paper Folding", slug="paper-folding")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

"""Solve the rendered models with discrete coordinate turns and inspect saved drag state."""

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
from web_smoke import QuietHandler, button, capture, enable_semantics, focus_with_tab, press, start_page


def quarter(cells, axis, angle):
    sign = 1 if angle > 0 else -1
    return frozenset(
        {
            "X": (x, -sign * z, sign * y),
            "Y": (sign * z, y, -sign * x),
            "Z": (-sign * y, sign * x, z),
        }[axis]
        for x, y, z in cells
    )


def solve(current, target):
    visited = {current}
    queue = deque([(current, [])])
    while queue:
        cells, moves = queue.popleft()
        if cells == target:
            return moves
        for axis in "XYZ":
            for angle in [-90, 90]:
                next_cells = quarter(cells, axis, angle)
                if next_cells not in visited:
                    visited.add(next_cells)
                    queue.append((next_cells, [*moves, (axis, angle)]))
    return None


def model(page, label):
    return page.get_by_role("img", name=re.compile(rf"^{label} · "))


def coordinates(control):
    label = control.get_attribute("aria-label")
    assert label, control.aria_snapshot()
    return frozenset(tuple(map(float, values)) for values in re.findall(
        r"\((-?\d+(?:\.\d+)?), (-?\d+(?:\.\d+)?), (-?\d+(?:\.\d+)?)\)", label
    ))


def drag(page, control):
    control.scroll_into_view_if_needed()
    rect = control.bounding_box()
    start_x = rect["x"] + rect["width"] * 0.3
    start_y = rect["y"] + rect["height"] * 0.46
    page.mouse.move(start_x, start_y)
    page.mouse.down()
    page.mouse.move(start_x + 47, start_y + 28, steps=12)
    page.mouse.up()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    axes = set()
    for index in range(1, 11):
        expect(semantic_text(page, f"Round {index} of 10")).to_be_visible()
        current = model(page, "Your model")
        target = model(page, "Target model")
        initial = coordinates(current)
        desired = coordinates(target)
        assert len(initial) == len(desired) == 8
        solution = solve(initial, desired)
        assert solution and len(solution) >= 3, (index, solution)
        axes.update(axis for axis, _ in solution)

        if index == 1:
            before = current.get_attribute("aria-label")
            drag(page, current)
            expect(current).not_to_have_attribute("aria-label", before)
            changed = current.get_attribute("aria-label")
            assert any(value % 1 for cell in coordinates(current) for value in cell)
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(current).to_have_attribute("aria-label", changed)
            capture(page, button(page, "Check orientation"), "preview-three-d-rotation-recovered-en", evidence)
            press(page, "Align to quarter turn")
            expect(current).not_to_have_attribute("aria-label", changed)
            assert all(value % 1 == 0 for cell in coordinates(current) for value in cell)
            press(page, "Undo turn")
            expect(current).to_have_attribute("aria-label", changed)
            press(page, "Reset orientation")
            expect(current).to_have_attribute("aria-label", before)
        else:
            oriented = initial
            for turn, (axis, angle) in enumerate(solution):
                name = f"Turn {axis} {angle} degrees"
                if index == 2 and not turn:
                    focus_with_tab(page, button(page, name))
                    page.keyboard.press("Enter")
                else:
                    press(page, name)
                oriented = quarter(oriented, axis, angle)
                next_label = current.get_attribute("aria-label")
                if coordinates(current) != oriented:
                    expect(current).not_to_have_attribute("aria-label", next_label)
                assert coordinates(current) == oriented, (index, turn, coordinates(current), oriented)
            assert oriented == desired
        press(page, "Check orientation")
        review = "The orientations differ" if index == 1 else "Orientation matched"
        expect(page.get_by_role("heading", name=review, exact=True)).to_be_visible()
        if index == 2:
            capture(page, button(page, "Next round"), "preview-three-d-rotation-matched-en", evidence)
        press(page, "Next round" if index < 10 else "See results")
    assert axes == {"X", "Y", "Z"}, axes
    expect(semantic_text(page, "In-app score: 90/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-three-d-rotation-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    current = model(page, "Mô hình của bạn")
    desired = coordinates(model(page, "Mô hình mẫu"))
    assert quarter(coordinates(current), "X", 90) == desired
    press(page, "Xoay quanh X 90 độ")
    press(page, "Kiểm tra hướng")
    expect(page.get_by_role("heading", name="Đã khớp hướng", exact=True)).to_be_visible()
    assert coordinates(current) == desired
    capture(page, button(page, "Kết thúc luyện tập"), "preview-three-d-rotation-practice-vi-dark", evidence)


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
                        color_scheme=scheme, entry="?game=SPA08",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: ten independently solved rotation models on all axes, "
                      "90/100 after one deliberate mismatch, and exact drag recovery, snap and undo.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-spatial-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-three-d-rotation")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="SPA08", title="3D Rotation", slug="three-d-rotation")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

"""Track real rendered animation frames and independently replay visible swaps."""

import argparse
import functools
import itertools
import re
import threading
import time
from collections import deque
from http.server import ThreadingHTTPServer
from io import BytesIO
from pathlib import Path

from PIL import Image
from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


MARKS = re.compile(r"Marked starting positions · ([A-D][1-3](?:, [A-D][1-3])*)")
SWAP = re.compile(r"([A-D][1-3]) and ([A-D][1-3]) swapped places\.")


def active_marks(page):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    match = MARKS.search(snapshot)
    assert match, snapshot
    return set(match[1].split(", "))


def select(page, label):
    control = page.get_by_role("checkbox", name=label, exact=True)
    expect(control).to_be_visible()
    expect(control).to_be_enabled()
    control.scroll_into_view_if_needed()
    bounds = control.bounding_box()
    assert bounds, label
    page.mouse.click(bounds["x"] + bounds["width"] / 2, bounds["y"] + bounds["height"] / 2)
    expect(control).to_be_checked()


def token_centers(screenshot):
    image = Image.open(BytesIO(screenshot)).convert("RGB")
    points = {
        (x, y)
        for y in range(0, image.height, 2)
        for x in range(0, image.width, 2)
        if image.getpixel((x, y)) == (35, 88, 68)
    }
    centers = []
    while points:
        start = points.pop()
        work = deque([start])
        visited = [start]
        while work:
            x, y = work.popleft()
            for neighbor in [(x - 2, y), (x + 2, y), (x, y - 2), (x, y + 2)]:
                if neighbor in points:
                    points.remove(neighbor)
                    work.append(neighbor)
                    visited.append(neighbor)
        if len(visited) > 210:
            xs, ys = zip(*visited)
            if all(42 <= max(axis) - min(axis) <= 60 for axis in (xs, ys)):
                centers.append(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2))
    return centers


def match_positions(previous, current):
    def cost(ordered):
        return sum((x - u)**2 + (y - v)**2 for (x, y), (u, v) in zip(previous, ordered))

    return min(itertools.permutations(current), key=cost)


def continuous(page, evidence):
    choose(page, "Continuous motion")
    press(page, "Try a practice round")
    assert active_marks(page) == {"B1"}
    capture(page, button(page, "Hide marks and start"), "preview-moving-target-mark-en", evidence)
    clip = {"x": 350, "y": 145, "width": 440, "height": 360}
    initial = token_centers(page.screenshot(clip=clip))
    assert len(initial) == 6, initial
    ordered = sorted(initial, key=lambda cell: (cell[1], cell[0]))
    started = time.monotonic()
    press(page, "Hide marks and start")
    expect(button(page, "Choose tracked positions")).to_be_disabled()
    assert not MARKS.search(page.locator("body").aria_snapshot())
    saw_motion = False
    frames = 0
    while True:
        frame = page.screenshot(clip=clip)
        positions = token_centers(frame)
        assert len(positions) == 6, positions
        matched = match_positions(ordered, positions)
        displacement = max(
            (x - u)**2 + (y - v)**2 for (x, y), (u, v) in zip(ordered, matched)
        )
        ordered = matched
        frames += 1
        if frames > 1 and displacement >= 16:
            if not saw_motion:
                (evidence / "preview-moving-target-motion-en.png").write_bytes(frame)
            saw_motion = True
        if page.get_by_role("heading", name="The objects have stopped", exact=True).count():
            break
        assert time.monotonic() - started < 8, "The real animation did not finish."
    final_positions = sorted(ordered, key=lambda cell: (cell[1], cell[0]))
    slot = final_positions.index(ordered[1])
    destination = "ABC"[slot % 3] + str(slot // 3 + 1)
    assert frames >= 10 and saw_motion and time.monotonic() - started >= 3, frames
    press(page, "Choose tracked positions")
    select(page, f"Position {destination}")
    press(page, "Check positions")
    expect(page.get_by_role("heading", name="1/1 targets found", exact=True)).to_be_visible()
    capture(page, button(page, "Done with practice"), "preview-moving-target-continuous-en", evidence)
    return frames


def stepped(page, evidence):
    choose(page, "Step by step")
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 8):
        expect(semantic_text(page, f"Round {index} of 7")).to_be_visible()
        tracked = active_marks(page)
        assert len(tracked) == 3
        press(page, "Hide marks and start")
        expect(page.get_by_role("heading", name="Swaps shown · 0/9", exact=True)).to_be_visible()
        assert not MARKS.search(page.locator("body").aria_snapshot())
        for step in range(1, 10):
            press(page, "Show next swap")
            heading = page.get_by_role("heading", name=f"Swaps shown · {step}/9", exact=True)
            expect(heading).to_be_visible()
            snapshot = " ".join(page.locator("body").aria_snapshot().split())
            swaps = SWAP.findall(snapshot)
            assert len(swaps) == 2, snapshot
            for first, second in swaps:
                if (first in tracked) != (second in tracked):
                    tracked ^= {first, second}
            if (index, step) == (1, 3):
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(heading).to_be_visible()
                assert SWAP.findall(" ".join(page.locator("body").aria_snapshot().split())) == swaps
                capture(page, button(page, "Show next swap"), "preview-moving-target-recovered-en", evidence)
        press(page, "Choose tracked positions")
        picked = sorted(tracked)
        if index == 1:
            picked[-1] = next(f"{column}{row}" for column in "ABCD" for row in "123" if f"{column}{row}" not in tracked)
        for destination in picked:
            select(page, f"Position {destination}")
        press(page, "Check positions")
        expect(
            page.get_by_role("heading", name=f"{2 if index == 1 else 3}/3 targets found", exact=True)
        ).to_be_visible()
        assert f"Targets finished at {', '.join(sorted(tracked, key=lambda cell: (cell[1], cell[0])))}." in page.locator("body").aria_snapshot()
        press(page, "Next round" if index < 7 else "See results")
    expect(semantic_text(page, "In-app score: 95/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-moving-target-result-en", evidence)


def vietnamese(page, evidence):
    choose(page, "Từng bước")
    press(page, "Thử một lượt tập")
    press(page, "Ẩn dấu và bắt đầu")
    for step in range(1, 6):
        press(page, "Hiện lượt đổi chỗ tiếp")
        expect(page.get_by_role("heading", name=f"Đã hiện {step}/5 lượt đổi chỗ", exact=True)).to_be_visible()
    press(page, "Chọn vị trí đã theo dõi")
    select(page, "Vị trí C1")
    press(page, "Kiểm tra vị trí")
    expect(page.get_by_role("heading", name="Tìm đúng 1/1 mục tiêu", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-moving-target-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                frames = None
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 900}, "light", continuous),
                    ("en-US", {"width": 1260, "height": 940}, "light", stepped),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=ATT04",
                    )
                    frames = run(page, evidence) or frames
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: tracked a token in {frames} real animation frames, stepped 20/21 at 95/100, recovered swap phase and Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-attention-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-moving-target")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="ATT04", title="Moving Target", slug="moving-target")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

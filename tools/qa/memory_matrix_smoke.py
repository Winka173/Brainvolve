"""Verify timed exposure and the three independent reconstruction layers."""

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


CELL = r"Row [1-5], column [1-5]"
STUDIED = re.compile(fr"({CELL}) · (Circle|Square|Triangle|Diamond), (Outline|Stripes|Dots|Solid)")


def english(page, evidence):
    choose(page, "Standard")
    press(page, "Start session")
    for index in range(1, 6):
        expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
        study = page.get_by_role("heading", name="Study the matrix")
        expect(study).to_be_visible()
        snapshot = page.locator("body").aria_snapshot()
        cells = sorted(STUDIED.findall(snapshot))
        assert len(cells) == 5 and len({position for position, _, _ in cells}) == 5, snapshot
        if index == 1:
            capture(page, study, "preview-memory-matrix-study-en", evidence)
        positions = page.get_by_role("heading", name="Mark the occupied squares")
        expect(positions).to_be_visible(timeout=12000)
        assert not STUDIED.findall(page.locator("body").aria_snapshot())
        expect(button(page, "Continue to shapes")).to_be_disabled()
        for location, _, _ in cells:
            press(page, location)
            expect(button(page, f"{location} · marked")).to_be_visible()
        press(page, "Continue to shapes")
        for location, shape, _ in cells:
            choose(page, shape)
            press(page, f"{location} · marked")
            expect(button(page, f"{location} · {shape}")).to_be_visible()
        press(page, "Continue to textures")
        for part, (location, shape, texture) in enumerate(cells, start=1):
            applied = texture
            if index == part == 1:
                applied = "Outline" if texture != "Outline" else "Stripes"
            choose(page, applied)
            press(page, f"{location} · {shape}")
            label = f"{location} · {shape}, {applied}"
            expect(button(page, label)).to_be_visible()
            if index == part == 1:
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(page.get_by_role("heading", name="Add the textures")).to_be_visible()
                expect(semantic_text(page, "1 of 5 complete")).to_be_visible()
                expect(button(page, label)).to_be_visible()
                capture(page, button(page, label), "preview-memory-matrix-recovered-en", evidence)
        press(page, "Check matrix")
        score = f"{4 if index == 1 else 5} of 5 exact tiles"
        expect(page.get_by_role("heading", name=score, exact=True)).to_be_visible()
        expect(semantic_text(page, "5 of 5 positions found")).to_be_visible()
        press(page, "Next round" if index < 5 else "See results")
    expect(semantic_text(page, "In-app score: 96/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-memory-matrix-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    expect(page.get_by_role("heading", name="Đánh dấu các ô có hình")).to_be_visible(timeout=14000)
    first, middle, last = (f"Hàng {row}, cột 2" for row in [1, 2, 3])
    for location in [first, middle, last]:
        press(page, location)
    press(page, "Tiếp tục đến phần hình")
    press(page, f"{first} · đã đánh dấu")
    press(page, f"{last} · đã đánh dấu")
    choose(page, "Hình vuông")
    press(page, f"{middle} · đã đánh dấu")
    press(page, "Tiếp tục đến phần họa tiết")
    press(page, f"{middle} · Hình vuông")
    press(page, f"{last} · Hình tròn")
    choose(page, "Sọc")
    press(page, f"{first} · Hình tròn")
    press(page, "Kiểm tra ma trận")
    expect(page.get_by_role("heading", name="Đúng cả hình và họa tiết ở 2/3 ô")).to_be_visible()
    expect(semantic_text(page, "Nhớ đúng 3/3 vị trí")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-memory-matrix-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 860}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MEM19",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 24/25 exact tiles, no residual study cues, recovered texture layer and bilingual reconstruction.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-memory-matrix")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM19", title="Memory Matrix", slug="memory-matrix")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

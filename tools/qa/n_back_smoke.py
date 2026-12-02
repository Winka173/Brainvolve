"""Play the natural cue cadence and derive balanced scores from rendered cues."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


CUE = re.compile(r"Cue · (Circle|Square|Triangle|Diamond|Star|Hexagon)")


def shape(page):
    view = page.locator("body").aria_snapshot()
    cues = set(CUE.findall(view))
    assert len(cues) == 1, view
    return cues.pop()


def heading(page, title):
    visible = page.get_by_role("heading", name=title, exact=True)
    expect(visible).to_be_visible(timeout=12000)
    return visible


def english(page, evidence):
    press(page, "Start session")
    warmup = heading(page, "Warm-up cue 1 of 1")
    expect(button(page, "Shape · Same")).to_have_count(0)
    previous = shape(page)
    capture(page, warmup, "preview-n-back-warmup-en", evidence)
    skipped = False
    matches = 0
    for index in range(1, 19):
        heading(page, f"Cue {index} of 18")
        current = shape(page)
        match = current == previous
        matches += match
        previous = current
        if index > 1 and not match and not skipped:
            skipped = True
            continue
        action = "Same" if match else "Different"
        press(page, f"Shape · {action}")
        if index == 1:
            saved = f"Saved as {action.lower()}"
            expect(semantic_text(page, saved)).to_be_visible()
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            heading(page, "Cue 1 of 18")
            assert shape(page) == current
            expect(semantic_text(page, saved)).to_be_visible()
            expect(button(page, "Shape · Same")).to_be_disabled()
            capture(page, button(page, "Shape · Same"), "preview-n-back-recovered-en", evidence)
    assert skipped and matches == 6
    heading(page, "Comparison results")
    review = page.locator("body").aria_snapshot()
    assert "Matches found · 6/6" in review, review
    assert "Different cues rejected · 11/12" in review, review
    assert "Missed responses · 1" in review, review
    press(page, "See results")
    expect(semantic_text(page, "In-app score: 96/100")).to_be_visible()
    expect(semantic_text(page, "17 of 18 correct decisions")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-n-back-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    heading(page, "Tín hiệu khởi động 1/1")
    heading(page, "Tín hiệu 1/3")
    press(page, "Hình · Giống")
    press(page, "Vị trí · Khác")
    heading(page, "Tín hiệu 2/3")
    press(page, "Hình · Khác")
    heading(page, "Tín hiệu 3/3")
    press(page, "Hình · Giống")
    press(page, "Vị trí · Khác")
    heading(page, "Kết quả so sánh")
    review = page.locator("body").aria_snapshot()
    for message in ["Nhận ra giống · 2/2", "Phân biệt khác · 2/2", "Bỏ lỡ · 1"]:
        assert message in review, review
    capture(page, button(page, "Kết thúc luyện tập"), "preview-n-back-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 850}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=MEM20",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 17/18 decisions at 96/100, exact response recovery, real timeout and bilingual two-channel practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-n-back")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="MEM20", title="N-Back", slug="n-back")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

"""Solve the visible numeric and mixed trails, then verify path recovery."""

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


NODE = re.compile(r'button "Node (\d+|[A-Z])"')


def path_order(label):
    if label.isdigit():
        return int(label), 0
    return ord(label) - ord("A") + 1, 1


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for round_no in range(1, 6):
        expect(semantic_text(page, f"Round {round_no} of 5")).to_be_visible()
        snapshot = page.locator("body").aria_snapshot()
        labels = NODE.findall(snapshot)
        assert len(set(labels)) == 15, snapshot
        path = sorted(labels, key=path_order)[:10]
        assert path == ["1", "A", "2", "B", "3", "C", "4", "D", "5", "E"], path
        for index, label in enumerate(path, 1):
            name = f"Node {label}"
            if round_no == index == 1:
                focus_with_tab(page, button(page, name))
                page.keyboard.press("Enter")
            else:
                press(page, name)
            expect(button(page, f"Node {label} · Linked")).to_be_disabled()
            if round_no == 1 and index == 2:
                decoy = sorted(set(labels) - set(path), key=path_order)[0]
                press(page, f"Node {decoy}")
                expect(button(page, f"Node {decoy} · Out of order")).to_be_disabled()
                expect(semantic_text(page, "2 of 10 linked")).to_be_visible()
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(button(page, "Node 1 · Linked")).to_be_disabled()
                expect(button(page, "Node A · Linked")).to_be_disabled()
                expect(button(page, f"Node {decoy} · Out of order")).to_be_disabled()
                capture(page, button(page, "Node 2"), "preview-trail-connect-recovered-en", evidence)
        expect(semantic_text(page, f"Trail complete · {int(round_no == 1)} out-of-order choices")).to_be_visible()
        if round_no == 1:
            capture(page, button(page, "Next round"), "preview-trail-connect-path-en", evidence)
        press(page, "Next round" if round_no < 5 else "See results")
    expect(semantic_text(page, "In-app score: 98/100")).to_be_visible()
    expect(semantic_text(page, "Linked · 50. Out-of-order choices · 1.")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-trail-connect-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    press(page, "Điểm 1")
    press(page, "Điểm 2")
    expect(button(page, "Điểm 2 · Sai thứ tự")).to_be_disabled()
    for label in ("A", "2", "B"):
        press(page, f"Điểm {label}")
    expect(semantic_text(page, "Hoàn tất đường nối · 1 lượt chọn sai thứ tự")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-trail-connect-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1120, "height": 950}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=ATT12",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: five independently ordered paths, 50 links with one error at 98/100, keyboard, exact trail and rejection recovery, Vietnamese practice.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-attention-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-trail-connect")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="ATT12", title="Trail Connect", slug="trail-connect")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

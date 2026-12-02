"""Infer hypotheses from rendered evidence and classify every live card."""

import argparse
import functools
import itertools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from visual_snapshot_smoke import choose
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


ATTRIBUTES = {
    "Shape": ("Circle", "Square"),
    "Texture": ("Stripes", "Dots"),
    "Quantity": ("1", "2"),
    "Size": ("Small", "Large"),
    "Frame": ("Single", "Double"),
    "Badge": ("P", "Q"),
}
PROFILE = r"Shape = (Circle|Square) · Texture = (Stripes|Dots) · Quantity = ([12]) · Size = (Small|Large) · Frame = (Single|Double) · Badge = ([PQ])"
EXAMPLE = re.compile(r"Example \d+ · (Fits|Does not fit) " + PROFILE)
PROBE = re.compile(r"New card (\d+) " + PROFILE)


def hypotheses():
    universe = list(itertools.product(*ATTRIBUTES.values()))
    outcomes = set()
    for terms, thresholds in [(2, ({2}, {1, 2}, {1})), (3, ({2, 3},))]:
        for indices in itertools.combinations(range(6), terms):
            for expected in itertools.product(*(list(ATTRIBUTES.values())[index] for index in indices)):
                for accept in thresholds:
                    signature = frozenset(
                        profile for profile in universe
                        if sum(profile[index] == item for index, item in zip(indices, expected)) in accept
                    )
                    outcomes.add(signature)
    assert len(outcomes) == 310
    return outcomes


def solve(page, allowed):
    snapshot = " ".join(page.locator("body").aria_snapshot().split())
    labeled = [(row[0] == "Fits", tuple(row[1:])) for row in EXAMPLE.findall(snapshot)]
    unseen = {int(row[0]): tuple(row[1:]) for row in PROBE.findall(snapshot)}
    assert len(unseen) == 6 and {label for label, _ in labeled} == {False, True}, snapshot
    valid = [
        rule for rule in allowed if all((profile in rule) == expected for expected, profile in labeled)
    ]
    assert len(valid) == 1, snapshot
    return labeled, unseen, valid[0]


def select(page, label):
    control = page.get_by_role("radio", name=label, exact=True)
    expect(control).to_be_visible()
    expect(control).to_be_enabled()
    control.scroll_into_view_if_needed()
    bounds = control.bounding_box()
    assert bounds, label
    page.mouse.click(bounds["x"] + bounds["width"] / 2, bounds["y"] + bounds["height"] / 2)
    expect(control).to_be_checked()


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    allowed = hypotheses()
    for index in range(1, 9):
        expect(semantic_text(page, f"Round {index} of 8")).to_be_visible()
        labeled, items, rule = solve(page, allowed)
        assert sum(profile in rule for profile in items.values()) == 3
        if index == 1:
            expect(button(page, "Check classifications")).to_be_disabled()
            capture(page, button(page, "Check classifications"), "preview-rule-discovery-board-en", evidence)
        for card, profile in items.items():
            expected = profile in rule
            picked = not expected if (index, card) == (1, 1) else expected
            label = f"Card {card} · {'Fits' if picked else 'Does not fit'}"
            select(page, label)
            if (index, card) == (1, 1):
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(page.get_by_role("radio", name=label, exact=True)).to_be_checked()
                assert solve(page, allowed) == (labeled, items, rule)
                capture(page, button(page, "Check classifications"), "preview-rule-discovery-recovered-en", evidence)
        press(page, "Check classifications")
        expect(page.get_by_role("heading", name="Hidden rule", exact=True)).to_be_visible()
        expect(semantic_text(page, f"{5 if index == 1 else 6}/6 cards classified correctly")).to_be_visible()
        if index == 1:
            capture(page, button(page, "Next round"), "preview-rule-discovery-graded-en", evidence)
        press(page, "Next round" if index < 8 else "See results")
    expect(semantic_text(page, "In-app score: 98/100")).to_be_visible()
    expect(semantic_text(page, "47/48 cards classified correctly")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-rule-discovery-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    select(page, "Thẻ 1 · Khớp")
    select(page, "Thẻ 2 · Khớp")
    press(page, "Kiểm tra phân loại")
    expect(semantic_text(page, "Phân loại đúng 1/2 thẻ")).to_be_visible()
    expect(semantic_text(page, "Cần đúng điều kiện Họa tiết = Chấm.")).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-rule-discovery-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 1490}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=LOG19",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 47/48 at 98/100, one hypothesis per rendered board, recovered classification and Vietnamese review.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-rule-discovery")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG19", title="Rule Discovery", slug="rule-discovery")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

"""Solve the statements shown to players and verify role edits and persistence."""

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


CLAUSES = (
    (r"([A-F]) is truthful\.", lambda a: a),
    (r"([A-F]) is a liar\.", lambda a: not a),
    (r"Both ([A-F]) and ([A-F]) are truthful\.", lambda a, b: a and b),
    (r"At least one of ([A-F]) and ([A-F]) is truthful\.", lambda a, b: a or b),
    (r"Exactly one of ([A-F]) and ([A-F]) is truthful\.", lambda a, b: a != b),
    (r"Neither ([A-F]) nor ([A-F]) is truthful\.", lambda a, b: not (a or b)),
    (r"If ([A-F]) is truthful, then ([A-F]) is truthful\.", lambda a, b: not a or b),
)
STATEMENT = re.compile("|".join(fr"(?P<op{index}>{pattern})" for index, (pattern, _) in enumerate(CLAUSES)))


def solve(page):
    snapshot = page.locator("body").aria_snapshot()
    parsed = []
    for sentence in STATEMENT.finditer(snapshot):
        index = int(sentence.lastgroup.removeprefix("op"))
        pattern, evaluate = CLAUSES[index]
        parsed.append((evaluate, re.fullmatch(pattern, sentence.group()).groups()))
    assert len(parsed) == 6, snapshot
    choices = list("ABCDEF")
    solutions = []
    for values in itertools.product((False, True), repeat=6):
        roles = dict(zip(choices, values))
        if all(roles[speaker] == evaluate(*(roles[operand] for operand in args))
               for speaker, (evaluate, args) in zip(choices, parsed)):
            solutions.append(roles)
    assert len(solutions) == 1, snapshot
    return solutions[0]


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for round_number in range(1, 7):
        expect(semantic_text(page, f"Round {round_number} of 6")).to_be_visible()
        expect(semantic_text(page, "0 of 6 roles assigned")).to_be_visible()
        expected = solve(page)
        check = button(page, "Check roles")
        expect(check).to_be_disabled()
        if round_number == 1:
            capture(page, page.get_by_role("heading", name="Who is telling the truth?"),
                    "preview-truth-lies-board-en", evidence)
        for index, (speaker, honest) in enumerate(expected.items(), start=1):
            picked = not honest if (round_number, index) == (1, 1) else honest
            label = f"Speaker {speaker} · {'Truthful' if picked else 'Liar'}"
            if (round_number, index) == (1, 2):
                choose(page, f"Speaker {speaker} · {'Liar' if picked else 'Truthful'}")
            choose(page, label)
            expect(semantic_text(page, f"{index} of 6 roles assigned")).to_be_visible()
            if (round_number, index) == (1, 1):
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Resume")
                expect(semantic_text(page, "1 of 6 roles assigned")).to_be_visible()
                selected = page.get_by_role("checkbox", name=label, exact=True)
                expect(selected).to_be_checked()
                assert solve(page) == expected
                capture(page, selected, "preview-truth-lies-recovered-en", evidence)
        press(page, "Check roles")
        label = f"{5 if round_number == 1 else 6} of 6 roles correct"
        expect(page.get_by_role("heading", name=label, exact=True)).to_be_visible()
        press(page, "Next round" if round_number < 6 else "See results")
    expect(semantic_text(page, "In-app score: 97/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-truth-lies-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    choose(page, "Người A · Nói thật")
    choose(page, "Người B · Nói dối")
    choose(page, "Người C · Nói thật")
    press(page, "Kiểm tra các vai")
    expect(page.get_by_role("heading", name="Đúng 2/3 vai")).to_be_visible()
    expect(page.get_by_role("heading", name="Người A", exact=True)).to_be_visible()
    review = page.locator("body").aria_snapshot()
    assert "Bạn chọn · Nói thật" in review, review
    capture(page, button(page, "Kết thúc luyện tập"), "preview-truth-lies-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1180, "height": 1400}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=LOG05",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 35/36 at 97/100, exhaustive rendered-clue proof, exact role recovery and Vietnamese review.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-truth-lies")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG05", title="Truth & Lies", slug="truth-lies")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

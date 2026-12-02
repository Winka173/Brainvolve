"""Solve the visible case ledgers and grade citations independently."""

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


DOSSIER = re.compile(r'radio "Dossier ([^"]+?) · ([^"]+)"')
EVIDENCE = re.compile(r'checkbox "Evidence (\d+) · ([^"]+?)\. .*? (Requires|Any of|All of) · ([^"]+)"')


def solve(page):
    view = " ".join(page.locator("body").aria_snapshot().split())
    dossiers = {
        name: dict(part.split(" = ", 1) for part in notes.split(" · "))
        for name, notes in DOSSIER.findall(view)
    }
    records = {}
    for number, source, condition, facts in EVIDENCE.findall(view):
        columns = dict(part.split(" = ", 1) for part in facts.split(" · "))
        check = any if condition == "Any of" else all
        compatible = {
            name for name, profile in dossiers.items()
            if check(profile[key] in value.split(" / ") for key, value in columns.items())
        }
        records[int(number)] = (source, compatible)
    assert len(dossiers) == 5 and len(records) == 5, view
    survivors = set.intersection(*(people for _, people in records.values()))
    assert len(survivors) == 1, (view, survivors)
    person = next(iter(survivors))
    minimum = next(
        group for size in range(1, 6)
        for group in itertools.combinations(records, size)
        if set.intersection(*(records[key][1] for key in group)) == {person}
    )
    return dossiers, records, person, minimum


def click_semantic(page, control):
    expect(control).to_be_visible()
    expect(control).to_be_enabled()
    control.scroll_into_view_if_needed()
    viewport = page.viewport_size
    for _ in range(8):
        bounds = control.bounding_box()
        if bounds:
            x = bounds["x"] + bounds["width"] / 2
            y = bounds["y"] + bounds["height"] / 2
            if 0 < y < viewport["height"] and 0 < x < viewport["width"]:
                page.mouse.click(x, y)
                return
            page.mouse.move(viewport["width"] / 2, viewport["height"] / 2)
            page.mouse.wheel(0, viewport["height"] * (0.55 if y >= viewport["height"] else -0.55))
        page.evaluate("new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)))")
    raise AssertionError(f"Control remains outside the viewport. {control.aria_snapshot()}")


def select(page, role, prefix):
    control = page.get_by_role(role, name=re.compile(r"^" + re.escape(prefix)))
    click_semantic(page, control)
    expect(control).to_be_checked()
    return control


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 4):
        expect(semantic_text(page, f"Round {index} of 3")).to_be_visible()
        initial = solve(page)
        _, records, name, minimum = initial
        if index == 1:
            expect(button(page, "Check verdict")).to_be_disabled()
            capture(page, button(page, "Check verdict"), "preview-detective-logic-case-en", evidence)
        cited = minimum[:1] if index == 1 else minimum
        for key in cited:
            control = select(page, "checkbox", f"Evidence {key} · {records[key][0]}.")
        verdict = select(page, "radio", f"Dossier {name} ·")
        if index == 1:
            page.reload(wait_until="domcontentloaded")
            enable_semantics(page)
            press(page, "Resume")
            expect(control).to_be_checked()
            expect(verdict).to_be_checked()
            assert solve(page) == initial
            capture(page, button(page, "Check verdict"), "preview-detective-logic-recovered-en", evidence)
        click_semantic(page, button(page, "Check verdict"))
        points = 50 if index == 1 else 100
        expect(
            page.get_by_role("heading", name=f"Conclusion · {name} · {points}/100", exact=True)
        ).to_be_visible()
        view = " ".join(page.locator("body").aria_snapshot().split())
        assert f"Shortest proof · {len(minimum)} clues." in view, view
        if index == 1:
            assert "Your citations still allow these people" in view, view
            capture(page, button(page, "Next round"), "preview-detective-logic-review-en", evidence)
        else:
            assert "Your citations identify one person." in view, view
        click_semantic(page, button(page, "Next round" if index < 3 else "See results"))
    expect(semantic_text(page, "3/3 correct verdicts")).to_be_visible()
    expect(semantic_text(page, "In-app score: 83/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-detective-logic-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    select(page, "checkbox", "Chứng cứ 1 · Sổ cửa.")
    select(page, "checkbox", "Chứng cứ 3 · Thẻ đã đối chiếu.")
    select(page, "radio", "Hồ sơ Robin ·")
    click_semantic(page, button(page, "Kiểm tra kết luận"))
    expect(
        page.get_by_role("heading", name="Kết luận · Robin · 100/100", exact=True)
    ).to_be_visible()
    expect(semantic_text(page, "Các chứng cứ đã chọn xác định được một người.")).to_be_visible()
    page.mouse.move(200, 350)
    page.mouse.wheel(0, -1700)
    capture(page, page.get_by_role("heading", name="Tấm thẻ hoa lan", exact=True), "preview-detective-logic-practice-vi-dark", evidence)


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1260, "height": 1640}, "light", english),
                    ("vi-VN", {"width": 393, "height": 824}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=LOG20",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: 3/3 verdicts at 83/100 with one incomplete proof, exact recovery and Vietnamese alternate proof.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-logic-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-detective-logic")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="LOG20", title="Detective Logic", slug="detective-logic")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

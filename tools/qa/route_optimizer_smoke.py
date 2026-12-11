"""Find the cheapest route on each announced map by enumerating simple routes, then tap it in."""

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

LANG = {
    "en": (r"^Place ([A-Z]), (.+)\. Roads: (.+)$", r"([A-Z]) costs (\d)", "start", "goal", "checkpoint"),
    "vi": (r"^Điểm ([A-Z]), (.+)\. Đường: (.+)$", r"([A-Z]) giá (\d)", "điểm đầu", "đích", "trạm bắt buộc"),
}


def places(page, lang):
    pattern, road_re, *_ = LANG[lang]
    texts = page.evaluate("""() => [...document.querySelectorAll('flt-semantics[role=button]')]
        .map(n => (n.getAttribute('aria-label') || n.textContent || '').trim())""")
    found = {}
    for text in texts:
        m = re.match(pattern, text)
        if m:
            found[m.group(1)] = (m.group(2), {a: int(c) for a, c in re.findall(road_re, m.group(3))}, text)
    return found


def best_route(found, lang):
    _, _, start_word, goal_word, via_word = LANG[lang]
    start = next(p for p, (role, _, _) in found.items() if start_word in role.split(", "))
    goal = next(p for p, (role, _, _) in found.items() if goal_word in role.split(", "))
    via = next((p for p, (role, _, _) in found.items() if via_word in role.split(", ")), None)
    routes = []

    def walk(path, cost):
        if path[-1] == goal:
            if via is None or via in path:
                routes.append((cost, path))
            return
        for nxt, c in found[path[-1]][1].items():
            if nxt not in path:
                walk(path + [nxt], cost + c)

    walk([start], 0)
    routes.sort()
    return routes


def tap_route(page, lang, route, keyboard=False, on_tap=None):
    for i, place in enumerate(route[1:]):
        label = places(page, lang)[place][2]
        if keyboard and i == 0:
            focus_with_tab(page, button(page, label))
            page.keyboard.press("Enter")
        else:
            press(page, label)
        expect(button(page, label)).to_have_count(0)
        if on_tap:
            on_tap(i + 1)


def english(page, evidence):
    choose(page, "Advanced")
    press(page, "Start session")
    for index in range(1, 6):
        expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
        routes = best_route(places(page, "en"), "en")
        best = routes[0][0]
        if index == 1:
            cost, route = next(r for r in routes if r[0] > best and len(r[1]) >= 3)

            def recover(taps):
                if taps == 2:
                    page.wait_for_timeout(400)
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    press(page, "Resume")
                    capture(page, button(page, "Start again"), "preview-route-optimizer-recovered-en", evidence)
            tap_route(page, "en", route, on_tap=recover)
            press(page, "Check route")
            heading = f"Route cost {cost}, the best is {best}"
        else:
            tap_route(page, "en", routes[0][1], keyboard=index == 2)
            press(page, "Check route")
            heading = f"Cheapest route, cost {best}"
        expect(page.get_by_role("heading", name=heading, exact=True)).to_be_visible()
        if index == 2:
            capture(page, button(page, "Next round"), "preview-route-optimizer-correct-en", evidence)
        press(page, "Next round" if index < 5 else "See results")
    expect(semantic_text(page, "In-app score: 80/100")).to_be_visible()
    capture(page, button(page, "Set up a new session"), "preview-route-optimizer-result-en", evidence)


def vietnamese(page, evidence):
    press(page, "Thử một lượt tập")
    routes = best_route(places(page, "vi"), "vi")
    tap_route(page, "vi", routes[0][1])
    press(page, "Kiểm tra lộ trình")
    expect(page.get_by_role("heading", name=f"Lộ trình rẻ nhất, chi phí {routes[0][0]}", exact=True)).to_be_visible()
    capture(page, button(page, "Kết thúc luyện tập"), "preview-route-optimizer-practice-vi-dark", evidence)


def chrome(build_dir, evidence):
    handler = functools.partial(QuietHandler, directory=str(build_dir))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                for locale, viewport, scheme, run in [
                    ("en-US", {"width": 1150, "height": 1500}, "light", english),
                    ("vi-VN", {"width": 393, "height": 1500}, "dark", vietnamese),
                ]:
                    page, external, errors = start_page(
                        browser, url, viewport=viewport, locale=locale,
                        color_scheme=scheme, entry="?game=PRB08",
                    )
                    run(page, evidence)
                    assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}: five announced nine-place Advanced maps with checkpoints, cheapest "
                      "route found by enumerating every simple route, 80/100 after one deliberately dearer route, "
                      "keyboard tap and exact recovery.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-problem-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-route-optimizer")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence, game_id="PRB08", title="Route Optimizer", slug="route-optimizer")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

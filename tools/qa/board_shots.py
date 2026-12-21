"""Screenshot the first round of several boards from the board preview.

python -X utf8 tools/qa/board_shots.py --build build/qa-board-preview-web --out build/board-shots --tag after
"""
import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import sync_playwright

from web_smoke import QuietHandler, enable_semantics, start_page

GAMES = ["LOG04", "MAT08", "ATT05", "LOG09", "LOG12", "MAT15", "PAT03",
         "SPA04", "MEM05", "LOG10", "LOG08", "MAT09"]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--build", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--tag", default="shot")
    parser.add_argument("--games", default=",".join(GAMES))
    parser.add_argument("--dark", action="store_true")
    parser.add_argument("--tap", action="store_true",
                        help="also tap an answer and capture the effect mid-flight")
    args = parser.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    handler = functools.partial(QuietHandler, directory=args.build)
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/"
        with sync_playwright() as playwright:
            browser = playwright.chromium.launch(channel="chrome", headless=True)
            for game in args.games.split(","):
                entry = f"?game={game}" + ("&dark=1" if args.dark else "")
                page, _, _ = start_page(
                    browser, url, viewport={"width": 412, "height": 900},
                    locale="en-US", entry=entry,
                )
                try:
                    start = page.get_by_role("button", name=re.compile(r"^Start"))
                    start.first.wait_for(timeout=int(__import__("os").environ.get("START_TIMEOUT", "20000")))
                    start.first.click()
                    page.wait_for_timeout(1500)
                    english = page.get_by_role("button", name="English", exact=True)
                    if english.count():
                        english.first.click()
                        page.wait_for_timeout(900)
                    page.screenshot(path=str(out / f"{args.tag}-{game}.png"))
                    if args.tap:
                        skip = {"Pause", "Help", "Back", "Rules", "Settings"}
                        buttons = page.get_by_role("button")
                        for i in range(buttons.count()):
                            b = buttons.nth(i)
                            name = (b.get_attribute("aria-label") or b.inner_text() or "").strip()
                            if name and name not in skip and b.is_enabled() and b.bounding_box() and b.bounding_box()["y"] > 260:
                                b.click()
                                break
                        page.wait_for_timeout(170)
                        page.screenshot(path=str(out / f"{args.tag}-{game}-tap1.png"))
                        page.wait_for_timeout(250)
                        page.screenshot(path=str(out / f"{args.tag}-{game}-tap2.png"))
                    print("shot", game)
                except Exception as error:  # noqa: BLE001
                    page.screenshot(path=str(out / f"{args.tag}-{game}-fail.png"))
                    print("FAIL", game, str(error)[:120])
                page.context.close()
            browser.close()
        server.shutdown()


if __name__ == "__main__":
    main()

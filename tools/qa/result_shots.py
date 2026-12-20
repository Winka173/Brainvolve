"""Play Boolean Challenge (LOG12) to the end, picking "True", and capture the
result card while it animates and after it settles.

python -X utf8 tools/qa/result_shots.py --build build/qa-board-after-web --out build/board-shots
"""
import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import sync_playwright

from web_smoke import QuietHandler, start_page


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--build", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--game", default="LOG12")
    parser.add_argument("--answer", default="True")
    args = parser.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    handler = functools.partial(QuietHandler, directory=args.build)
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/"
        with sync_playwright() as playwright:
            browser = playwright.chromium.launch(channel="chrome", headless=True)
            page, _, _ = start_page(browser, url, viewport={"width": 412, "height": 900},
                                    locale="en-US", entry=f"?game={args.game}")
            page.get_by_role("button", name="Start session", exact=True).click()
            page.wait_for_timeout(1200)
            advance = re.compile(r"^(Next|Continue|See results|View results|Finish)", re.I)
            for step in range(40):
                done = page.get_by_text(re.compile(r"In-app score"))
                if done.count():
                    break
                answer = page.get_by_role("button", name=args.answer, exact=True)
                if answer.count() and answer.first.is_enabled():
                    answer.first.click()
                    page.wait_for_timeout(250)
                    if step == 2:
                        page.screenshot(path=str(out / f"result-{args.game}-mid.png"))
                nxt = page.get_by_role("button", name=advance)
                if nxt.count() and nxt.first.is_enabled():
                    nxt.first.click()
                page.wait_for_timeout(500)
            page.wait_for_timeout(350)
            page.screenshot(path=str(out / f"result-{args.game}-a.png"))
            page.wait_for_timeout(1600)
            page.screenshot(path=str(out / f"result-{args.game}-b.png"))
            print("done", page.get_by_text(re.compile(r"In-app score")).count())
            browser.close()
        server.shutdown()


if __name__ == "__main__":
    main()

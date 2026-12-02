"""Verify real primary tabs, keyboard access, and localized navigation in Chrome."""

import argparse
import functools
import re
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright

from daily_training_smoke import solve_round
from settings_smoke import click
from web_smoke import QuietHandler, button, capture, focus_with_tab, press, start_page


def tab(page, label):
    return page.get_by_role("tab", name=re.compile(rf"^{re.escape(label)}(?:\s|$)"))


def selected(page, label):
    expect(tab(page, label)).to_have_attribute("aria-selected", "true")


def run(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}/"
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1280, "height": 860}, locale="en-US",
                )
                for name in ("Home", "Train", "Games", "Insights", "Journey"):
                    expect(tab(page, name)).to_be_visible()
                selected(page, "Home")
                focus_with_tab(page, tab(page, "Train"))
                page.keyboard.press("Enter")
                selected(page, "Train")
                expect(page.get_by_role("heading", name="Daily Training", exact=True)).to_be_visible()
                click(page, tab(page, "Games"))
                selected(page, "Games")
                memory = page.get_by_role("button", name=re.compile(r"^Memory Grid\b"))
                click(page, memory)
                expect(page.get_by_role("tablist")).to_have_count(0)
                click(page, page.get_by_role("switch", name=re.compile("Self-paced preview")))
                press(page, "Start session")
                for number in range(1, 6):
                    solve_round(page, number)
                expect(page.get_by_text("500 / 500", exact=True)).to_be_visible()
                press(page, "Done")
                selected(page, "Games")
                click(page, tab(page, "Insights"))
                selected(page, "Insights")
                record = page.get_by_role("heading", name=re.compile(r"^Memory Grid.*500 \/ 500", re.S))
                expect(record).to_be_visible()
                page.mouse.move(0, 0)
                page.wait_for_timeout(250)
                capture(page, record, "web-primary-navigation-insights-en", evidence)
                click(page, tab(page, "Journey"))
                selected(page, "Journey")
                expect(page.get_by_role("group", name=re.compile(r"^10 XP earned\b"))).to_be_visible()
                click(page, tab(page, "Home"))
                selected(page, "Home")
                expect(button(page, "Play Memory Grid")).to_be_enabled()
                assert not external and not errors, (external, errors)
                print("Chrome: keyboard reached Train, Games launched a real 500/500 session, and Insights and Journey reflected the same completion.")

                mobile, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824}, locale="vi-VN", color_scheme="dark",
                )
                for name in ("Trang chủ", "Luyện tập", "Trò chơi", "Thống kê", "Hành trình"):
                    expect(tab(mobile, name)).to_be_visible()
                click(mobile, tab(mobile, "Luyện tập"))
                selected(mobile, "Luyện tập")
                progress = mobile.get_by_text(re.compile("Đã hoàn thành 0.*Đã bỏ qua 0")).first
                expect(progress).to_be_visible()
                mobile.mouse.move(0, 0)
                mobile.wait_for_timeout(250)
                capture(mobile, progress, "web-primary-navigation-train-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print("Chrome: five named tabs and the actual Daily Training page worked in the narrow Vietnamese theme.")
        finally:
            server.shutdown()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--evidence", default="build/audit-evidence")
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    run(Path(args.build).resolve(), evidence)


if __name__ == "__main__":
    main()

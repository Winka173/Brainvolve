"""Exercise the built Flutter app in an isolated Chrome session."""

import argparse
import functools
import re
import threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright


class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, *_):
        pass


def start_page(browser, url, *, viewport, locale, color_scheme="light"):
    context = browser.new_context(
        viewport=viewport,
        locale=locale,
        color_scheme=color_scheme,
        service_workers="block",
    )
    external = []
    errors = []
    page = context.new_page()

    def route_request(route):
        if route.request.url.startswith(url):
            route.continue_()
        else:
            external.append(route.request.url)
            route.abort()

    context.route("http*://**/*", route_request)
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.on(
        "response",
        lambda response: errors.append(f"{response.status} {response.url}")
        if response.status >= 400 else None,
    )
    page.on("console", lambda message: errors.append(message.text)
            if message.type == "error" else None)
    page.goto(url, wait_until="networkidle")
    page.locator("flt-semantics-placeholder").wait_for(state="attached")
    page.locator("flt-semantics-placeholder").dispatch_event("click")
    return page, external, errors


def button(page, label):
    return page.get_by_role("button", name=label, exact=True)


def press(page, label):
    control = button(page, label)
    expect(control).to_be_visible()
    control.scroll_into_view_if_needed()
    box = control.bounding_box()
    if not box:
        raise AssertionError(f'No visible hit target for "{label}"')
    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)


def capture(page, target, label, output):
    expect(target).to_be_visible()
    page.screenshot(path=output / f"{label}.png", animations="disabled")


def run(browser, url, output):
    desktop, external, errors = start_page(
        browser, url, viewport={"width": 1280, "height": 800}, locale="en-US"
    )
    capture(desktop, button(desktop, "Play Memory Grid"), "web-home-en", output)
    desktop.keyboard.press("Tab")
    desktop.keyboard.press("Tab")
    desktop.keyboard.press("Enter")
    expect(button(desktop, "Start session")).to_be_visible()
    desktop.get_by_role("switch", name=re.compile("Self-paced preview")).click()
    press(desktop, "Start session")
    for number in range(1, 6):
        expect(desktop.get_by_text(f"Round {number} of 5", exact=True)).to_be_visible()
        # Flutter's CanvasKit exposes the board through its semantics DOM.
        chosen = desktop.get_by_text(re.compile(r"^Row \d, column \d, marked$"))
        expect(chosen).to_have_count(3)
        labels = chosen.all_text_contents()
        if number == 1:
            capture(desktop, button(desktop, "Hide marks"), "web-preview-en", output)
        press(desktop, "Hide marks")
        expect(chosen).to_have_count(0)
        for label in labels:
            press(desktop, label.removesuffix(", marked"))
        press(desktop, "Check answer")
        expect(desktop.get_by_text("All marks found", exact=True)).to_be_visible()
        press(desktop, "See results" if number == 5 else "Next round")
    capture(desktop, desktop.get_by_text("500 / 500", exact=True), "web-results-en", output)
    assert not external, external
    assert not errors, errors
    print("Chrome desktop EN: keyboard launch, five rounds, score 500 / 500, zero external requests or runtime errors.")

    narrow, external, errors = start_page(
        browser, url, viewport={"width": 393, "height": 796}, locale="vi-VN",
        color_scheme="dark",
    )
    launch = "Chơi Ô nhớ vị trí"
    capture(narrow, button(narrow, launch), "web-mobile-home-vi-dark", output)
    press(narrow, launch)
    press(narrow, "Thử một lượt tập")
    capture(narrow, button(narrow, "Ẩn dấu"), "web-mobile-practice-vi-dark", output)
    press(narrow, "Ẩn dấu")
    expect(button(narrow, "Hàng 1, cột 1")).to_be_visible()
    assert not external, external
    assert not errors, errors
    print("Chrome narrow dark VI: launch and practice, localized cell labels, zero external requests or runtime errors.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--evidence", default="build/audit-evidence")
    args = parser.parse_args()
    build = Path(args.build).resolve()
    output = Path(args.evidence).resolve()
    output.mkdir(parents=True, exist_ok=True)
    if not (build / "index.html").is_file():
        raise SystemExit("Build the Flutter web app first.")
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                print("Chrome", browser.version, flush=True)
                run(browser, f"http://127.0.0.1:{server.server_port}/", output)
        finally:
            server.shutdown()


if __name__ == "__main__":
    main()

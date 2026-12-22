"""Exercise the built Flutter app in an isolated browser context."""

import argparse
import functools
import hashlib
import json
import re
import threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import expect, sync_playwright


class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, *_):
        pass


def start_page(browser, url, *, viewport, locale, color_scheme="light",
               disable_shared_worker=False, entry=""):
    context = browser.new_context(
        viewport=viewport,
        locale=locale,
        color_scheme=color_scheme,
        service_workers="block",
    )
    if disable_shared_worker:
        context.add_init_script("delete globalThis.SharedWorker;")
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
    observe_errors(page, errors)
    # Readiness comes from Flutter semantics and enabled controls. The SQLite
    # worker can keep Chromium from reporting a page-wide network-idle event.
    page.goto(url + entry, wait_until="domcontentloaded")
    enable_semantics(page)
    return page, external, errors


def observe_errors(page, errors):
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.on(
        "response",
        lambda response: errors.append(f"{response.status} {response.url}")
        if response.status >= 400 else None,
    )
    page.on("console", lambda message: errors.append(message.text)
            if message.type == "error" else None)


def enable_semantics(page):
    page.locator("flt-semantics-placeholder").wait_for(state="attached")
    page.locator("flt-semantics-placeholder").dispatch_event("click")


def button(page, label):
    return page.get_by_role("button", name=label, exact=True)


def reveal(page, control):
    viewport = page.viewport_size
    page.mouse.move(viewport["width"] / 2, viewport["height"] / 2)
    for _ in range(4):
        if control.count():
            return
        page.mouse.wheel(0, viewport["height"] * 0.65)
        page.evaluate("new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)))")
    expect(control).to_be_visible()


def press(page, label):
    control = button(page, label)
    expect(control).to_be_visible()
    expect(control).to_be_enabled()
    control.scroll_into_view_if_needed()
    box = control.bounding_box()
    if not box:
        raise AssertionError(f'No visible hit target for "{label}"')
    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)


def capture(page, target, label, output):
    expect(target).to_be_visible()
    page.screenshot(path=output / f"{label}.png", animations="disabled")


def launch_browser(playwright, name):
    if name == "firefox":
        return playwright.firefox.launch(headless=True)
    return playwright.chromium.launch(channel=name, headless=True)


def focus_with_tab(page, target):
    for _ in range(35):
        page.keyboard.press("Tab")
        # Let Flutter update its accessibility tree after the keyboard event.
        page.evaluate("() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)))")
        if target.evaluate("node => node.matches(':focus') || node.contains(document.activeElement)"):
            return
    raise AssertionError(f"Keyboard traversal did not reach {target.aria_snapshot()}")


def resume_round(page, number):
    expect(page.get_by_text(f"Saved session · Round {number} of 5", exact=True)).to_be_visible()
    press(page, "Resume")
    expect(page.get_by_text(f"Round {number} of 5", exact=True)).to_be_visible()


def backup_round_trip(desktop, browser, url, output):
    press(desktop, "Done")
    press(desktop, "Progress backup")
    press(desktop, "Prepare backup file")
    with desktop.expect_download() as started:
        press(desktop, "Save backup file")
    download = started.value
    assert download.suggested_filename == "brainvolve-progress.json"
    data = download.path().read_bytes()
    decoded = json.loads(data)
    assert decoded["sha256"] == hashlib.sha256(decoded["payload"].encode()).hexdigest()

    restored, external, errors = start_page(
        browser, url, viewport={"width": 900, "height": 800}, locale="en-US",
    )
    press(restored, "Progress backup")

    def pick(content):
        with restored.expect_file_chooser() as opened:
            press(restored, "Open backup file")
        opened.value.set_files({
            "name": "brainvolve-progress.json", "mimeType": "application/json", "buffer": content,
        })

    pick(data.replace(decoded["sha256"].encode(), b"0" * 64))
    invalid = restored.locator("flt-semantics span").filter(
        has_text=re.compile(r"^This file is damaged or uses an unsupported backup format\.$")
    )
    expect(invalid).to_be_visible()
    expect(button(restored, "Merge with local progress")).to_have_count(0)
    pick(data)
    expect(restored.get_by_role("heading", name=re.compile(r"^Backup preview 1 completed session\b"))).to_be_visible()
    capture(restored, button(restored, "Merge with local progress"), "web-backup-preview-en", output)
    press(restored, "Replace local progress")
    expect(button(restored, "Replace progress")).to_be_visible()
    press(restored, "Cancel")
    press(restored, "Merge with local progress")
    summary = restored.locator("flt-semantics span").filter(has_text="Imported 1 · Updated 0")
    expect(summary).to_be_visible()
    press(restored, "Back")
    press(restored, "Play Memory Grid")
    press(restored, "View last result")
    expect(restored.get_by_text("500 / 500", exact=True)).to_be_visible()
    assert not external, external
    assert not errors, errors
    print("Backup: real download, damaged-file rejection, replace cancellation, and merge onto a fresh profile.")


def run(browser, url, output):
    desktop, external, errors = start_page(
        browser, url, viewport={"width": 1280, "height": 800}, locale="en-US"
    )
    capture(desktop, button(desktop, "Play Memory Grid"), "web-home-en", output)
    launch = button(desktop, "Play Memory Grid")
    focus_with_tab(desktop, launch)
    desktop.keyboard.press("Enter")
    expect(button(desktop, "Start session")).to_be_visible()
    desktop.get_by_role("switch", name=re.compile("Self-paced preview")).click()
    press(desktop, "Start session")
    sibling = None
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
        if number == 1:
            expect(desktop.get_by_text("Round 2 of 5", exact=True)).to_be_visible()
            same_board = set(chosen.all_text_contents())
            assert len(same_board) == 3, same_board
            desktop.reload(wait_until="domcontentloaded")
            enable_semantics(desktop)
            press(desktop, "Play Memory Grid")
            capture(desktop, button(desktop, "Resume"), "web-saved-session-en", output)
            sibling = desktop.context.new_page()
            observe_errors(sibling, errors)
            sibling.goto(url, wait_until="domcontentloaded")
            enable_semantics(sibling)
            press(sibling, "Play Memory Grid")
            expect(button(sibling, "Resume")).to_be_visible()
            desktop.bring_to_front()
            resume_round(desktop, 2)
            assert set(chosen.all_text_contents()) == same_board
        if number == 2:
            sibling.bring_to_front()
            resume_round(sibling, 2)
            press(sibling, "Hide marks")
            press(sibling, "Check answer")
            conflict = sibling.locator("flt-semantics span").filter(
                has_text=re.compile(r"^Your saved session changed\. Reload it to continue\.$")
            )
            expect(conflict).to_be_visible()
            press(sibling, "Reload saved session")
            expect(sibling.get_by_text("Saved session · Round 3 of 5", exact=True)).to_be_visible()
            sibling.close()
            desktop.bring_to_front()
            if button(desktop, "Resume").is_visible():
                press(desktop, "Resume")
    capture(desktop, desktop.get_by_text("500 / 500", exact=True), "web-results-en", output)
    desktop.reload(wait_until="domcontentloaded")
    enable_semantics(desktop)
    press(desktop, "Play Memory Grid")
    press(desktop, "View last result")
    expect(desktop.get_by_text("500 / 500", exact=True)).to_be_visible()
    assert not external, external
    assert not errors, errors
    print("Desktop EN: five rounds, reload recovery, stale-tab protection, score 500 / 500, zero external requests or runtime errors.")
    backup_round_trip(desktop, browser, url, output)
    assert not external, external
    assert not errors, errors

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
    print("Narrow dark VI: launch and practice, localized cell labels, zero external requests or runtime errors.")

    limited, external, errors = start_page(
        browser, url, viewport={"width": 900, "height": 800}, locale="en-US",
        disable_shared_worker=True,
    )
    press(limited, "Play Memory Grid")
    notice = limited.locator("flt-semantics span").filter(
        has_text=re.compile(r"^Saved progress couldn’t be opened")
    )
    expect(notice).to_be_visible()
    expect(button(limited, "Start session")).to_be_disabled()
    press(limited, "Try a practice round")
    expect(button(limited, "Hide marks")).to_be_visible()
    assert not external, external
    assert not errors, errors
    print("Without shared storage: practice remains available and scored play is disabled.")


def verify_free_catalog(browser, url, output):
    families = {
        "MEM": "Memory", "LOG": "Logic", "ATT": "Attention", "MAT": "Math",
        "SPA": "Spatial reasoning", "SPD": "Processing speed", "LAN": "Language",
        "PRB": "Problem solving", "PAT": "Pattern recognition", "MUL": "Multitasking",
    }
    directive = Path(__file__).resolve().parents[2] / "COGNIVIA_MASTER_PROMPT.md"
    free = re.findall(
        r"^\| ([A-Z]{3})\d{2} (.+?) \[F\] \|",
        directive.read_text(encoding="utf-8"), re.MULTILINE,
    )
    assert len(free) == 25
    expected = {f"{title} {families[family]}" for family, title in free}
    assert len(expected) == 25
    page, external, errors = start_page(
        browser, url, viewport={"width": 1260, "height": 1680}, locale="en-US",
    )
    try:
        press(page, "Games")
        heading = page.get_by_role("heading", name="Games", exact=True)
        expect(heading).to_be_visible()
        snapshot = page.locator("body").aria_snapshot()
        actual = [label for label in re.findall(r'^\s*- button "([^"]+)"$', snapshot, re.MULTILINE)
                  if label != "Back"]
        assert len(actual) == 25 and set(actual) == expected, {
            "missing": expected - set(actual),
            "unexpected": set(actual) - expected,
            "rendered": len(actual),
        }
        capture(page, heading, "web-release-free-catalog-en", output)
        assert not external and not errors, (external, errors)
        print("Games: all 25 required free titles rendered with no premium entries.")
    finally:
        page.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--browser", default="chrome", choices=("chrome", "msedge", "firefox"))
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
                browser = launch_browser(playwright, args.browser)
                print(args.browser, browser.version, flush=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                verify_free_catalog(browser, url, output)
                run(browser, url, output)
        finally:
            server.shutdown()


if __name__ == "__main__":
    main()


def open_mode(page, title):
    """Opens a mode from the home Modes hub; list entries also read their summary."""
    hub = page.get_by_role("heading", name=re.compile("^(Modes|Chế độ)$"))
    home = page.get_by_role("button", name=re.compile("^(Modes|Chế độ)$"))
    expect(hub.or_(home).first).to_be_attached()
    page.wait_for_timeout(300)
    if hub.count() == 0:
        home.first.click()
        expect(hub.first).to_be_attached()
    page.get_by_role("button", name=re.compile("^" + re.escape(title))).first.click()

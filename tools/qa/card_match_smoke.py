"""Verify Card Match with only the information exposed by played cards."""

import argparse
import functools
import hashlib
import json
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from sequence_recall_smoke import semantic_text
from training_setup_smoke import reveal
from web_smoke import QuietHandler, button, capture, enable_semantics, observe_errors, press, start_page


ROOT = Path(__file__).resolve().parents[2]
HIDDEN = re.compile(r"^Card \d+, face down$")
REVIEWED = re.compile(r"^Card (\d+), (.+), (face up|matched)$")


def seen_card(page, slot):
    tile = button(page, re.compile(rf"^Card {slot}, .+, (face up|matched)$"))
    expect(tile).to_be_visible()
    label = tile.get_attribute("aria-label") or tile.inner_text().strip()
    _, symbol, state = REVIEWED.fullmatch(label).groups()
    return symbol, state


def first_choice(available, known):
    by_face = {}
    for slot in available:
        if slot in known:
            by_face.setdefault(known[slot], []).append(slot)
    ready = next((pair for pair in by_face.values() if len(pair) == 2), None)
    return ready[0] if ready else next(slot for slot in available if slot not in known)


def second_choice(available, first, known):
    for slot in available:
        if slot != first and known.get(slot) == known[first]:
            return slot
    return next(slot for slot in available if slot not in known)


def solve(page, evidence):
    known = {}
    matched = set()
    attempts = 0
    slots = set(range(1, 13))
    open_game = lambda: press(page, "Play Card Match")
    open_game()
    press(page, "Start session")
    expect(button(page, HIDDEN)).to_have_count(12)
    capture(page, button(page, "Card 1, face down"), "web-card-match-board-en", evidence)
    while len(matched) < len(slots):
        available = sorted(slots - matched)
        first = first_choice(available, known)
        press(page, f"Card {first}, face down")
        symbol, state = seen_card(page, first)
        assert state == "face up"
        known[first] = symbol

        if attempts == 0:
            page.context.set_offline(True)
            response = page.reload(wait_until="domcontentloaded")
            assert response and response.from_service_worker
            enable_semantics(page)
            open_game()
            press(page, "Resume")
            assert seen_card(page, first) == (symbol, "face up")
            expect(button(page, HIDDEN)).to_have_count(11)
            page.wait_for_timeout(400)
            capture(page, button(page, f"Card {first}, {symbol}, face up"), "web-card-match-recovered-en", evidence)

        second = second_choice(available, first, known)
        press(page, f"Card {second}, face down")
        face, state = seen_card(page, second)
        known[second] = face
        attempts += 1
        if symbol == face:
            assert state == "matched"
            matched.update([first, second])
            expect(semantic_text(page, "Pair found")).to_be_visible()
        else:
            assert state == "face up"
            expect(semantic_text(page, "These cards are different")).to_be_visible()
            expect(button(page, HIDDEN).first).to_be_disabled()

        press(page, "See results" if len(matched) == len(slots) else "Continue matching")
    # Dart rounds half up. Compute expected independently of the app.
    expected = (1200 + attempts) // (2 * attempts)
    expect(semantic_text(page, f"In-app score: {expected}/100")).to_be_visible()
    expect(semantic_text(page, f"{attempts} attempts")).to_be_visible()
    response = page.reload(wait_until="domcontentloaded")
    assert response and response.from_service_worker
    enable_semantics(page)
    open_game()
    press(page, "View last result")
    expect(semantic_text(page, f"In-app score: {expected}/100")).to_be_visible()
    page.wait_for_timeout(400)
    capture(page, button(page, "Set up a new session"), "web-card-match-result-en", evidence)
    return expected, attempts


def transfer(page, browser, url, viewport, points):
    press(page, "Back")
    reveal(page, button(page, "Progress backup"))
    press(page, "Progress backup")
    press(page, "Prepare backup file")
    with page.expect_download() as saved:
        press(page, "Save backup file")
    data = saved.value.path().read_bytes()
    archive = json.loads(data)
    payload = json.loads(archive["payload"])
    assert archive["version"] == 18 and {"MEM02", "MEM03"}.issubset(payload["games"])
    assert archive["sha256"] == hashlib.sha256(archive["payload"].encode()).hexdigest()
    row, = payload["sessions"]
    assert row["game"] == "MEM03" and row["completedMs"] and row["activeMs"] > 0

    fresh, external, errors = start_page(browser, url, viewport=viewport, locale="en-US")
    reveal(fresh, button(fresh, "Progress backup"))
    press(fresh, "Progress backup")
    with fresh.expect_file_chooser() as opened:
        press(fresh, "Open backup file")
    opened.value.set_files({
        "name": "brainvolve-progress.json", "mimeType": "application/json", "buffer": data,
    })
    press(fresh, "Merge with local progress")
    expect(fresh.get_by_text(re.compile(r"^Imported 1 .* Updated 0$")).last).to_be_visible()
    press(fresh, "Back")
    press(fresh, "Play Card Match")
    press(fresh, "View last result")
    expect(semantic_text(fresh, f"In-app score: {points}/100")).to_be_visible()
    assert not external and not errors, (external, errors)


def practice(browser, url, evidence):
    page, external, errors = start_page(
        browser, url, viewport={"width": 393, "height": 824},
        locale="vi-VN", color_scheme="dark",
    )
    press(page, "Chơi Lật thẻ ghép đôi")
    press(page, "Thử một lượt tập")
    press(page, "Thẻ 1, đang úp")
    press(page, "Thẻ 2, đang úp")
    expect(semantic_text(page, "Hai thẻ này khác nhau")).to_be_visible()
    press(page, "Tiếp tục ghép cặp")
    press(page, "Thẻ 1, đang úp")
    press(page, "Thẻ 4, đang úp")
    expect(button(page, "Thẻ 1, ngôi sao, đã ghép")).to_be_disabled()
    press(page, "Tiếp tục ghép cặp")
    press(page, "Thẻ 2, đang úp")
    press(page, "Thẻ 3, đang úp")
    expect(page.get_by_role("heading", name="Đã tìm 2/2 cặp", exact=True)).to_be_visible()
    page.wait_for_timeout(250)
    capture(page, button(page, "Kết thúc luyện tập"), "web-card-match-practice-vi-dark", evidence)
    press(page, "Kết thúc luyện tập")
    expect(button(page, "Xem kết quả gần nhất")).to_have_count(0)
    assert not external and not errors, (external, errors)


def chrome(evidence):
    handler = functools.partial(QuietHandler, directory=str(ROOT / "build" / "web"))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                viewport = {"width": 1260, "height": 850}
                context = browser.new_context(viewport=viewport, locale="en-US")
                page = context.new_page()
                errors = []
                observe_errors(page, errors)
                page.goto(url, wait_until="domcontentloaded")
                enable_semantics(page)
                page.wait_for_function(
                    "navigator.serviceWorker.controller?.scriptURL.endsWith('/offline-worker.js')",
                    timeout=20000,
                )
                points, attempts = solve(page, evidence)
                assert len(errors) <= 2 and all(
                    message == "An unknown error occurred when fetching the script."
                    for message in errors
                ), errors
                context.set_offline(False)
                transfer(page, browser, url, viewport, points)
                practice(browser, url, evidence)
                print(f"Chrome {browser.version}: six pairs in {attempts} attempts, {points}/100 verified, offline reveal recovery, v18 transfer and Vietnamese practice.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-card-match-smoke.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        tree = ElementTree.fromstring(adb("shell", "cat", dump))
        return {
            label: node
            for node in tree.iter("node")
            for label in (node.get("content-desc") or node.get("text") or "").splitlines()
        }

    def tap(label, screen=None):
        screen = nodes() if screen is None else screen
        assert label in screen, (label, list(screen))
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", screen[label].get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    def open_game():
        adb("shell", "am", "force-stop", package)
        adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
        screen = nodes()
        if "Play Card Match" not in screen:
            width, height = map(int, re.findall(rb"(\d+)x(\d+)", adb("shell", "wm", "size"))[-1])
            x = str(width // 2)
            adb("shell", "input", "swipe", x, str(height * 3 // 4), x, str(height * 2 // 5), "300")
            screen = nodes()
        tap("Play Card Match", screen)

    def seen(slot, screen):
        for label in screen:
            if (match := REVIEWED.fullmatch(label)) and int(match[1]) == slot:
                return match[2], match[3]
        raise AssertionError((slot, list(screen)))

    open_game()
    tap("Start session")
    known, matched = {}, set()
    slots = set(range(1, 13))
    attempts = 0
    screen = nodes()
    while matched != slots:
        available = sorted(slots - matched)
        first = first_choice(available, known)
        tap(f"Card {first}, face down", screen)
        screen = nodes()
        symbol, state = seen(first, screen)
        assert state == "face up"
        known[first] = symbol
        if attempts == 0:
            open_game()
            tap("Resume")
            screen = nodes()
            assert seen(first, screen) == (symbol, "face up")
            (evidence / "android-card-match-recovered.png").write_bytes(adb("exec-out", "screencap", "-p"))
        second = second_choice(available, first, known)
        tap(f"Card {second}, face down", screen)
        screen = nodes()
        face, state = seen(second, screen)
        known[second] = face
        attempts += 1
        if face == symbol:
            assert state == "matched"
            matched.update([first, second])
        tap("See results" if matched == slots else "Continue matching", screen)
        screen = nodes()
    score = (1200 + attempts) // (2 * attempts)
    assert f"In-app score: {score}/100" in screen, list(screen)
    open_game()
    tap("View last result")
    assert f"In-app score: {score}/100" in nodes()
    (evidence / "android-card-match-result.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print(f"Android emulator: six pairs in {attempts} attempts, verified {score}/100 and recovered first reveal and result after force-stop.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-card-match")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence)
    else:
        chrome(args.evidence)


if __name__ == "__main__":
    main()

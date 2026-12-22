"""Exercise the debug game preview or the locked entry in a production Android build."""

import argparse
import functools
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from sequence_recall_smoke import semantic_text
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


ROOT = Path(__file__).resolve().parents[2]
OBJECT = re.compile(r"^\w+ with (?:two stripes|three dots|a chevron)$")


def studied(page, total):
    objects = semantic_text(page, OBJECT)
    expect(objects).to_have_count(total)
    return objects.all_text_contents()


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 1260, "height": 850}, locale="en-US"
                )
                press(page, "Start session")
                for index in range(1, 6):
                    expect(semantic_text(page, f"Round {index} of 5")).to_be_visible()
                    targets = studied(page, 3)
                    assert len(set(targets)) == 3
                    if index == 1:
                        capture(page, button(page, "Hide objects"), "preview-object-recall-study-en", evidence)
                    press(page, "Hide objects")
                    expect(page.get_by_role("heading", name="Objects hidden", exact=True)).to_be_visible()
                    expect(button(page, "Show options")).to_be_disabled()
                    expect(semantic_text(page, OBJECT)).to_have_count(0)
                    if index == 1:
                        page.reload(wait_until="domcontentloaded")
                        enable_semantics(page)
                        press(page, "Resume")
                        expect(page.get_by_role("heading", name="Objects hidden", exact=True)).to_be_visible()
                        expect(semantic_text(page, OBJECT)).to_have_count(0)
                    press(page, "Show options")
                    expect(button(page, OBJECT)).to_have_count(6)
                    expect(button(page, "Check selection")).to_be_disabled()
                    for position, target in enumerate(targets):
                        press(page, target)
                        expect(semantic_text(page, f"{position + 1} of 3 selected")).to_be_visible()
                        if index == 1 and position == 0:
                            page.reload(wait_until="domcontentloaded")
                            enable_semantics(page)
                            press(page, "Resume")
                            expect(semantic_text(page, "1 of 3 selected")).to_be_visible()
                            capture(page, button(page, target), "preview-object-recall-recovered-en", evidence)
                    press(page, "Check selection")
                    expect(semantic_text(page, "3 of 3 objects recognized")).to_be_visible()
                    press(page, "Next round" if index < 5 else "See results")
                expect(semantic_text(page, "In-app score: 100/100")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "preview-object-recall-result-en", evidence)
                assert not external and not errors, (external, errors)

                narrow, external, errors = start_page(
                    browser, url, viewport={"width": 393, "height": 824},
                    locale="vi-VN", color_scheme="dark",
                )
                press(narrow, "Thử một lượt tập")
                press(narrow, "Ẩn đồ vật")
                press(narrow, "Hiện các lựa chọn")
                press(narrow, "Đèn lồng có hai vạch")
                press(narrow, "Thuyền có ba chấm")
                press(narrow, "Kiểm tra lựa chọn")
                expect(semantic_text(narrow, "Nhớ đúng 2/2 đồ vật")).to_be_visible()
                capture(narrow, button(narrow, "Kết thúc luyện tập"), "preview-object-recall-practice-vi-dark", evidence)
                assert not external and not errors, (external, errors)
                print(f"Chrome {browser.version}, debug preview: solved five study boards, recovered concealed and selected states and passed Vietnamese practice.")
        finally:
            server.shutdown()


def android(serial, evidence, *, game_id="MEM04", title="Object Recall", slug="object-recall"):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-object-recall-state.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        xml = ElementTree.fromstring(adb("shell", "cat", dump))
        return {
            label: node for node in xml.iter("node") if node.get("package") == package
            for label in (
                "Game search" if node.get("class") == "android.widget.EditText"
                else node.get("content-desc") or node.get("text") or ""
            ).splitlines()
        }

    def tap(label, screen=None):
        if screen is None:
            for _ in range(4):
                screen = nodes()
                if label in screen:
                    break
        assert label in screen, (label, list(screen))
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", screen[label].get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    adb("shell", "am", "force-stop", package)
    adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
    tap("Games")
    for _ in range(3):
        catalog = nodes()
        if "Clear search" in catalog:
            tap("Clear search", catalog)
        tap("Game search")
        focused = nodes().get("Game search")
        if focused is None or focused.get("focused") != "true":
            continue
        adb("shell", "input", "text", game_id)
        catalog = nodes()
        if "Clear search" in catalog:
            adb("shell", "input", "keyevent", "4")
            catalog = nodes()
            if title in catalog:
                break
    assert title in catalog and "Premium · Locked" in catalog, list(catalog)
    tap(title, catalog)
    locked = nodes()
    assert "This game is part of Cognivia Premium. The 25 free games stay open to everyone." in locked
    assert "Start session" not in locked
    (evidence / f"android-{slug}-locked.png").write_bytes(adb("exec-out", "screencap", "-p"))
    tap("Back to games", locked)
    assert title in nodes()
    print(f"Android release: found {game_id}, opened the truthful locked state and returned to the catalog.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-object-recall")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, args.evidence)
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

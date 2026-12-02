"""Verify actual local sound playback and mute behavior in Chrome and Android."""

import argparse
import functools
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from settings_smoke import click
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page


OBSERVE_AUDIO = """
window.cogniviaAudio = [];
const originalPlay = HTMLMediaElement.prototype.play;
HTMLMediaElement.prototype.play = function () {
  this.addEventListener('ended', () => window.cogniviaAudio.push({
    source: new URL(this.currentSrc).pathname,
    duration: this.duration
  }), {once: true});
  return originalPlay.apply(this, arguments);
};
"""


def chrome(build, evidence):
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = start_page(
                    browser, url, viewport={"width": 960, "height": 850}, locale="en-US"
                )
                page.context.add_init_script(OBSERVE_AUDIO)
                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Settings")
                toggle = page.get_by_role("switch", name=re.compile("^Game sounds"))
                expect(toggle).not_to_be_checked()
                click(page, toggle)
                expect(toggle).to_be_checked()
                expect(toggle).to_be_enabled()
                press(page, "Preview sound")

                def ended(name):
                    data = page.wait_for_function(
                        "(name) => window.cogniviaAudio.find((clip) => clip.source.endsWith('/' + name + '.wav'))",
                        arg=name,
                    ).json_value()
                    assert data["source"] == f"/assets/assets/audio/{name}.wav"
                    assert 0.15 <= data["duration"] <= 0.40

                ended("correct")
                capture(page, button(page, "Preview sound"), "web-feedback-sound-settings-en", evidence)
                press(page, "Back")
                press(page, "Play Memory Grid")
                press(page, "Try a practice round")
                press(page, "Hide marks")
                press(page, "Check answer")
                ended("review")
                press(page, "Done with practice")
                press(page, "Back")

                page.reload(wait_until="domcontentloaded")
                enable_semantics(page)
                press(page, "Settings")
                expect(toggle).to_be_checked()
                click(page, toggle)
                expect(toggle).not_to_be_checked()
                press(page, "Back")
                press(page, "Play Memory Grid")
                press(page, "Try a practice round")
                press(page, "Hide marks")
                press(page, "Check answer")
                assert page.evaluate("window.cogniviaAudio.length") == 0
                assert not external and not errors, (external, errors)
                print("Chrome: completed genuine WAV playback from preview and game feedback, persisted opt-in and stopped playback after mute.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.example.cognivia"
    dump = "/data/local/tmp/cognivia-audio-qa.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", dump)
        return [(row.get("content-desc") or row.get("text") or "", row)
                for row in ElementTree.fromstring(adb("shell", "cat", dump)).iter("node")]

    def find(label, *, scroll=False):
        for _ in range(8 if scroll else 1):
            found = [node for text, node in nodes() if text.startswith(label)]
            if found:
                return found[0]
            if scroll:
                adb("shell", "input", "swipe", "510", "1800", "510", "1120", "300")
        raise AssertionError(f"Native audio control unavailable: {label}")

    def tap(node):
        bounds = tuple(map(int, re.findall(r"\d+", node.get("bounds"))))
        x1, y1, x2, y2 = bounds
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    adb("shell", "am", "force-stop", package)
    adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
    tap(find("Settings"))
    toggle = find("Game sounds", scroll=True)
    if toggle.get("checked") != "true":
        tap(toggle)
    preview = find("Preview sound", scroll=True)
    (evidence / "android-feedback-sound-settings.png").write_bytes(adb("exec-out", "screencap", "-p"))
    pid = int(adb("shell", "pidof", package))
    tap(preview)
    audio_status = adb("shell", "dumpsys", "audio").decode("utf-8", errors="replace")
    audio_lines = audio_status.splitlines()
    new_player = next(
        line for line in reversed(audio_lines)
        if "soundpool" in line.lower() and re.search(rf"\b{pid}\b", line)
    )
    player_id = re.search(r"(?:piid|player(?: id)?)[=: ]+(\d+)", new_player, re.I)
    assert player_id, new_player
    event = re.compile(rf"(?:piid|player(?: id)?)[=: ]+{player_id[1]}\b", re.I)
    assert any(event.search(line) and "started" in line.lower() for line in audio_lines), new_player
    assert all("Sound could not play" not in text for text, _ in nodes())
    tap(find("Game sounds", scroll=True))
    print("Android emulator: AudioService reported the Cognivia SoundPool voice starting. Sound was muted again after QA.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="build/web")
    parser.add_argument("--emulator")
    parser.add_argument("--evidence", default="build/audit-evidence")
    args = parser.parse_args()
    evidence = Path(args.evidence).resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        android(args.emulator, evidence)
    else:
        chrome(Path(args.build).resolve(), evidence)


if __name__ == "__main__":
    main()

"""Verify actual local sound playback and mute behavior in Chrome and Android."""

import argparse
import functools
import json
import re
import subprocess
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from dual_task_smoke import choices as dual_choices, decode
from logic_grid_smoke import option
from mental_rotation_smoke import OPTION as ROTATION_OPTION, REFERENCE, solve as rotation_solution
from pattern_matrix_smoke import OPTION as MATRIX_OPTION, answer, displayed_clues, displayed_options
from quick_addition_smoke import EQUATION, solve as addition_solution
from settings_smoke import click
from water_sort_smoke import TUBE_LABEL, parse as parse_water, solve as water_solution
from web_smoke import QuietHandler, button, capture, enable_semantics, press, start_page
from word_builder_smoke import TILE, solution as word_solution


OBSERVE_AUDIO = """
window.cogniviaAudio = [];
window.cogniviaAudioRequests = [];
const originalPlay = HTMLMediaElement.prototype.play;
HTMLMediaElement.prototype.play = function () {
  window.cogniviaAudioRequests.push(this.src);
  this.onended = () => window.cogniviaAudio.push({
    source: new URL(this.currentSrc).pathname,
    duration: this.duration
  });
  return originalPlay.apply(this, arguments);
};
"""


def play_sample(page, game):
    press(page, "Play " + game)
    if game == "Logic Grid":
        press(page, "Practice with a guided puzzle")
        press(page, "House for Avery, Choose")
        option(page, "House 2")
        return "review"
    if game == "Color Conflict":
        press(page, "Try two examples")
        press(page, "Red")
        return "correct"
    if game == "Pattern Matrix":
        press(page, "Practice")
        expect(page.get_by_role("button", name=MATRIX_OPTION)).to_have_count(4)
        labels = page.locator("body").aria_snapshot().splitlines()
        correct = answer(displayed_clues(labels), displayed_options(labels), advanced=False)
        click(page, page.get_by_role("button", name=re.compile(rf"^Option {correct}:")))
        return "correct"
    if game == "Dual Task":
        press(page, "Practice")
        expect(button(page, "Odd")).to_be_enabled()
        expect(button(page, "Same position")).to_be_enabled()
        position, parity = dual_choices(decode(page.locator("body").aria_snapshot().splitlines()))
        press(page, parity)
        expect(page.get_by_text("Answer recorded", exact=True).first).to_be_visible()
        assert page.evaluate("window.cogniviaAudioRequests.length") == 0
        press(page, position)
        return "correct"

    press(page, "Try a practice round")
    if game == "Quick Addition":
        equation = page.get_by_role("heading", name=EQUATION)
        expect(equation).to_be_visible()
        expect(page.get_by_role("textbox", name="Your answer", exact=True)).to_be_focused()
        page.keyboard.type(addition_solution(equation.aria_snapshot()))
        page.keyboard.press("Enter")
        return "correct"
    if game == "Mental Rotation":
        reference = page.get_by_role("heading", name=REFERENCE)
        choices = page.get_by_role("button", name=ROTATION_OPTION)
        expect(choices).to_have_count(3)
        index = rotation_solution(reference.aria_snapshot(), [choice.aria_snapshot() for choice in choices.all()])
        click(page, choices.nth(index))
        return "correct"
    if game == "Reaction Tap":
        press(page, "Begin trial")
        expect(button(page, "Wait for the signal")).to_be_visible()
        assert page.evaluate("window.cogniviaAudioRequests.length") == 0
        press(page, "Tap now")
        return "correct"
    if game == "Word Builder":
        tiles = page.get_by_role("button", name=TILE)
        expect(tiles).to_have_count(5)
        labels = {}
        for tile in tiles.all():
            match = TILE.search(tile.aria_snapshot())
            labels[int(match[1])] = match.group()
        _, indexes = word_solution(labels.values(), TILE, "english", 3)[0]
        for index in indexes:
            press(page, labels[index])
        press(page, "Check word")
        return "correct"

    assert game == "Water Sort", game
    tubes = page.get_by_role("button", name=TUBE_LABEL)
    expect(tubes).to_have_count(5)
    board = parse_water([tube.aria_snapshot() for tube in tubes.all()])
    for number, move in enumerate(water_solution(board), 1):
        for index in move:
            target = page.get_by_role("button", name=re.compile(rf"^Tube {index}:"))
            press(page, TUBE_LABEL.search(target.aria_snapshot()).group())
        expect(page.get_by_text(f"Pours: {number}", exact=True)).to_be_visible()
    return "complete"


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
                    return data

                ended("correct")
                capture(page, button(page, "Preview sound"), "web-feedback-sound-settings-en", evidence)
                press(page, "Back")
                press(page, "Play Memory Grid")
                press(page, "Try a practice round")
                press(page, "Hide marks")
                press(page, "Check answer")
                samples = {"Memory Grid": ended("review")}
                press(page, "Done with practice")
                for game in ("Logic Grid", "Color Conflict", "Quick Addition", "Mental Rotation",
                             "Reaction Tap", "Word Builder", "Water Sort", "Pattern Matrix", "Dual Task"):
                    page.reload(wait_until="domcontentloaded")
                    enable_semantics(page)
                    samples[game] = ended(play_sample(page, game))
                    assert not external and not errors, (game, external, errors)
                    print(f"Chrome: decoded {game} outcome played to completion.", flush=True)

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
                assert page.evaluate("window.cogniviaAudioRequests.length") == 0
                assert not external and not errors, (external, errors)
                (evidence / "web-reference-audio.json").write_text(
                    json.dumps({"browser": browser.version, "samples": samples}, indent=2) + "\n", encoding="utf-8",
                )
                print("Chrome: all ten references played a native WAV to its ended event. Mute persisted and a muted game requested no playback.")
        finally:
            server.shutdown()


def android(serial, evidence):
    package = "com.apps.winka.brainvolve"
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

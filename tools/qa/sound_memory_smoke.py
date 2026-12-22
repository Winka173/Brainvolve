"""Decode the actual local tones, exercise audible scoring and prove silent visual practice."""

import argparse
import functools
import json
import math
import re
import struct
import subprocess
import threading
import wave
from http.server import ThreadingHTTPServer
from pathlib import Path
from xml.etree import ElementTree

from playwright.sync_api import expect, sync_playwright

from feedback_audio_smoke import OBSERVE_AUDIO
from object_recall_smoke import ROOT, android
from sequence_recall_smoke import semantic_text
from web_smoke import QuietHandler, button, capture, enable_semantics, observe_errors, press


FUNDAMENTALS = (392.0, 440.0, 523.25, 587.33, 659.25)
CLIP = re.compile(r"/memory_(soft|bell|reed)_([1-5])\.wav$")


def verify_assets():
    clips = {}
    for path in sorted((ROOT / "assets" / "audio").glob("memory_*.wav")):
        with wave.open(str(path), "rb") as recording:
            rate = recording.getframerate()
            frames = recording.getnframes()
            samples = struct.unpack(f"<{frames}h", recording.readframes(frames))
            assert (recording.getnchannels(), recording.getsampwidth(), rate, frames) == (1, 2, 24000, 5760)
        rms = math.sqrt(sum(sample * sample for sample in samples) / frames)
        peak = max(map(abs, samples))
        assert 2998 <= rms <= 3002 and peak <= 9600 and samples[0] == samples[-1] == 0
        analysis = samples[960:4080]

        def amplitude(frequency):
            angle = math.tau * frequency / rate
            real = sum(sample * math.cos(angle * index) for index, sample in enumerate(analysis))
            imag = sum(sample * math.sin(angle * index) for index, sample in enumerate(analysis))
            return math.hypot(real, imag)

        frequency = max(FUNDAMENTALS, key=amplitude)
        assert frequency == FUNDAMENTALS[int(path.stem[-1]) - 1], (path, frequency)
        clips[path.name] = {"fundamentalHz": frequency, "peak": peak, "rms": round(rms, 2)}
    assert len(clips) == 15
    return clips


def open_preview(browser, url, *, locale, viewport, color_scheme="light"):
    context = browser.new_context(
        locale=locale, viewport=viewport, color_scheme=color_scheme, service_workers="block",
    )
    external = []

    def route_request(route):
        if route.request.url.startswith(url):
            route.continue_()
        else:
            external.append(route.request.url)
            route.abort()

    context.route("http*://**/*", route_request)
    context.add_init_script(OBSERVE_AUDIO)
    page = context.new_page()
    errors = []
    observe_errors(page, errors)
    page.goto(url + "?game=MEM08", wait_until="domcontentloaded")
    enable_semantics(page)
    return page, external, errors


def audio_count(page):
    return page.evaluate("window.cogniviaAudio.length")


def next_tone(page, cursor):
    page.wait_for_function("index => window.cogniviaAudio.length > index", arg=cursor, timeout=7000)
    tone = page.evaluate("index => window.cogniviaAudio[index]", cursor)
    match = CLIP.search(tone["source"])
    assert match and abs(tone["duration"] - 0.24) < .002, tone
    return match[1], int(match[2]), tone


def chrome(build, evidence):
    acoustic = verify_assets()
    handler = functools.partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as playwright:
                browser = playwright.chromium.launch(channel="chrome", headless=True)
                url = f"http://127.0.0.1:{server.server_port}/"
                page, external, errors = open_preview(browser, url, locale="en-US", viewport={"width": 1260, "height": 850})
                chip = page.get_by_role("checkbox", name="Listen to tones", exact=True)
                expect(chip).to_be_enabled()
                box = chip.bounding_box()
                page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
                expect(chip).to_be_checked()
                press(page, "Play a sample tone")
                voice, pitch, sample = next_tone(page, 0)
                assert (voice, pitch) == ("soft", 3)
                capture(page, button(page, "Start session"), "preview-sound-memory-audio-en", evidence)

                total = 0
                observations = []
                cursor = audio_count(page)
                press(page, "Start session")
                for round_index in range(1, 5):
                    expect(semantic_text(page, f"Round {round_index} of 4")).to_be_visible()
                    first_cue = semantic_text(page, re.compile(r"^Cue 1 of [34]$"))
                    expect(first_cue).to_be_visible()
                    length = int(first_cue.inner_text()[-1])
                    total += length
                    heard = []
                    for position in range(1, length + 1):
                        expect(semantic_text(page, f"Cue {position} of {length}")).to_be_visible()
                        expect(semantic_text(page, re.compile(r"^Pitch [1-5]$"))).to_have_count(0)
                        voice, pitch, event = next_tone(page, cursor)
                        assert voice == "soft" and pitch in {1, 3, 5}
                        heard.append(pitch)
                        observations.append(event)
                        cursor += 1
                        if round_index == 1 and position == 2:
                            page.reload(wait_until="domcontentloaded")
                            enable_semantics(page)
                            press(page, "Resume")
                            expect(semantic_text(page, f"Cue {position} of {length}")).to_be_visible()
                            replay_voice, replay_pitch, _ = next_tone(page, 0)
                            assert (replay_voice, replay_pitch) == (voice, pitch)
                            cursor = 1
                    expect(semantic_text(page, f"0 of {length} selected")).to_be_visible()
                    response = heard.copy()
                    if round_index == 1:
                        response[0] = next(pitch for pitch in (1, 3, 5) if pitch != heard[0])
                    for pitch in response:
                        press(page, f"Pitch {pitch}")
                    cursor = audio_count(page)
                    next_tone(page, cursor)
                    press(page, "Check pitches")
                    hits = length - (round_index == 1)
                    expect(page.get_by_role("heading", name=f"{hits} of {length} pitches correct", exact=True)).to_be_visible()
                    cursor = audio_count(page)
                    press(page, "Next round" if round_index < 4 else "See results")
                score = (200 * (total - 1) + total) // (2 * total)
                expect(semantic_text(page, f"In-app score: {score}/100")).to_be_visible()
                expect(semantic_text(page, f"Listen to tones · {total - 1} of {total} pitches correct")).to_be_visible()
                capture(page, button(page, "Set up a new session"), "preview-sound-memory-result-en", evidence)
                assert not external and not errors, (external, errors)

                narrow, external, errors = open_preview(
                    browser, url, locale="vi-VN", color_scheme="dark", viewport={"width": 393, "height": 824},
                )
                press(narrow, "Thử một lượt tập")
                for position, pitch in enumerate((1, 5, 1), start=1):
                    expect(semantic_text(narrow, f"Tín hiệu {position}/3")).to_be_visible()
                    cue = semantic_text(narrow, f"Cao độ {pitch}")
                    expect(cue).to_be_visible()
                    if position == 2:
                        capture(narrow, cue, "preview-sound-memory-visual-vi-dark", evidence)
                for pitch in (1, 5, 1):
                    press(narrow, f"Cao độ {pitch}")
                press(narrow, "Kiểm tra cao độ")
                expect(narrow.get_by_role("heading", name="Đúng 3/3 cao độ", exact=True)).to_be_visible()
                assert narrow.evaluate("window.cogniviaAudioRequests.length") == 0
                assert not external and not errors, (external, errors)
                (evidence / "sound-memory-decoded-tones.json").write_text(json.dumps({
                    "browser": browser.version,
                    "acousticAssets": acoustic,
                    "sample": sample,
                    "observedStudyPlayback": observations,
                    "correct": total - 1,
                    "positions": total,
                    "score": score,
                    "visualModeAudioRequests": 0,
                }, indent=2) + "\n", encoding="utf-8")
                print(f"Chrome {browser.version}, debug preview: decoded {total} study cues, preserved an audible cue on reload, scored {score}/100 and played visually without audio.")
        finally:
            server.shutdown()


def android_audio(serial, evidence):
    package = "com.apps.winka.brainvolve"
    dump = "/data/local/tmp/cognivia-sound-memory-preview.xml"

    def adb(*args):
        return subprocess.run(["adb", "-s", serial, *args], check=True, capture_output=True).stdout

    def find(label):
        for _ in range(4):
            adb("shell", "uiautomator", "dump", dump)
            for row in ElementTree.fromstring(adb("shell", "cat", dump)).iter("node"):
                labels = (row.get("content-desc") or row.get("text") or "").splitlines()
                if row.get("package") == package and label in labels:
                    return row
        raise AssertionError(f"Missing native preview control {label}")

    def tap(label):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", find(label).get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    adb("shell", "am", "force-stop", package)
    adb("shell", "am", "start", "-W", "-n", f"{package}/.MainActivity")
    tap("Listen to tones")
    pid = int(adb("shell", "pidof", package))
    tap("Play a sample tone")
    lines = adb("shell", "dumpsys", "audio").decode("utf-8", errors="replace").splitlines()
    voice = next(line for line in reversed(lines) if "soundpool" in line.lower()
                 and re.search(rf"\b{pid}\b", line))
    identity = re.search(r"(?:piid|player(?: id)?)[=: ]+(\d+)", voice, re.I)
    assert identity, voice
    event = re.compile(rf"(?:piid|player(?: id)?)[=: ]+{identity[1]}\b", re.I)
    assert any(event.search(line) and "started" in line.lower() for line in lines), voice
    tap("Try a practice round")
    find("Check pitches")
    for pitch in (1, 5, 1):
        tap(f"Pitch {pitch}")
    tap("Check pitches")
    find("3 of 3 pitches correct")
    (evidence / "android-sound-memory-audio-preview.png").write_bytes(adb("exec-out", "screencap", "-p"))
    print("Android debug preview: AudioService recorded a SoundPool start and actual tone practice scored 3/3.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", type=Path, default=ROOT / "build" / "qa-memory-preview-web")
    parser.add_argument("--emulator")
    parser.add_argument("--android-audio", action="store_true", help="Use the debug preview APK selected for MEM08.")
    parser.add_argument("--evidence", type=Path, default=ROOT / "build" / "qa-sound-memory")
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    if args.emulator:
        if not re.fullmatch(r"emulator-\d+", args.emulator):
            raise SystemExit("Use a dedicated Android emulator serial.")
        if args.android_audio:
            android_audio(args.emulator, args.evidence)
        else:
            android(args.emulator, args.evidence, game_id="MEM08", title="Sound Memory", slug="sound-memory")
    else:
        chrome(args.build, args.evidence)


if __name__ == "__main__":
    main()

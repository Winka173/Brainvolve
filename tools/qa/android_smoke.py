"""Run the Memory Grid smoke flow through a dedicated Android emulator."""

import argparse
import re
import subprocess
import time
from pathlib import Path
from xml.etree import ElementTree

PACKAGE = "com.apps.winka.brainvolve"
COMPONENT = f"{PACKAGE}/.MainActivity"
DUMP_PATH = "/data/local/tmp/cognivia-audit.xml"


def run(serial, evidence, observe_active_time=False):
    def adb(*args):
        return subprocess.run(
            ["adb", "-s", serial, *args],
            check=True,
            capture_output=True,
        ).stdout

    def ui():
        adb("shell", "uiautomator", "dump", DUMP_PATH)
        xml = ElementTree.fromstring(adb("shell", "cat", DUMP_PATH))
        return {
            node.get("content-desc"): node
            for node in xml.iter("node")
            if node.get("package") == PACKAGE and node.get("content-desc")
        }

    def tap(nodes, label):
        node = nodes.get(label)
        if node is None:
            raise AssertionError(f"Missing {label!r} in {list(nodes)}")
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.get("bounds")))
        adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))

    def take(filename):
        data = adb("exec-out", "screencap", "-p")
        if not data.startswith(b"\x89PNG\r\n\x1a\n"):
            raise AssertionError(f"Expected a PNG capture for {filename}")
        (evidence / f"android-{filename}.png").write_bytes(data)

    def cold_open():
        adb("shell", "am", "force-stop", PACKAGE)
        launch = adb("shell", "am", "start", "-W", "-n", COMPONENT).decode()
        assert "LaunchState: COLD" in launch, launch
        return ui()

    original_airplane = adb("shell", "settings", "get", "global", "airplane_mode_on").strip()
    original_wifi = adb("shell", "cmd", "wifi", "status").startswith(b"Wifi is enabled")
    changed_airplane = original_airplane != b"1"
    try:
        if changed_airplane:
            adb("shell", "cmd", "connectivity", "airplane-mode", "enable")
        if original_wifi:
            adb("shell", "svc", "wifi", "disable")
        for _ in range(10):
            default_network = [
                line.strip() for line in adb("shell", "dumpsys", "connectivity").decode().splitlines()
                if "Active default network" in line
            ]
            if default_network == ["Active default network: none"]:
                break
            time.sleep(0.5)
        else:
            raise AssertionError(f"Emulator still has a default network: {default_network}")

        home = cold_open()
        print(default_network[0], flush=True)
        take("home")
        tap(home, "Play Memory Grid")
        controls = ui()
        if "Discard saved session" in controls:
            raise AssertionError("Use a clean QA profile or finish its saved session before running this check.")
        toggle = next(label for label in controls if label.startswith("Self-paced preview"))
        tap(controls, toggle)
        started = time.monotonic()
        tap(ui(), "Start session")

        for number in range(1, 6):
            preview = ui()
            assert f"Round {number} of 5" in preview, list(preview)
            targets = [label.removesuffix(", marked") for label in preview if label.endswith(", marked")]
            assert len(targets) == 3, targets
            if number == 1:
                take("preview")
                if observe_active_time:
                    adb("shell", "input", "keyevent", "KEYCODE_HOME")
                    time.sleep(7)
                    tap(cold_open(), "Play Memory Grid")
                    saved = ui()
                    assert "Saved session · Round 1 of 5" in saved, list(saved)
                    tap(saved, "Resume")
                    preview = ui()
                    assert [label.removesuffix(", marked") for label in preview
                            if label.endswith(", marked")] == targets
            tap(preview, "Hide marks")
            recall = ui()
            assert not any(label.endswith(", marked") for label in recall), list(recall)
            for target in targets:
                assert preview[f"{target}, marked"].get("bounds") == recall[target].get("bounds"), target
            if number == 1:
                take("recall")
            for target in targets:
                tap(recall, target)
            tap(recall, "Check answer")
            grade = ui()
            assert "3/3 found · 0 extra" in grade, list(grade)
            for target in targets:
                assert recall[target].get("bounds") == grade[f"{target}, correct"].get("bounds"), target
            if number == 1:
                take("feedback")
            tap(grade, "See results" if number == 5 else "Next round")
            if number == 1:
                before_kill = ui()
                expected = {label for label in before_kill if label.endswith(", marked")}
                assert len(expected) == 3, list(before_kill)
                tap(cold_open(), "Play Memory Grid")
                paused = ui()
                assert "Saved session · Round 2 of 5" in paused, list(paused)
                take("saved-session")
                tap(paused, "Resume")
                resumed = ui()
                assert {label for label in resumed if label.endswith(", marked")} == expected

        results = ui()
        if observe_active_time:
            print(f"Android emulator: Memory Grid completed in {time.monotonic() - started:.1f} s wall time, including seven seconds on Home and two process restarts.", flush=True)
        assert any("500 / 500" in label for label in results), list(results)
        assert any("15 / 15" in label for label in results), list(results)
        take("results")
        tap(cold_open(), "Play Memory Grid")
        tap(ui(), "View last result")
        results = ui()
        assert any("500 / 500" in label for label in results), list(results)
        tap(results, "Play again")
        tap(ui(), "Try a practice round")
        adb("shell", "input", "keyevent", "KEYCODE_HOME")
        adb("shell", "am", "start", "-W", "-n", COMPONENT)
        paused = ui()
        assert "Session paused" in paused, list(paused)
        tap(paused, "Resume")
        assert "Remember these tiles" in ui()
        print("Android emulator: five offline rounds, force-stop checkpoint and result recovery, score 500 / 500, background/resume pass.", flush=True)
    finally:
        if changed_airplane:
            adb("shell", "cmd", "connectivity", "airplane-mode", "disable")
        if original_wifi:
            adb("shell", "svc", "wifi", "enable")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator", required=True)
    parser.add_argument("--evidence", default="build/audit-evidence")
    parser.add_argument("--observe-active-time", action="store_true")
    args = parser.parse_args()
    if not re.fullmatch(r"emulator-\d+", args.emulator):
        raise SystemExit("Choose an Android emulator serial, such as emulator-5558.")
    evidence = Path(args.evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    run(args.emulator, evidence, args.observe_active_time)


if __name__ == "__main__":
    main()

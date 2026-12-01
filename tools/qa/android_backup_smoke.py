"""Verify real Android document picker export and idempotent import on an emulator."""

import argparse
import hashlib
import json
import re
import subprocess
from pathlib import Path
from xml.etree import ElementTree

PACKAGE = "com.example.cognivia"
DUMP = "/data/local/tmp/cognivia-backup-qa.xml"
DOWNLOADS = "/sdcard/Download"


def run(serial, evidence, require_logic=False, require_color=False, require_addition=False, require_rotation=False, require_reaction=False):
    def adb(*args):
        return subprocess.run(
            ["adb", "-s", serial, *args], check=True, capture_output=True,
        ).stdout

    def nodes():
        adb("shell", "uiautomator", "dump", DUMP)
        return list(ElementTree.fromstring(adb("shell", "cat", DUMP)).iter("node"))

    def wait_for_description(label):
        for _ in range(6):
            if any(row.get("content-desc") == label for row in nodes()):
                return
        raise AssertionError(f"Missing confirmation {label!r}.")

    def tap(label, field="content-desc", scroll=False):
        for _ in range(4 if scroll else 1):
            matches = [row for row in nodes() if row.get(field) == label]
            if matches:
                x1, y1, x2, y2 = map(int, re.findall(r"\d+", matches[0].get("bounds")))
                adb("shell", "input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))
                return
            if scroll:
                adb("shell", "input", "swipe", "510", "1780", "510", "1050", "300")
        raise AssertionError(f"Missing UI control {label!r}.")

    def backups():
        return {
            name for name in adb("shell", "ls", DOWNLOADS).decode().splitlines()
            if name.startswith("cognivia-progress") and name.endswith(".json")
        }

    previous_files = backups()
    adb("shell", "am", "force-stop", PACKAGE)
    adb("shell", "am", "start", "-W", "-n", f"{PACKAGE}/.MainActivity")
    tap("Progress backup", scroll=True)
    tap("Prepare backup file")
    tap("Save backup file")
    assert any(row.get("text") == "Downloads" for row in nodes()), "Select Downloads on this QA emulator."
    tap("SAVE", "text")
    wait_for_description("Backup export complete.")
    created_files = backups() - previous_files
    assert len(created_files) == 1, created_files
    filename = created_files.pop()
    assert re.fullmatch(r"cognivia-progress(?: \(\d+\))?\.json", filename), filename
    # Pass the generated document name as a single shell argument, even with an SAF suffix.
    details = json.loads(adb("shell", "cat", f"'{DOWNLOADS}/{filename}'"))
    assert details["format"] == "cognivia-progress" and details["version"] == 4
    assert details["sha256"] == hashlib.sha256(details["payload"].encode()).hexdigest()
    payload = json.loads(details["payload"])
    assert set(payload["games"]) == {"MEM01", "LOG01", "ATT02", "MAT01", "SPA01", "SPD01"}
    sessions = payload["sessions"]
    assert any(session["game"] == "MEM01" for session in sessions)
    assert all(session["game"] in payload["games"] for session in sessions)
    if require_logic:
        assert any(session["game"] == "LOG01" and session["completedMs"] is not None for session in sessions)
    if require_color:
        assert any(session["game"] == "ATT02" and session["completedMs"] is not None for session in sessions)
    if require_addition:
        assert any(session["game"] == "MAT01" and session["completedMs"] is not None for session in sessions)
    if require_rotation:
        assert any(session["game"] == "SPA01" and session["completedMs"] is not None for session in sessions)
    if require_reaction:
        assert any(session["game"] == "SPD01" and session["completedMs"] is not None for session in sessions)

    tap("Open backup file")
    tap(filename, "text")
    assert any((row.get("content-desc") or "").startswith("Backup preview") for row in nodes())
    capture = adb("exec-out", "screencap", "-p")
    assert capture.startswith(b"\x89PNG\r\n\x1a\n")
    (evidence / "android-backup-preview.png").write_bytes(capture)
    tap("Merge with local progress")
    wait_for_description("Imported 0 · Updated 0")
    print(f"Android DocumentsUI exported and reopened {len(sessions)} checksummed sessions with no duplicate writes.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator", required=True)
    parser.add_argument("--evidence", default="build/audit-evidence")
    parser.add_argument("--require-logic", action="store_true")
    parser.add_argument("--require-color", action="store_true")
    parser.add_argument("--require-addition", action="store_true")
    parser.add_argument("--require-rotation", action="store_true")
    parser.add_argument("--require-reaction", action="store_true")
    args = parser.parse_args()
    if not re.fullmatch(r"emulator-\d+", args.emulator):
        raise SystemExit("Specify a dedicated Android emulator.")
    evidence = Path(args.evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    run(args.emulator, evidence, args.require_logic, args.require_color, args.require_addition, args.require_rotation, args.require_reaction)


if __name__ == "__main__":
    main()

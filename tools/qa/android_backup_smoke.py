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


def run(serial, evidence, required_games, require_garden, require_progression, require_assessment, require_active_time, require_addition_time, require_logic_time, require_color_time, require_rotation_time, require_reaction_time, require_word_time):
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
    for _ in range(5):
        if any(row.get("text") == "Downloads" for row in nodes()):
            break
    else:
        raise AssertionError("Select Downloads on this QA emulator.")
    tap("SAVE", "text")
    wait_for_description("Backup export complete.")
    created_files = backups() - previous_files
    assert len(created_files) == 1, created_files
    filename = created_files.pop()
    assert re.fullmatch(r"cognivia-progress(?: \(\d+\))?\.json", filename), filename
    # Pass the generated document name as a single shell argument, even with an SAF suffix.
    details = json.loads(adb("shell", "cat", f"'{DOWNLOADS}/{filename}'"))
    version = details["version"]
    assert details["format"] == "cognivia-progress" and 4 <= version <= 14
    assert details["sha256"] == hashlib.sha256(details["payload"].encode()).hexdigest()
    payload = json.loads(details["payload"])
    assert set(payload["games"]) == {"MEM01", "LOG01", "ATT02", "MAT01", "SPA01", "SPD01", "LAN01", "PRB02", "PAT01", "MUL01"}
    if version < 8:
        assert ("progression" in payload) == (version >= 6)
        assert ("assessment" in payload) == (version == 7)
    if version == 5:
        assert "garden" in payload
    if require_garden:
        assert details["version"] >= 5
        assert payload["garden"]["layout"], "A placed item is needed for the Garden backup check."
    if require_progression:
        assert details["version"] >= 6
        progression = payload["progression"]
        assert progression["version"] == 1 and progression["rewards"]
        assert any(activity["state"] == "completed" for activity in progression["activities"])
    if require_assessment:
        assert version >= 7
        assessment = payload["assessment"]
        assert assessment["version"] == 1
        completed_assessments = [entry for entry in assessment["sessions"] if entry["completedMs"] is not None]
        assert completed_assessments and all(entry["game"] == "MAT01" and entry["tier"] == "starter" and len(entry["answers"]) == 12 for entry in completed_assessments)
        assessment_ids = {entry["id"] for entry in assessment["sessions"]}
        assert all("activeMs" not in entry for entry in assessment["sessions"])
        assert all(entry["id"] not in assessment_ids for entry in payload["sessions"])
        assert all(entry["id"] not in assessment_ids for entry in payload["progression"]["rewards"])
    sessions = payload["sessions"]
    measured = [
        session for session in sessions
        if session["game"] == "MEM01" and session["completedMs"] is not None
        and isinstance(session.get("activeMs"), int) and session["activeMs"] > 0
    ]
    if require_active_time:
        assert version >= 8 and measured, "Complete a newly measured Memory Grid session."
    addition_measured = [
        session for session in sessions
        if session["game"] == "MAT01" and session["completedMs"] is not None
        and isinstance(session.get("activeMs"), int) and session["activeMs"] > 0
    ]
    if require_addition_time:
        assert version >= 9 and addition_measured, "Complete a newly measured Quick Addition practice session."
    logic_measured = [
        session for session in sessions
        if session["game"] == "LOG01" and session["completedMs"] is not None
        and isinstance(session.get("activeMs"), int) and session["activeMs"] > 0
    ]
    if require_logic_time:
        assert version >= 10 and logic_measured, "Complete a newly measured Logic Grid session."
    color_measured = [
        session for session in sessions
        if session["game"] == "ATT02" and session["completedMs"] is not None
        and isinstance(session.get("activeMs"), int) and session["activeMs"] > 0
    ]
    if require_color_time:
        assert version >= 11 and color_measured, "Complete a newly measured Color Conflict session."
    rotation_measured = [
        session for session in sessions
        if session["game"] == "SPA01" and session["completedMs"] is not None
        and isinstance(session.get("activeMs"), int) and session["activeMs"] > 0
    ]
    if require_rotation_time:
        assert version >= 12 and rotation_measured, "Complete a newly measured Mental Rotation session."
    reaction_measured = [
        session for session in sessions
        if session["game"] == "SPD01" and session["completedMs"] is not None
        and isinstance(session.get("activeMs"), int) and session["activeMs"] > 0
    ]
    if require_reaction_time:
        assert version >= 13 and reaction_measured, "Complete a newly measured Reaction Tap session."
    words_measured = [
        session for session in sessions
        if session["game"] == "LAN01" and session["completedMs"] is not None
        and isinstance(session.get("activeMs"), int) and session["activeMs"] > 0
    ]
    if require_word_time:
        assert version >= 14 and words_measured, "Complete a newly measured Word Builder session."
    assert any(session["game"] == "MEM01" for session in sessions)
    assert all(session["game"] in payload["games"] for session in sessions)
    completed_games = {session["game"] for session in sessions if session["completedMs"] is not None}
    assert set(required_games) <= completed_games, (required_games, completed_games)

    tap("Open backup file")
    tap(filename, "text")
    assert any((row.get("content-desc") or "").startswith("Backup preview") for row in nodes())
    capture = adb("exec-out", "screencap", "-p")
    assert capture.startswith(b"\x89PNG\r\n\x1a\n")
    (evidence / "android-backup-preview.png").write_bytes(capture)
    tap("Merge with local progress")
    wait_for_description("Imported 0 · Updated 0")
    print(f"Android DocumentsUI exported and reopened {len(sessions)} checksummed sessions with no duplicate writes.")
    if require_garden:
        print(f"Android DocumentsUI included {len(payload['garden']['layout'])} placed garden items.")
    if require_progression:
        print(f"Android DocumentsUI v{details['version']} included {len(progression['rewards'])} Journey records and {len(progression['activities'])} daily activities.")
    if require_assessment:
        print(f"Android DocumentsUI v{version} included {len(completed_assessments)} completed assessments in their own scope.")
    if require_active_time:
        print(f"Android DocumentsUI v{version} included {len(measured)} measured Memory Grid completions totaling {sum(row['activeMs'] for row in measured)} ms.")
    if require_addition_time:
        print(f"Android DocumentsUI v{version} included {len(addition_measured)} measured Quick Addition completions totaling {sum(row['activeMs'] for row in addition_measured)} ms.")
    if require_logic_time:
        print(f"Android DocumentsUI v{version} included {len(logic_measured)} measured Logic Grid completions totaling {sum(row['activeMs'] for row in logic_measured)} ms.")
    if require_color_time:
        print(f"Android DocumentsUI v{version} included {len(color_measured)} measured Color Conflict completions totaling {sum(row['activeMs'] for row in color_measured)} ms.")
    if require_rotation_time:
        print(f"Android DocumentsUI v{version} included {len(rotation_measured)} measured Mental Rotation completions totaling {sum(row['activeMs'] for row in rotation_measured)} ms.")
    if require_reaction_time:
        print(f"Android DocumentsUI v{version} included {len(reaction_measured)} measured Reaction Tap completions totaling {sum(row['activeMs'] for row in reaction_measured)} ms.")
    if require_word_time:
        print(f"Android DocumentsUI v{version} included {len(words_measured)} measured Word Builder completions totaling {sum(row['activeMs'] for row in words_measured)} ms.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator", required=True)
    parser.add_argument("--evidence", default="build/audit-evidence")
    parser.add_argument("--require-completed", nargs="*", default=[])
    parser.add_argument("--require-garden", action="store_true")
    parser.add_argument("--require-progression", action="store_true")
    parser.add_argument("--require-assessment", action="store_true")
    parser.add_argument("--require-active-time", action="store_true")
    parser.add_argument("--require-addition-time", action="store_true")
    parser.add_argument("--require-logic-time", action="store_true")
    parser.add_argument("--require-color-time", action="store_true")
    parser.add_argument("--require-rotation-time", action="store_true")
    parser.add_argument("--require-reaction-time", action="store_true")
    parser.add_argument("--require-word-time", action="store_true")
    args = parser.parse_args()
    if not re.fullmatch(r"emulator-\d+", args.emulator):
        raise SystemExit("Specify a dedicated Android emulator.")
    evidence = Path(args.evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    run(args.emulator, evidence, args.require_completed, args.require_garden, args.require_progression, args.require_assessment, args.require_active_time, args.require_addition_time, args.require_logic_time, args.require_color_time, args.require_rotation_time, args.require_reaction_time, args.require_word_time)


if __name__ == "__main__":
    main()

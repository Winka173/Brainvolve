"""Verify real Android document picker export and idempotent import on an emulator."""

import argparse
import hashlib
import json
import re
import subprocess
from pathlib import Path
from xml.etree import ElementTree

PACKAGE = "com.apps.winka.brainvolve"
DUMP = "/data/local/tmp/cognivia-backup-qa.xml"
DOWNLOADS = "/sdcard/Download"
MEASURED_GAMES = {
    "active": ("MEM01", "Memory Grid", 8),
    "addition": ("MAT01", "Quick Addition", 9),
    "logic": ("LOG01", "Logic Grid", 10),
    "color": ("ATT02", "Color Conflict", 11),
    "rotation": ("SPA01", "Mental Rotation", 12),
    "reaction": ("SPD01", "Reaction Tap", 13),
    "word": ("LAN01", "Word Builder", 14),
    "water": ("PRB02", "Water Sort", 15),
    "pattern": ("PAT01", "Pattern Matrix", 16),
    "dual": ("MUL01", "Dual Task", 17),
}


def run(serial, evidence, required_games, require_garden, require_progression, require_assessment, required_time):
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

    def tap(label, field="content-desc", scroll=False, attempts=3):
        for _ in range(max(4, attempts) if scroll else attempts):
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
            if name.startswith("brainvolve-progress") and name.endswith(".json")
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
    assert re.fullmatch(r"brainvolve-progress(?: \(\d+\))?\.json", filename), filename
    # Pass the generated document name as a single shell argument, even with an SAF suffix.
    details = json.loads(adb("shell", "cat", f"'{DOWNLOADS}/{filename}'"))
    version = details["version"]
    assert details["format"] == "cognivia-progress" and 4 <= version <= 18
    assert details["sha256"] == hashlib.sha256(details["payload"].encode()).hexdigest()
    payload = json.loads(details["payload"])
    expected = {"MEM01", "LOG01", "ATT02", "MAT01", "SPA01", "SPD01", "LAN01", "PRB02", "PAT01", "MUL01"}
    if version >= 18:
        available = set(payload["games"])
        assert expected < available <= expected | {"MEM02", "MEM03", "MEM04", "MEM05", "MEM06", "MEM07", "MEM08", "MEM09", "MEM10", "MEM11", "MEM12", "MEM13", "MEM14", "MEM15", "MEM16", "MEM17", "MEM18", "MEM19", "MEM20", "LOG02", "LOG03", "LOG04", "LOG05", "LOG06", "LOG07", "LOG08", "LOG09", "LOG10", "LOG11", "LOG12", "LOG13", "LOG14", "LOG15", "LOG16", "LOG17", "LOG18", "LOG19", "LOG20", "ATT01", "ATT03", "ATT04", "ATT05", "ATT06", "ATT07", "ATT08", "ATT09", "ATT10", "ATT11", "ATT12", "ATT13", "ATT14", "ATT15", "MAT02", "MAT03", "MAT04", "MAT05", "MAT06", "MAT07", "MAT08", "MAT09", "MAT10", "MAT11", "MAT12", "MAT13", "MAT14", "MAT15", "MAT16", "MAT17", "MAT18", "MAT19", "MAT20", "SPA02", "SPA03", "SPA04", "SPA05", "SPA06", "SPA07", "SPA08", "SPA09", "SPA10", "SPA11", "SPA12", "SPA13", "SPA14", "SPA15", "SPD03", "SPD04", "SPD05", "SPD06", "SPD07", "SPD08", "SPD09", "SPD10", "PAT03", "PAT04", "PAT05", "PAT06", "PAT07", "PAT08", "PAT09", "PAT10", "PAT11", "PAT12", "PAT13", "PAT14", "PAT15", "PRB03", "PRB04", "PRB05", "PRB06", "PRB07", "PRB08", "PRB09", "PRB10", "PRB11", "PRB12", "PRB13", "PRB14", "PRB15", "MUL02", "MUL03", "MUL04", "MUL05", "MUL06", "MUL07", "MUL08", "MUL10", "LAN03", "LAN04", "LAN05", "LAN06", "LAN07", "LAN08", "LAN09", "LAN10", "LAN11", "LAN12", "LAN13", "LAN14", "LAN15", "SPD02", "PRB01", "PAT02", "MUL09", "LAN02"}
    else:
        assert set(payload["games"]) == expected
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
    measured_games = {}
    for game_id, title, introduced in required_time:
        durations = [
            session["activeMs"] for session in sessions
            if session["game"] == game_id and session["completedMs"] is not None
            and type(session.get("activeMs")) is int and session["activeMs"] > 0
        ]
        assert version >= introduced and durations, f"Complete a newly measured {title} session."
        measured_games[title] = durations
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
    for title, durations in measured_games.items():
        print(f"Android DocumentsUI v{version} included {len(durations)} measured {title} completions totaling {sum(durations)} ms.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator", required=True)
    parser.add_argument("--evidence", default="build/audit-evidence")
    parser.add_argument("--require-completed", nargs="*", default=[])
    parser.add_argument("--require-garden", action="store_true")
    parser.add_argument("--require-progression", action="store_true")
    parser.add_argument("--require-assessment", action="store_true")
    for flag, game in MEASURED_GAMES.items():
        parser.add_argument(f"--require-{flag}-time", dest="required_time", action="append_const", const=game, default=[])
    args = parser.parse_args()
    if not re.fullmatch(r"emulator-\d+", args.emulator):
        raise SystemExit("Specify a dedicated Android emulator.")
    evidence = Path(args.evidence)
    evidence.mkdir(parents=True, exist_ok=True)
    run(args.emulator, evidence, args.require_completed, args.require_garden,
        args.require_progression, args.require_assessment, args.required_time)


if __name__ == "__main__":
    main()

"""Restore a real transfer and export history through the Windows release UI."""

import argparse
import ctypes as ct
from ctypes import wintypes as win
import hashlib
import json
import os
from pathlib import Path
import sqlite3
import subprocess
import tempfile
import time

from PIL import ImageGrab

import windows_picker_probe as dialog_qa
from history_smoke import verify_files

user = dialog_qa.user
pointer = ct.c_void_p
user.GetWindowRect.argtypes = [pointer, ct.POINTER(win.RECT)]
user.GetForegroundWindow.restype = pointer
user.SetForegroundWindow.argtypes = [pointer]
user.GetDpiForWindow.argtypes = [pointer]
user.SetWindowPos.argtypes = [pointer, pointer, ct.c_int, ct.c_int, ct.c_int, ct.c_int, win.UINT]
user.ScreenToClient.argtypes = [pointer, ct.POINTER(win.POINT)]
frame = ct.WinDLL("dwmapi").DwmGetWindowAttribute
frame.argtypes = [pointer, win.DWORD, pointer, win.DWORD]
dialog_qa.kernel.OpenProcess.argtypes = [win.DWORD, win.BOOL, win.DWORD]
dialog_qa.kernel.OpenProcess.restype = pointer


def run(executable, fixture, evidence):
    archive = json.loads(fixture.read_bytes())
    assert archive["version"] in (8, 18)
    payload = archive["payload"]
    assert archive["sha256"] == hashlib.sha256(payload.encode()).hexdigest()
    original, = json.loads(payload)["sessions"]
    assert original["game"] == "MEM01" and original["activeMs"] > 0

    user.SetProcessDPIAware()
    profile = Path(tempfile.mkdtemp(prefix="cognivia-windows-history-qa-"))
    desktop = user.GetThreadDesktop(dialog_qa.kernel.GetCurrentThreadId())
    process = subprocess.Popen(
        [str(executable)], cwd=executable.parent,
        env={**os.environ, "LOCALAPPDATA": str(profile)},
    )
    handle = dialog_qa.kernel.OpenProcess(0x00100000, False, process.pid)
    try:
        if not handle:
            raise ct.WinError(ct.get_last_error())
        app = dialog_qa.ProcessInfo(hProcess=handle, dwProcessId=process.pid)
        hwnd = dialog_qa.dialog(app, desktop, "Brainvolve")
        if user.GetDpiForWindow(hwnd) != 96:
            raise RuntimeError("This coordinate-based QA script expects 100% Windows scaling.")
        # Keep the current Home catalog and its progress actions visible together.
        user.SetWindowPos(hwnd, 0, 70, 40, 1230, 1030, 0x0040)
        user.SetForegroundWindow(hwnd)
        view = flutter_view(hwnd)
        time.sleep(0.8)

        def tap(x, y):
            if user.GetForegroundWindow() != hwnd:
                raise RuntimeError("The Cognivia QA window lost focus.")
            rect = win.RECT()
            if not user.GetWindowRect(hwnd, ct.byref(rect)):
                raise ct.WinError(ct.get_last_error())
            point = win.POINT(rect.left + x, rect.top + y)
            if not user.ScreenToClient(view, ct.byref(point)):
                raise ct.WinError(ct.get_last_error())
            position = (point.y << 16) | point.x
            for message, buttons in ((0x0200, 0), (0x0201, 1), (0x0202, 0)):
                if not user.PostMessageW(view, message, buttons, position):
                    raise ct.WinError(ct.get_last_error())
            time.sleep(0.6)

        def capture(name):
            if user.GetForegroundWindow() != hwnd:
                raise RuntimeError("The Cognivia QA window lost focus.")
            rect = win.RECT()
            if frame(hwnd, 9, ct.byref(rect), ct.sizeof(rect)) != 0:
                raise RuntimeError("The rendered window bounds are unavailable.")
            ImageGrab.grab(bbox=(rect.left, rect.top, rect.right, rect.bottom)).save(
                evidence / f"windows-live-{name}.png"
            )

        def pick(name, file):
            dialog = dialog_qa.dialog(app, desktop, name)
            dialog_qa.choose(app, desktop, dialog, file)
            time.sleep(0.75)

        tap(645, 835)  # Progress backup
        tap(616, 265)  # Open backup file
        pick("Open", fixture)
        tap(615, 633)  # Merge with local progress
        database = profile / "Cognivia" / "progress.sqlite"
        with sqlite3.connect(f"{database.as_uri()}?mode=ro", uri=True) as connection:
            assert connection.execute(
                "SELECT id, active_ms FROM memory_sessions WHERE completed_ms IS NOT NULL"
            ).fetchall() == [(original["id"], original["activeMs"])]

        tap(36, 60)  # Back
        tap(859, 981)  # Insights
        tap(337, 122)  # Training activity
        capture("training-time")
        tap(37, 61)  # Back
        tap(620, 121)  # Export history
        capture("history-export")
        tap(389, 255)  # Save CSV
        pick("Save As", None)
        assert not list(profile.glob("*.csv"))

        csv_file = profile / "history.csv"
        json_file = profile / "history.json"
        tap(389, 255)  # Save CSV
        pick("Save As", csv_file)
        tap(546, 255)  # Save JSON
        pick("Save As", json_file)
        record, = verify_files(csv_file.read_bytes(), json_file.read_bytes(), None)
        assert (record["session_id"], record["active_ms"], record["score"], record["maximum"]) == (
            original["id"], original["activeMs"], 500, 500,
        )
        capture("history-export-complete")
        print(f"Windows: the release UI restored a real v{archive['version']} session, canceled Save As and exported matching 500/500 and {record['active_ms']} ms in CSV and JSON.")
        print(f"Isolated QA profile retained at {profile}")
    finally:
        if process.poll() is None:
            for window, _title, _visible in dialog_qa.windows(desktop, process.pid):
                user.PostMessageW(window, dialog_qa.WM_CLOSE, 0, 0)
            try:
                process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                process.terminate()
                process.wait()
        if handle:
            dialog_qa.kernel.CloseHandle(handle)


def flutter_view(hwnd):
    children = []

    @dialog_qa.WINDOW_CALLBACK
    def collect(child, _):
        title = ct.create_unicode_buffer(50)
        user.GetClassNameW(child, title, len(title))
        if title.value == "FLUTTERVIEW":
            children.append(child)
        return True

    user.EnumChildWindows(hwnd, collect, 0)
    view, = children
    return view


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--exe", type=Path, required=True)
    parser.add_argument("--fixture", type=Path, required=True)
    parser.add_argument("--evidence", type=Path, default=Path("build/audit-evidence"))
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)
    run(args.exe.resolve(strict=True), args.fixture.resolve(strict=True), args.evidence.resolve())

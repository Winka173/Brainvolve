"""Verify the actual Windows file dialogs and production backup file adapter.

Build the companion Dart entry point in a disposable Windows checkout first.
The probe opens a private desktop and writes only to a separate temporary directory.
It uses the English Windows file-dialog titles.
"""

import argparse
import ctypes as ct
from ctypes import wintypes as w
import os
from pathlib import Path
import tempfile
import time

if os.name != "nt":
    raise SystemExit("This probe requires Windows.")

WM_SETTEXT = 0x000C
WM_GETTEXT = 0x000D
WM_CLOSE = 0x0010
WM_COMMAND = 0x0111
FILE_NAME_CONTROL_IDS = (1001, 0x47C)
ACCEPT_CONTROL = 1
CANCEL_CONTROL = 2
PRIVATE_DESKTOP_ACCESS = 0x10000000
CREATE_NO_WINDOW = 0x08000000
ABORT_IF_HUNG = 0x0002

user = ct.WinDLL("user32", use_last_error=True)
kernel = ct.WinDLL("kernel32", use_last_error=True)
pointer = ct.c_void_p


class Startup(ct.Structure):
    _fields_ = [
        ("cb", w.DWORD), ("lpReserved", w.LPWSTR), ("lpDesktop", w.LPWSTR),
        ("lpTitle", w.LPWSTR), ("dwX", w.DWORD), ("dwY", w.DWORD),
        ("dwXSize", w.DWORD), ("dwYSize", w.DWORD), ("dwXCountChars", w.DWORD),
        ("dwYCountChars", w.DWORD), ("dwFillAttribute", w.DWORD), ("dwFlags", w.DWORD),
        ("wShowWindow", w.WORD), ("cbReserved2", w.WORD), ("lpReserved2", pointer),
        ("hStdInput", pointer), ("hStdOutput", pointer), ("hStdError", pointer),
    ]


class ProcessInfo(ct.Structure):
    _fields_ = [("hProcess", pointer), ("hThread", pointer), ("dwProcessId", w.DWORD), ("dwThreadId", w.DWORD)]

user.CreateDesktopW.argtypes = [w.LPCWSTR, w.LPCWSTR, pointer, w.DWORD, w.DWORD, pointer]
user.CreateDesktopW.restype = pointer
user.SetThreadDesktop.argtypes = [pointer]
user.SetThreadDesktop.restype = w.BOOL
user.GetThreadDesktop.argtypes = [w.DWORD]
user.GetThreadDesktop.restype = pointer
user.CloseDesktop.argtypes = [pointer]
kernel.CreateProcessW.argtypes = [
    w.LPCWSTR, w.LPWSTR, pointer, pointer, w.BOOL, w.DWORD, pointer,
    w.LPCWSTR, ct.POINTER(Startup), ct.POINTER(ProcessInfo),
]
kernel.CreateProcessW.restype = w.BOOL
kernel.CloseHandle.argtypes = [pointer]
kernel.WaitForSingleObject.argtypes = [pointer, w.DWORD]
kernel.TerminateProcess.argtypes = [pointer, w.UINT]
WINDOW_CALLBACK = ct.WINFUNCTYPE(w.BOOL, w.HWND, w.LPARAM)
user.EnumDesktopWindows.argtypes = [pointer, WINDOW_CALLBACK, w.LPARAM]
user.EnumChildWindows.argtypes = [pointer, WINDOW_CALLBACK, w.LPARAM]
user.GetClassNameW.argtypes = [pointer, w.LPWSTR, ct.c_int]
user.GetWindowTextW.argtypes = [pointer, w.LPWSTR, ct.c_int]
user.GetWindowThreadProcessId.argtypes = [pointer, ct.POINTER(w.DWORD)]
user.IsWindowVisible.argtypes = [pointer]
user.GetDlgCtrlID.argtypes = [pointer]
user.SendMessageTimeoutW.argtypes = [
    pointer, w.UINT, ct.c_size_t, ct.c_ssize_t, w.UINT, w.UINT,
    ct.POINTER(ct.c_size_t),
]
user.SendMessageTimeoutW.restype = ct.c_ssize_t
user.PostMessageW.argtypes = [pointer, w.UINT, ct.c_size_t, ct.c_ssize_t]


def launch(path, desktop_name):
    startup = Startup(cb=ct.sizeof(Startup), lpDesktop=desktop_name)
    process = ProcessInfo()
    command = ct.create_unicode_buffer(f'"{path}"')
    if not kernel.CreateProcessW(
        str(path), command, None, None, False, CREATE_NO_WINDOW, None,
        str(path.parent), ct.byref(startup), ct.byref(process),
    ):
        raise ct.WinError(ct.get_last_error())
    kernel.CloseHandle(process.hThread)
    return process

def windows(desktop, pid):
    found = []

    @WINDOW_CALLBACK
    def collect(hwnd, _):
        actual = w.DWORD()
        user.GetWindowThreadProcessId(hwnd, ct.byref(actual))
        if actual.value == pid:
            name = ct.create_unicode_buffer(200)
            user.GetWindowTextW(hwnd, name, 200)
            found.append((hwnd, name.value, user.IsWindowVisible(hwnd)))
        return 1
    user.EnumDesktopWindows(desktop, collect, 0)
    return found


def wait_for(app, desktop, description, check):
    for _ in range(80):
        if value := check():
            return value
        if kernel.WaitForSingleObject(app.hProcess, 0) == 0:
            raise RuntimeError(f"Exited while waiting for {description}")
        time.sleep(.125)
    visible_titles = [title for _, title, visible in windows(desktop, app.dwProcessId) if visible and title]
    raise RuntimeError(f"Timed out waiting for {description}. Visible window titles: {visible_titles}")


def dialog(app, desktop, title, previous=None):
    def find_dialog():
        for hwnd, name, visible in windows(desktop, app.dwProcessId):
            if visible and name == title and hwnd != previous:
                return hwnd

    return wait_for(app, desktop, title, find_dialog)


def controls(hwnd):
    result = {}

    @WINDOW_CALLBACK
    def save(child, _):
        kind = ct.create_unicode_buffer(64)
        user.GetClassNameW(child, kind, len(kind))
        control_id = user.GetDlgCtrlID(child)
        if kind.value == "Edit" and control_id in FILE_NAME_CONTROL_IDS:
            result["file name"] = child
        if kind.value == "Button" and control_id in (ACCEPT_CONTROL, CANCEL_CONTROL):
            result[control_id] = child
        return 1
    user.EnumChildWindows(hwnd, save, 0)
    return result


def send(hwnd, message, wparam, lparam):
    returned = ct.c_size_t()
    sent = user.SendMessageTimeoutW(hwnd, message, wparam, lparam, ABORT_IF_HUNG, 3000, ct.byref(returned))
    if not sent:
        raise ct.WinError(ct.get_last_error())
    return returned.value


def choose(app, desktop, hwnd, path=None):
    action = CANCEL_CONTROL if path is None else ACCEPT_CONTROL

    def find_controls():
        available = controls(hwnd)
        if action in available and (path is None or "file name" in available):
            return available

    parts = wait_for(app, desktop, "native dialog controls", find_controls)
    if path is not None:
        value = ct.create_unicode_buffer(str(path))
        send(parts["file name"], WM_SETTEXT, 0, ct.addressof(value))
        received = ct.create_unicode_buffer(len(value))
        send(parts["file name"], WM_GETTEXT, len(received), ct.addressof(received))
        assert received.value == str(path), received.value
    if not user.PostMessageW(hwnd, WM_COMMAND, action, parts[action]):
        raise ct.WinError(ct.get_last_error())

def exercise(app, desktop, profile):
    csv = profile / "windows-history.csv"
    saved_csv = dialog(app, desktop, "Save As")
    choose(app, desktop, saved_csv, csv)
    wait_for(app, desktop, "CSV file", csv.is_file)
    assert csv.read_bytes() == b"id,score\r\nMEM01,500\r\n"
    print("Windows Save As wrote expected CSV bytes.")
    json_file = profile / "windows-history.json"
    saved_json = dialog(app, desktop, "Save As", saved_csv)
    choose(app, desktop, saved_json, json_file)
    wait_for(app, desktop, "JSON file", json_file.is_file)
    assert json_file.read_bytes() == b'{"fixture":"Windows picker","score":500}'
    print("Windows Save As wrote expected JSON bytes.")
    previous = saved_json
    for expected, original in (("brainvolve-history-part-1.csv", csv),
                               ("brainvolve-history-part-2.json", json_file)):
        numbered = dialog(app, desktop, "Save As", previous)
        editor = wait_for(app, desktop, "numbered file name", lambda: controls(numbered).get("file name"))
        proposed = ct.create_unicode_buffer(260)
        send(editor, WM_GETTEXT, len(proposed), ct.addressof(proposed))
        assert proposed.value == expected, (proposed.value, expected)
        path = profile / expected
        choose(app, desktop, numbered, path)
        wait_for(app, desktop, "numbered history file", path.is_file)
        assert path.read_bytes() == original.read_bytes()
        previous = numbered
    print("Windows Save As suggested numbered history names and wrote both files byte for byte.")
    opened = dialog(app, desktop, "Open")
    choose(app, desktop, opened, json_file)
    canceled = dialog(app, desktop, "Open", opened)
    choose(app, desktop, canceled)
    mark = profile / "result.txt"
    wait_for(app, desktop, "Dart adapter result", mark.is_file)
    final = mark.read_text(encoding="utf-8")
    print(final)
    assert final.startswith("CSV and JSON saved"), final
    print(f"QA files retained in {profile}")


def stop(app, desktop):
    if kernel.WaitForSingleObject(app.hProcess, 0) != 0:
        for hwnd, _, _ in windows(desktop, app.dwProcessId):
            user.PostMessageW(hwnd, WM_CLOSE, 0, 0)
        if kernel.WaitForSingleObject(app.hProcess, 2000) != 0:
            kernel.TerminateProcess(app.hProcess, 1)
    kernel.CloseHandle(app.hProcess)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--exe", type=Path, required=True, help="Release exe built with windows_picker_probe.dart.")
    exe = parser.parse_args().exe.resolve(strict=True)
    profile = Path(tempfile.mkdtemp(prefix="cognivia-picker-qa-"))
    os.environ["LOCALAPPDATA"] = str(profile)
    os.environ["COGNIVIA_PICKER_QA_RESULT"] = str(profile / "result.txt")
    name = f"CogniviaAudit{os.getpid()}"
    desktop = user.CreateDesktopW(name, None, None, 0, PRIVATE_DESKTOP_ACCESS, None)
    if not desktop:
        raise ct.WinError(ct.get_last_error())
    original = user.GetThreadDesktop(kernel.GetCurrentThreadId())
    try:
        if not user.SetThreadDesktop(desktop):
            raise ct.WinError(ct.get_last_error())
        app = launch(exe, name)
        try:
            exercise(app, desktop, profile)
        finally:
            stop(app, desktop)
    finally:
        user.SetThreadDesktop(original)
        user.CloseDesktop(desktop)


if __name__ == "__main__":
    main()

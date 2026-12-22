"""Verify Play Billing connectivity in an isolated Android build without requesting products or making a purchase."""

import argparse
import re
import shutil
import subprocess
import time
from pathlib import Path


PLUGIN_VERSION = "3.3.1"
APPLICATION_ID = "com.apps.winka.brainvolve.billingprobe"
PROBE = r"""
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: BillingProbe()));
}

class BillingProbe extends StatefulWidget {
  const BillingProbe({super.key});

  @override
  State<BillingProbe> createState() => BillingProbeState();
}

class BillingProbeState extends State<BillingProbe> {
  String status = 'checking';

  @override
  void initState() {
    super.initState();
    unawaited(checkStore());
  }

  Future<void> checkStore() async {
    String result;
    try {
      final available = await InAppPurchase.instance.isAvailable()
          .timeout(const Duration(seconds: 20));
      result = available ? 'available' : 'unavailable';
    } on TimeoutException {
      result = 'timed_out';
    } on Exception {
      result = 'error';
    }
    debugPrint('COGNIVIA_BILLING_PROBE: $result');
    if (mounted) setState(() => status = result);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cognivia billing probe')),
    body: Center(child: Text(status)),
  );
}
"""


def run(*command, cwd, capture=False, timeout=None):
    return subprocess.run(command, cwd=cwd, check=True, text=True, encoding="utf-8",
                          errors="replace", capture_output=capture, timeout=timeout).stdout


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--emulator", help="Optional dedicated Android emulator serial.")
    args = parser.parse_args()
    if args.emulator and not re.fullmatch(r"emulator-\d+", args.emulator):
        parser.error("--emulator expects a dedicated emulator serial.")

    root = Path(__file__).resolve().parents[2]
    source = root / "build" / "billing-probe-src"
    project_files = run(
        "git", "ls-files", "-z", "--", "android", "assets", "pubspec.yaml", "pubspec.lock",
        cwd=root, capture=True,
    )
    for item in filter(None, project_files.split("\0")):
        relative = Path(item)
        destination = source / relative
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(root / relative, destination)

    entrypoint = source / "lib" / "main.dart"
    entrypoint.parent.mkdir(parents=True, exist_ok=True)
    entrypoint.write_text(PROBE, encoding="utf-8")
    gradle = source / "android" / "app" / "build.gradle.kts"
    document = gradle.read_text(encoding="utf-8")
    updated, changes = re.subn(r'applicationId = \S+', f'applicationId = "{APPLICATION_ID}"', document)
    assert changes == 1, "Could not set the isolated probe package ID."
    gradle.write_text(updated, encoding="utf-8")

    flutter = shutil.which("flutter")
    if not flutter:
        raise SystemExit("Flutter executable not found.")
    run(flutter, "--suppress-analytics", "pub", "add", f"in_app_purchase:{PLUGIN_VERSION}", cwd=source)
    run(flutter, "--suppress-analytics", "build", "apk", "--release", "--no-pub",
        "--target-platform=android-x64", cwd=source)
    print(f"Built isolated Play Billing probe with in_app_purchase {PLUGIN_VERSION}.")

    if args.emulator:
        apk = source / "build" / "app" / "outputs" / "flutter-apk" / "app-release.apk"
        adb = ("adb", "-s", args.emulator)
        run(*adb, "install", "-r", str(apk), cwd=root)
        run(*adb, "shell", "am", "force-stop", APPLICATION_ID, cwd=root)
        run(*adb, "shell", "am", "start", "-n",
            f"{APPLICATION_ID}/com.apps.winka.brainvolve.MainActivity", cwd=root, timeout=15)
        stop = time.monotonic() + 45
        while time.monotonic() < stop:
            try:
                pid = run(*adb, "shell", "pidof", APPLICATION_ID, cwd=root, capture=True, timeout=5).strip()
            except subprocess.CalledProcessError:
                pid = ""
            if pid.isdecimal():
                stream = run(*adb, "logcat", "-d", f"--pid={pid}", "-v", "brief", "flutter:I", "*:S",
                             cwd=root, capture=True, timeout=5)
                findings = [line.strip() for line in stream.splitlines() if "COGNIVIA_BILLING_PROBE:" in line]
                if findings:
                    for finding in findings:
                        print(finding)
                    return
            time.sleep(1)
        raise SystemExit("The probe produced no Play Billing outcome.")


if __name__ == "__main__":
    main()

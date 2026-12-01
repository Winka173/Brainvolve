"""Build and package an offline-capable Cognivia Web release."""

import argparse
import base64
import hashlib
import json
from pathlib import Path
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "build" / "web"
TOOLS = ROOT / "tools" / "web"
WORKER = "offline-worker.js"
REGISTER = "register-offline.js"
REGISTER_TAG = f'  <script src="{REGISTER}" defer></script>'
REQUIRED = {
    "index.html",
    "flutter_bootstrap.js",
    "main.dart.js",
    "assets/AssetManifest.bin.json",
    "assets/FontManifest.json",
    "sqlite3.wasm",
    "drift_worker.js",
}


def package(output: Path) -> str:
    for name in sorted(REQUIRED):
        if not (output / name).is_file():
            raise SystemExit(f"Missing Web release file {name}.")

    index = output / "index.html"
    html = index.read_text(encoding="utf-8")
    if REGISTER_TAG not in html:
        if html.count("</body>") != 1:
            raise SystemExit("Expected a single closing body tag in index.html.")
        index.write_text(
            html.replace("</body>", f"{REGISTER_TAG}\n</body>"),
            encoding="utf-8",
            newline="\n",
        )
    shutil.copyfile(TOOLS / "register_offline.js", output / REGISTER)
    template = (TOOLS / "offline_worker.js").read_bytes()
    release = hashlib.sha256(template)
    files = {}
    total_bytes = 0
    for path in sorted(output.rglob("*"), key=lambda entry: entry.relative_to(output).as_posix()):
        parts = path.relative_to(output).parts
        if (not path.is_file() or any(part.startswith(".") for part in parts)
                or path.name in {WORKER, "flutter_service_worker.js"}
                or path.suffix == ".map" or path.suffix == ".symbols"):
            continue
        relative = "/".join(parts)
        content = path.read_bytes()
        digest = hashlib.sha256(content).digest()
        total_bytes += len(content)
        files[relative] = base64.b64encode(digest).decode("ascii")
        release.update(relative.encode("utf-8") + b"\0" + digest)

    version = release.hexdigest()
    manifest = json.dumps({"id": version, "files": files}, indent=2)
    (output / WORKER).write_bytes(f"const BUILD = {manifest};\n\n".encode() + template)
    print(f"Offline build {version[:12]} includes {len(files)} files ({total_bytes:,} bytes).")
    return version


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--package-only", action="store_true", help="Use an existing build/web.")
    args = parser.parse_args()
    if not args.package_only:
        flutter = shutil.which("flutter")
        if not flutter:
            raise SystemExit("Flutter was not found on PATH.")
        subprocess.run(
            [flutter, "--suppress-analytics", "build", "web", "--no-web-resources-cdn"],
            cwd=ROOT,
            check=True,
        )
    package(OUTPUT)


if __name__ == "__main__":
    main()

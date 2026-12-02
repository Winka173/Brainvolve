"""Validate asset provenance, present file digests and branded launch images."""

import hashlib
import json
from pathlib import Path
from xml.etree import ElementTree

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]


def asset_file(relative):
    path = (ROOT / relative).resolve()
    if not path.is_relative_to(ROOT) or not path.is_file():
        raise ValueError(f"Asset file unavailable: {relative}")
    return path


def verify_hash(path, expected):
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if digest != expected:
        raise ValueError(f"Content digest mismatch for {path.relative_to(ROOT)}.")


def main():
    records = json.loads(asset_file("assets/manifest.json").read_text(encoding="utf-8"))["assets"]
    identities = set()
    checked = 0
    for record in records:
        identifier = record["id"]
        if identifier in identities or not all(record.get(field) for field in ("author", "license", "provenance", "usedBy")):
            raise ValueError(f"Missing or duplicated asset provenance for {identifier}.")
        identities.add(identifier)
        path = asset_file(record["path"])
        if record.get("sha256"):
            verify_hash(path, record["sha256"])
            checked += 1
        if record.get("licensePath"):
            license_path = asset_file(record["licensePath"])
            if not license_path.read_bytes().strip():
                raise ValueError(f"Empty redistribution notice for {identifier}.")
            if record.get("licenseSha256"):
                verify_hash(license_path, record["licenseSha256"])
        for output in record.get("outputs", []):
            image = asset_file(output["path"])
            verify_hash(image, output["sha256"])
            with Image.open(image) as pixels:
                if list(pixels.size) != output["dimensions"] or pixels.convert("RGBA").getbbox() is None:
                    raise ValueError(f"Invalid launch image {output['path']}.")
            checked += 1

    storyboard = ElementTree.parse(asset_file("ios/Runner/Base.lproj/LaunchScreen.storyboard"))
    launch = storyboard.find("./resources/image[@name='LaunchImage']")
    if launch is None or [launch.get(key) for key in ("width", "height")] != ["88", "88"]:
        raise ValueError("Unexpected native launch image size.")
    print(f"Verified {len(records)} provenance entries and {checked} pinned asset file digests.")


if __name__ == "__main__":
    main()

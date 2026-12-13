"""Cuts each game illustration's subject out of its flat background.

The Flat Candy art sits on one flat colour, so a flood fill from the edges
removes the background and keeps the subject (and its small sparkles) with
soft edges. Output: assets/art/subjects/<name>.webp at 384 px with alpha.
Run after import_art.py:
    python -X utf8 tools/asset_pipeline/cut_subjects.py build/codex-art/flat
"""
import hashlib
import json
import pathlib
import sys

from PIL import Image, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[2]
BASE = pathlib.Path(sys.argv[1])
OUT = ROOT / "assets/art/subjects"
OUT.mkdir(parents=True, exist_ok=True)
SENTINEL = (255, 0, 254)

jobs = [(png, png.stem) for png in sorted((BASE / "games").glob("*.png"))]
jobs += [(png, f"skill_{png.stem}") for png in sorted((BASE / "skills").glob("*.png"))]
for png, stem in jobs:
    rgb = Image.open(png).convert("RGB").resize((512, 512), Image.LANCZOS)
    filled = rgb.copy()
    w, h = filled.size
    for x in range(0, w, 16):
        for y in (0, h - 1):
            if filled.getpixel((x, y)) != SENTINEL:
                ImageDraw.floodfill(filled, (x, y), SENTINEL, thresh=46)
    for y in range(0, h, 16):
        for x in (0, w - 1):
            if filled.getpixel((x, y)) != SENTINEL:
                ImageDraw.floodfill(filled, (x, y), SENTINEL, thresh=46)
    mask = Image.new("L", (w, h), 255)
    mask.putdata([0 if p == SENTINEL else 255 for p in filled.getdata()])
    # Soften the cut so edges do not look jagged.
    mask = mask.filter(ImageFilter.GaussianBlur(1.2))
    rgba = rgb.convert("RGBA")
    rgba.putalpha(mask)
    rgba = rgba.resize((384, 384), Image.LANCZOS)
    rgba.save(OUT / f"{stem}.webp", "WEBP", quality=88, method=6)

manifest = ROOT / "assets/manifest.json"
data = json.loads(manifest.read_text(encoding="utf-8"))
items = data["assets"] if isinstance(data, dict) and "assets" in data else data
items[:] = [a for a in items if not a["id"].startswith("art.subject.")]
for webp in sorted(OUT.glob("*.webp")):
    items.append({
        "id": f"art.subject.{webp.stem}",
        "path": webp.relative_to(ROOT).as_posix(),
        "sha256": hashlib.sha256(webp.read_bytes()).hexdigest(),
        "author": "Generated for Cognivia with OpenAI image generation through Codex CLI 0.177.3",
        "source": f"Background removed from art.{'skill.' + webp.stem[6:] if webp.stem.startswith('skill_') else 'game.' + webp.stem} by tools/asset_pipeline/cut_subjects.py",
        "license": "Project-owned generated output (OpenAI terms assign output rights to the user)",
        "provenance": "Derived from the AI-generated game illustration, no third-party input images",
        "review": "Pending owner art review and legal sign-off before release",
        "usedBy": ["app"],
    })
manifest.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print(len(list(OUT.glob('*.webp'))), "subjects")

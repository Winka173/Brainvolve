"""Imports generated Flat Candy art into assets/art and records provenance.

Usage: python -X utf8 tools/asset_pipeline/import_art.py <source_dir>
<source_dir> holds skills/*.png and games/*.png at 1024 px. Each image is
downscaled to 384 px WebP, the manifest's art.* entries are rebuilt, and the
set of illustrated games in game_thumbnail.dart is regenerated.
"""
import hashlib
import json
import pathlib
import re
import sys

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCE = pathlib.Path(sys.argv[1])

for folder in ("skills", "games"):
    dest = ROOT / "assets/art" / folder
    dest.mkdir(parents=True, exist_ok=True)
    for png in sorted((SOURCE / folder).glob("*.png")):
        out = dest / f"{png.stem}.webp"
        Image.open(png).convert("RGB").resize((384, 384), Image.LANCZOS).save(
            out, "WEBP", quality=86, method=6)

manifest = ROOT / "assets/manifest.json"
data = json.loads(manifest.read_text(encoding="utf-8"))
items = data["assets"] if isinstance(data, dict) and "assets" in data else data
items[:] = [a for a in items if not a["id"].startswith("art.")]
for folder, kind in (("skills", "skill"), ("games", "game")):
    for webp in sorted((ROOT / "assets/art" / folder).glob("*.webp")):
        items.append({
            "id": f"art.{kind}.{webp.stem}",
            "path": webp.relative_to(ROOT).as_posix(),
            "sha256": hashlib.sha256(webp.read_bytes()).hexdigest(),
            "author": "Generated for Cognivia with OpenAI image generation through Codex CLI 0.177.3",
            "source": "Codex CLI image generation, 'Flat Candy' style; prompts in docs/redesign/ART_PROMPTS.md; downscaled to 384 px WebP",
            "license": "Project-owned generated output (OpenAI terms assign output rights to the user)",
            "provenance": "AI-generated illustration, no third-party input images",
            "review": "Pending owner art review and legal sign-off before release",
            "usedBy": ["app"],
        })
manifest.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

games = sorted(p.stem for p in (ROOT / "assets/art/games").glob("*.webp"))
thumb = ROOT / "lib/core/design/game_thumbnail.dart"
text = thumb.read_text(encoding="utf-8")
text = re.sub(
    r"static const illustrated = \{.*?\};",
    "static const illustrated = {\n" + "".join(f"    '{g}',\n" for g in games) + "  };",
    text,
    flags=re.S,
)
thumb.write_text(text, encoding="utf-8")
print(f"{len(games)} game images, manifest updated")

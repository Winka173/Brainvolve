"""Render original Cognivia launcher marks for the generated app runners."""

import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SIZE = 1024
GREEN = "#235844"
MINT = "#a9d8c5"
PAPER = "#f8f7f2"


def mark(*, rounded: bool) -> Image.Image:
    canvas = Image.new("RGBA" if rounded else "RGB", (SIZE, SIZE), GREEN)
    draw = ImageDraw.Draw(canvas)
    if rounded:
        canvas.paste((0, 0, 0, 0), (0, 0, SIZE, SIZE))
        draw.rounded_rectangle((14, 14, SIZE - 15, SIZE - 15), radius=232, fill=GREEN)

    for x, y, radius, color in [
        (476, 553, 239, PAPER),
        (703, 318, 91, MINT),
        (755, 663, 53, MINT),
    ]:
        step = radius * 0.27
        draw.polygon(
            [
                (x, y - radius), (x + step, y - step),
                (x + radius, y), (x + step, y + step),
                (x, y + radius), (x - step, y + step),
                (x - radius, y), (x - step, y - step),
            ],
            fill=color,
        )
    return canvas


def render(path: Path, size: int, *, rounded: bool) -> None:
    mark(rounded=rounded).resize((size, size), Image.Resampling.LANCZOS).save(path)


def main() -> None:
    android = ROOT / "android/app/src/main/res"
    for density, size in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)]:
        render(android / f"mipmap-{density}/ic_launcher.png", size, rounded=True)

    ios = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    metadata = json.loads((ios / "Contents.json").read_text(encoding="utf-8"))
    for entry in metadata["images"]:
        size = round(float(entry["size"].split("x")[0]) * int(entry["scale"][0]))
        render(ios / entry["filename"], size, rounded=False)

    splash = ios.parent / "LaunchImage.imageset"
    launch_assets = json.loads((splash / "Contents.json").read_text(encoding="utf-8"))
    for entry in launch_assets["images"]:
        render(splash / entry["filename"], 88 * int(entry["scale"][0]), rounded=True)

    for size in (192, 512):
        render(ROOT / f"web/icons/Icon-{size}.png", size, rounded=True)
        render(ROOT / f"web/icons/Icon-maskable-{size}.png", size, rounded=False)
    render(ROOT / "web/favicon.png", 32, rounded=True)
    mark(rounded=True).save(
        ROOT / "windows/runner/resources/app_icon.ico",
        sizes=[(size, size) for size in (16, 24, 32, 48, 64, 128, 256)],
    )


if __name__ == "__main__":
    main()

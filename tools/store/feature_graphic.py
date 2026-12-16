"""Builds the 1024x500 Google Play feature graphic from bundled art."""
import pathlib

from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parents[2]
W, H = 1024, 500
img = Image.new("RGB", (W, H))
draw = ImageDraw.Draw(img)
# Brand gradient: indigo to violet to pink.
stops = [(0x43, 0x38, 0xCA), (0x7C, 0x3A, 0xED), (0xBE, 0x18, 0x5D)]
for x in range(W):
    t = x / (W - 1)
    a, b, k = (stops[0], stops[1], t * 2) if t < .5 else (stops[1], stops[2], (t - .5) * 2)
    draw.line([(x, 0), (x, H)], fill=tuple(round(a[i] + (b[i] - a[i]) * k) for i in range(3)))

def font(weight, size):
    for name in (f"BeVietnamPro-{weight}.ttf", "BeVietnamPro-Bold.ttf"):
        path = ROOT / "assets/fonts" / name
        if path.exists():
            return ImageFont.truetype(str(path), size)
    return ImageFont.load_default()

draw.text((56, 150), "Brainvolve", font=font("ExtraBold", 84), fill="white")
draw.text((60, 260), "185 brain games · 25 free", font=font("SemiBold", 34), fill="white")
draw.text((60, 312), "Offline · No ads · No account", font=font("Medium", 28), fill=(224, 231, 255))

games = ["memory", "logic", "water", "matrix", "words", "rotation"]
size, gap = 136, 16
for i, name in enumerate(games):
    tile = Image.open(ROOT / f"assets/art/games/{name}.webp").convert("RGBA").resize((size, size))
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size, size), radius=30, fill=255)
    x = 540 + (i % 3) * (size + gap)
    y = 90 + (i // 3) * (size + gap) + (24 if i % 2 else 0)
    img.paste(tile, (x, y), mask)

out = ROOT / "docs/store/feature-graphic.png"
img.save(out)
print(out)

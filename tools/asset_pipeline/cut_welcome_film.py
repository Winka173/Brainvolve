"""Cuts the moving parts of the welcome film from the app's own flat art.

The logo (`options4/logo-1-fg.png`) becomes an empty head and loose blocks;
small flat pictures (blocks, flames, stars) are redrawn larger by snapping an
enlarged copy to the picture's own colours, which keeps flat edges sharp.

    python tools/asset_pipeline/cut_welcome_film.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ART = Path(__file__).resolve().parents[2] / "assets/art/brand"
OUT = ART / "welcome/film"

CELLS = [(c, r) for r in (358, 474, 590) for c in (360, 476, 592)]
WELL, LINE = (232, 214, 160, 255), (31, 26, 77, 255)


def load(name):
    return Image.open(ART / f"{name}.png").convert("RGBA")


def colours_of(im, most):
    """The flat colours of a picture, the commonest first."""
    a = np.asarray(im).reshape(-1, 4)
    solid = a[a[:, 3] == 255][:, :3]
    q = (solid // 6).astype(np.int32)
    keys, inverse, counts = np.unique(q, axis=0, return_inverse=True, return_counts=True)
    inverse = inverse.reshape(-1)
    palette = []
    for k in np.argsort(-counts):
        mean = solid[inverse == k].mean(axis=0)
        if counts[k] < len(solid) * 0.004:
            break
        if all(np.abs(mean - p).sum() > 40 for p in palette):
            palette.append(mean)
        if len(palette) == most:
            break
    return palette


def crisp(im, scale, colours=10, cut=False, palette=None):
    """Enlarges flat art: every pixel takes one of the picture's own colours.

    With [cut], what lies outside the outline goes.
    """
    if palette is None:
        palette = colours_of(im, colours)
    palette = np.array(palette, float)
    big = im.convert("RGBa").resize(
        (im.width * scale * 3, im.height * scale * 3), Image.BICUBIC
    ).convert("RGBA")
    b = np.asarray(big).astype(np.float32)
    out = np.zeros(b.shape, np.uint8)
    for y in range(b.shape[0]):
        row = b[y]
        near = np.abs(row[:, None, :3] - palette[None]).sum(axis=2).argmin(axis=1)
        out[y, :, :3] = palette[near]
        out[y, :, 3] = np.where(row[:, 3] >= 128, 255, 0)
    flat = Image.fromarray(out).copy()
    if cut:
        w, h = flat.width - 1, flat.height - 1
        for corner in ((0, 0), (w, 0), (0, h), (w, h)):
            if flat.getpixel(corner)[3]:
                ImageDraw.floodfill(flat, corner, (0, 0, 0, 0))
    return flat.convert("RGBa").resize(
        (im.width * scale, im.height * scale), Image.BOX
    ).convert("RGBA")


def save(im, name, size=None):
    if size:
        im = im.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
    im.save(OUT / f"{name}.webp", lossless=True, method=6)
    print(name, im.size)


def parts(im, least=60):
    """Bounding boxes of the separate pieces of a transparent picture."""
    solid = np.asarray(im)[:, :, 3] > 40
    seen = np.zeros(solid.shape, bool)
    boxes = []
    for y, x in zip(*np.nonzero(solid)):
        if seen[y, x]:
            continue
        todo, box, n = [(y, x)], [x, y, x, y], 0
        seen[y, x] = True
        while todo:
            v, u = todo.pop()
            n += 1
            box = [min(box[0], u), min(box[1], v), max(box[2], u), max(box[3], v)]
            for q, p in ((v + 1, u), (v - 1, u), (v, u + 1), (v, u - 1)):
                if 0 <= q < solid.shape[0] and 0 <= p < solid.shape[1]:
                    if solid[q, p] and not seen[q, p]:
                        seen[q, p] = True
                        todo.append((q, p))
        if n >= least:
            boxes.append((box[0] - 2, box[1] - 2, box[2] + 3, box[3] + 3))
    return sorted(boxes)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    logo = load("options4/logo-1-fg")
    for name, (x, y) in {
        "block-blue": CELLS[0],
        "block-yellow": CELLS[1],
        "block-orange": CELLS[3],
        "block-violet": CELLS[4],
    }.items():
        three = [logo.getpixel(q)[:3] for q in ((x, y), (x, y - 47), (690, 500))]
        block = logo.crop((x - 55, y - 55, x + 55, y + 55))
        save(crisp(block, 3, cut=True, palette=three), name)
    spark = logo.crop((713, 200, 781, 272))
    spark.paste((0, 0, 0, 0), (0, 52, 16, 72))
    save(crisp(spark, 3), "spark")

    # The head without its blocks: cover the blocks, close the outline behind
    # the loose one, and put the picture's own empty place under every block.
    s = 4
    big = logo.resize((1024 * s, 1024 * s), Image.LANCZOS)
    d = ImageDraw.Draw(big)
    cream = logo.getpixel((690, 500))
    for x, y in CELLS:
        d.rounded_rectangle(
            [(x - 54) * s, (y - 54) * s, (x + 54) * s, (y + 54) * s], 20 * s, fill=cream
        )
    # Away with the spark and the loose block.
    d.rectangle([v * s for v in (706, 190, 800, 276)], fill=(0, 0, 0, 0))
    hole = [(596, 226), (640, 226), (735, 262), (735, 330), (712, 372), (596, 372)]
    # Outline points on both sides of the gap, read from the picture.
    a = np.asarray(logo)
    dark = (a[:, :, 3] > 200) & (np.abs(a[:, :, :3].astype(int) - LINE[:3]).sum(axis=2) < 60)
    pts = []
    for angle in np.radians(np.concatenate([np.arange(-88, -68, 1.0), np.arange(-26, -14, 1.0)])):
        hit = [
            r
            for r in range(230, 330)
            if dark[int(round(470 + r * np.sin(angle))), int(round(490 + r * np.cos(angle)))]
        ]
        if hit:
            pts.append((angle, (hit[0] + hit[-1]) / 2))
    pts = np.array(pts)
    curve = np.polynomial.Polynomial.fit(pts[:, 0], pts[:, 1], 4)
    line = [
        (490 + curve(t) * np.cos(t), 470 + curve(t) * np.sin(t))
        for t in np.radians(np.arange(-70, -23.5, 0.25))
    ]
    d.polygon([(x * s, y * s) for x, y in hole], fill=(0, 0, 0, 0))
    inside = [p for p in line if p[0] > 594] + [(712, 372), (596, 372)]
    d.polygon([(x * s, y * s) for x, y in inside], fill=cream)
    for x, y in line:
        r = 9.0
        d.ellipse([(x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s], fill=LINE)
    for x, y in CELLS:
        d.rounded_rectangle(
            [(x - 45) * s, (y - 45) * s, (x + 45) * s, (y + 45) * s], 13 * s, fill=WELL
        )
    save(big.crop((180 * s, 180 * s, 844 * s, 844 * s)), "head", (900, 900))

    for name in ("cold", "warm", "hot"):
        flame = load(f"streak/{name}")
        save(crisp(flame, 3), f"flame-{name}")
    steps = load("welcome/levelup")
    boxes = parts(steps)
    print("levelup parts", boxes)
    star = min(boxes, key=lambda b: abs((b[2] - b[0]) - 110) + abs(b[0] - 440))
    save(crisp(steps.crop(star), 2), "star")


main()

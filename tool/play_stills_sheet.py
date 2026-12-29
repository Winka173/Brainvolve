"""Contact sheet of play_stills_test.dart: one row per game, light and dark.

python tool/play_stills_sheet.py <stills dir> <sheet.jpg> PAT02,PAT03 [width] [play,right,wrong]
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

src, out, ids = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3].split(',')
w = int(sys.argv[4]) if len(sys.argv) > 4 else 250
states = sys.argv[5].split(',') if len(sys.argv) > 5 else ['play', 'right', 'wrong']
font = ImageFont.truetype(
    str(Path(__file__).parents[1] / 'assets/fonts/Nunito-Variable.ttf'), 22)
font.set_variation_by_axes([800])
shots = [(m, s) for m in ('light', 'dark') for s in states]
one = Image.open(src / f'{ids[0]}-light-{states[0]}.png')
h = one.height * w // one.width
cols = 2 if len(ids) > 3 else 1
rows = -(-len(ids) // cols)
gap, head = 10, 34
im = Image.new('RGB', (cols * (len(shots) * (w + gap) + 20) + 10, rows * (h + head + 14) + 10), '#dcdad4')
d = ImageDraw.Draw(im)
for i, game in enumerate(ids):
    x0 = 10 + (i % cols) * (len(shots) * (w + gap) + 20)
    y0 = 10 + (i // cols) * (h + head + 14)
    d.text((x0, y0), game, '#17181c', font)
    for c, (mode, state) in enumerate(shots):
        path = src / f'{game}-{mode}-{state}.png'
        if path.exists():
            shot = Image.open(path).convert('RGB').resize((w, h), Image.LANCZOS)
            im.paste(shot, (x0 + c * (w + gap), y0 + head))
im.save(out, quality=86)

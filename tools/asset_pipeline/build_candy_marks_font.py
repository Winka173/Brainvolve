"""Builds assets/fonts/CandyMarks.ttf: chunky rounded tick and cross glyphs
for right/wrong marks (original work, CC0). Run with fontTools installed:

    python -X utf8 tools/asset_pipeline/build_candy_marks_font.py

Glyphs (Private Use Area): U+E000 tick, U+E001 cross.
"""
import math

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

EM = 1000


def capsule(pen, a, b, w, steps=10):
    """A stadium (thick line with round ends) from a to b, clockwise."""
    (x0, y0), (x1, y1) = a, b
    ang = math.atan2(y1 - y0, x1 - x0)
    r = w / 2
    pts = []
    # Round cap around b, then round cap around a.
    for i in range(steps + 1):
        t = ang - math.pi / 2 + math.pi * i / steps
        pts.append((x1 + r * math.cos(t), y1 + r * math.sin(t)))
    for i in range(steps + 1):
        t = ang + math.pi / 2 + math.pi * i / steps
        pts.append((x0 + r * math.cos(t), y0 + r * math.sin(t)))
    pts = [(round(x), round(y)) for x, y in pts]
    # TrueType outer contours run clockwise (y up): reverse if needed.
    area = sum(
        pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1]
        for i in range(len(pts))
    )
    if area > 0:
        pts.reverse()
    pen.moveTo(pts[0])
    for p in pts[1:]:
        pen.lineTo(p)
    pen.closePath()


def glyph(segments, width):
    pen = TTGlyphPen(None)
    for a, b in segments:
        capsule(pen, a, b, width)
    return pen.glyph()


# Coordinates in font units, y up, inside a 0..1000 square.
tick = glyph([((190, 470), (410, 250)), ((410, 250), (820, 700))], 190)
cross = glyph([((250, 250), (750, 750)), ((750, 250), (250, 750))], 190)
empty = TTGlyphPen(None).glyph()

fb = FontBuilder(EM, isTTF=True)
order = ['.notdef', 'tick', 'cross']
fb.setupGlyphOrder(order)
fb.setupCharacterMap({0xE000: 'tick', 0xE001: 'cross'})
fb.setupGlyf({'.notdef': empty, 'tick': tick, 'cross': cross})
fb.setupHorizontalMetrics({name: (EM, 0) for name in order})
fb.setupHorizontalHeader(ascent=EM, descent=0)
fb.setupNameTable({'familyName': 'CandyMarks', 'styleName': 'Regular'})
fb.setupOS2(sTypoAscender=EM, sTypoDescender=0, usWinAscent=EM, usWinDescent=0)
fb.setupPost()
fb.save('assets/fonts/CandyMarks.ttf')
print('wrote assets/fonts/CandyMarks.ttf')

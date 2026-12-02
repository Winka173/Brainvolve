"""Generate the Set Theory fallback font from the pinned Noto Sans Math release."""

import argparse
from hashlib import sha256
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[2]
ARCHIVE_SHA256 = "ac351837b41f8a897f020b97fb0f075ad574c1e9669fb5839ada1f92fd748356"
FONT_ENTRY = "NotoSansMath/googlefonts/ttf/NotoSansMath-Regular.ttf"
SYMBOLS = (0x2205, 0x2212, 0x2229, 0x222A, 0x25B3)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path, help="Upstream NotoSansMath-v3.000.zip")
    args = parser.parse_args()
    raw = args.archive.read_bytes()
    if sha256(raw).hexdigest() != ARCHIVE_SHA256:
        raise ValueError("Unexpected Noto Sans Math release archive.")
    with ZipFile(BytesIO(raw)) as archive:
        ttf = archive.read(FONT_ENTRY)
        license_text = archive.read("OFL.txt")
    options = subset.Options()
    options.name_IDs = ["*"]
    options.drop_tables += ["MATH", "STAT"]
    with TTFont(BytesIO(ttf), recalcTimestamp=False) as font:
        if not set(SYMBOLS) <= font.getBestCmap().keys():
            raise ValueError("Upstream font is missing a required symbol.")
        selection = subset.Subsetter(options=options)
        selection.populate(unicodes=SYMBOLS)
        selection.subset(font)
        family = "Brainvolve Math Symbols"
        names = {
            1: family,
            2: "Regular",
            3: f"{family} 1.0",
            4: f"{family} Regular",
            6: "BrainvolveMathSymbols-Regular",
            16: family,
            17: "Regular",
        }
        for record in font["name"].names:
            if record.nameID in names:
                record.string = names[record.nameID]
        destination = ROOT / "assets" / "fonts"
        font.save(destination / "BrainvolveMathSymbols-Regular.ttf")
        (destination / "OFL-NotoSansMath.txt").write_bytes(license_text)


if __name__ == "__main__":
    main()

"""Spot-check content: lines in the wrong script or with English left in.

Usage: python -X utf8 tools/content/review.py [--fix]
For non-Latin languages a line is suspicious when most of its letters are
ASCII; for Latin-script languages (other than English) when it contains
several very common English words. --fix drops suspicious lines from the
per-language files (not from detective.txt, whose first column is English).
"""
import pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
NON_LATIN = {"ru", "uk", "th", "ja", "ko", "zh", "ar", "ur", "hi", "bn"}
ENGLISH = set("the and with what is are was were this that from have does which when where who".split())
SKIP = {"valid.txt", "detective.txt"}


def suspicious(code, line):
    letters = [c for c in line if c.isalpha()]
    if not letters:
        return False
    if code in NON_LATIN:
        ascii_share = sum(c.isascii() for c in letters) / len(letters)
        return ascii_share > 0.5
    if code == "en":
        return False
    words = re.findall(r"[a-z]+", line.lower())
    return sum(w in ENGLISH for w in words) >= 3


def main(fix):
    total = 0
    for folder in sorted((ROOT / "content").iterdir()):
        code = folder.name
        for path in sorted(folder.glob("*.txt")):
            if path.name in SKIP:
                continue
            lines = path.read_text(encoding="utf-8").split("\n")
            bad = [l for l in lines if l.strip() and not l.startswith("@") and suspicious(code, l)]
            if bad:
                total += len(bad)
                print(f"{code}/{path.name}: {len(bad)}  e.g. {bad[0][:90]}")
                if fix and path.stem not in ("groups", "stories"):
                    keep = [l for l in lines if l not in bad]
                    path.write_text("\n".join(keep), encoding="utf-8")
    print("suspicious lines:", total)


if __name__ == "__main__":
    main("--fix" in sys.argv)

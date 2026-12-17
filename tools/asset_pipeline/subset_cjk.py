"""Subset Noto Sans JP, KR and TC to the characters the app shows.

Usage: python -X utf8 tools/asset_pipeline/subset_cjk.py <folder with full fonts>
Keeps every character of the ja/ko/zh interface strings and game content
(not valid.txt, which is only used to check typed words) plus ASCII, and
writes assets/fonts/NotoSans{JP,KR,TC}-Subset.ttf.
"""
import json, pathlib, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
FONTS = {"JP": (["ja"], ["ja"]), "KR": (["ko"], ["ko"]), "TC": (["zh", "zh_Hant"], ["zh"])}


def characters(arbs, contents):
    text = "".join(chr(c) for c in range(0x20, 0x7F))
    for arb in arbs:
        path = ROOT / "lib/l10n" / f"app_{arb}.arb"
        text += "".join(v for k, v in json.loads(path.read_text(encoding="utf-8")).items()
                        if not k.startswith("@") and isinstance(v, str))
    for code in contents:
        for path in (ROOT / "content" / code).glob("*.txt"):
            if path.name != "valid.txt":
                text += path.read_text(encoding="utf-8")
    return "".join(sorted(set(text) - set("\n\r\t")))


def main(folder):
    folder = pathlib.Path(folder)
    for tag, (arbs, contents) in FONTS.items():
        chars = characters(arbs, contents)
        listing = folder / f"chars_{tag}.txt"
        listing.write_text(chars, encoding="utf-8")
        out = ROOT / "assets/fonts" / f"NotoSans{tag}-Subset.ttf"
        subprocess.run([sys.executable, "-m", "fontTools.subset", str(folder / f"NotoSans{tag}.ttf"),
                        f"--text-file={listing}", f"--output-file={out}", "--layout-features=*"],
                       check=True)
        print(tag, len(chars), "chars ->", out.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main(sys.argv[1])

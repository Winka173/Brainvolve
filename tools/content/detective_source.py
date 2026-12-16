"""List the English texts of Detective Logic, one per line, for translation.

Usage: python -X utf8 tools/content/detective_source.py
Writes build/content-jobs/detective_en.txt.
"""
import pathlib, re

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCE = ROOT / "lib/games/logic/detective_logic_content.dart"
STRING = re.compile(r"'((?:[^'\\]|\\.)*)'")
FIELD = re.compile(r"\ben:\s*((?:'(?:[^'\\]|\\.)*'\s*)+),")


def english_texts():
    text = SOURCE.read_text(encoding="utf-8")
    items = []
    for match in FIELD.finditer(text):
        value = "".join(STRING.findall(match.group(1))).replace("\\'", "'")
        if value not in items:
            items.append(value)
    return items


if __name__ == "__main__":
    items = english_texts()
    out = ROOT / "build/content-jobs/detective_en.txt"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text("\n".join(items) + "\n", encoding="utf-8")
    print(len(items))

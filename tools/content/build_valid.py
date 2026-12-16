"""Build content/<code>/valid.txt from FrequencyWords 2018 lists.

FrequencyWords (https://github.com/hermitdave/FrequencyWords) is MIT for
code and CC BY-SA 4.0 for its word lists, built from OpenSubtitles 2018.
The derived valid.txt files stay CC BY-SA 4.0 and are only used to accept
words players type; puzzles and answers come from authored words.txt.

Japanese also takes the common hiragana readings of JMdict (EDRDG,
CC BY-SA 4.0) from jmdict-simplified 3.6.2+20261208010459
(jmdict-eng-common), saved as ja_jmdict_kana.txt, one reading per line.

Usage: python -X utf8 tools/content/build_valid.py build/freq
(the folder holds <source>_50k.txt files).
"""
import pathlib, sys, unicodedata

ROOT = pathlib.Path(__file__).resolve().parents[2]
SOURCES = {
    "en": "en", "vi": "vi", "es": "es", "pt": "pt_br", "fr": "fr", "de": "de",
    "it": "it", "nl": "nl", "ru": "ru", "uk": "uk", "pl": "pl", "tr": "tr",
    "id": "id", "ms": "ms", "fil": "tl", "th": "th", "ja": "ja", "ko": "ko",
    "zh": "zh_tw", "ar": "ar", "ur": "ur", "hi": "hi", "bn": "bn",
}
LIMIT = 20000


def block(ch):
    o = ord(ch)
    if 0x3041 <= o <= 0x309F:
        return "hiragana"
    if 0xAC00 <= o <= 0xD7A3:
        return "hangul"
    if 0x4E00 <= o <= 0x9FFF or 0x3400 <= o <= 0x4DBF:
        return "hanzi"
    if 0x0E00 <= o <= 0x0E7F:
        return "thai"
    if 0x0600 <= o <= 0x06FF or 0x0750 <= o <= 0x077F:
        return "arabic"
    if 0x0900 <= o <= 0x097F:
        return "devanagari"
    if 0x0980 <= o <= 0x09FF:
        return "bengali"
    if 0x0400 <= o <= 0x04FF:
        return "cyrillic"
    name = unicodedata.name(ch, "")
    if "LATIN" in name or "COMBINING" in name:
        return "latin"
    return "other"


SCRIPT = {
    "ja": "hiragana", "ko": "hangul", "zh": "hanzi", "th": "thai", "ar": "arabic",
    "ur": "arabic", "hi": "devanagari", "bn": "bengali", "ru": "cyrillic", "uk": "cyrillic",
}


def letters_only(word):
    return all(unicodedata.category(c)[0] in "LM" for c in word)


def repeats(word):
    return any(word[i] == word[i + 1] == word[i + 2] for i in range(len(word) - 2))


def keep(code, word):
    if not letters_only(word) or repeats(word):
        return False
    if code == "ja" and word[0] in "ぁぃぅぇぉっゃゅょゎんー":
        return False
    script = SCRIPT.get(code, "latin")
    if any(block(c) != script for c in word if unicodedata.category(c)[0] == "L"):
        return False
    size = len([c for c in word if unicodedata.category(c)[0] == "L"])
    lo = 1 if script in ("hanzi",) else 2
    return lo <= size <= 8 and not (script == "hanzi" and size < 2)


def main(folder):
    folder = pathlib.Path(folder)
    for code, source in SOURCES.items():
        path = folder / f"{source}_50k.txt"
        if not path.exists():
            print("missing", path)
            continue
        words, seen = [], set()
        for line in path.read_text(encoding="utf-8").splitlines():
            parts = line.rsplit(" ", 1)
            if len(parts) != 2:
                continue
            word = unicodedata.normalize("NFC", parts[0].strip())
            if SCRIPT.get(code, "latin") in ("latin", "cyrillic"):
                word = word.lower()
            if word in seen or not keep(code, word):
                continue
            seen.add(word)
            words.append(word)
            if len(words) == LIMIT:
                break
        extra = folder / "ja_jmdict_kana.txt"
        if code == "ja" and extra.exists():
            for word in extra.read_text(encoding="utf-8").split():
                if word not in seen and keep(code, word):
                    seen.add(word)
                    words.append(word)
        out = ROOT / "content" / code / "valid.txt"
        out.parent.mkdir(parents=True, exist_ok=True)
        lines, row = [], []
        for w in sorted(words):
            row.append(w)
            if len(row) == 20:
                lines.append(" ".join(row))
                row = []
        if row:
            lines.append(" ".join(row))
        out.write_text("\n".join(lines) + "\n", encoding="utf-8")
        print(f"{code}: {len(words)}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "build/freq")

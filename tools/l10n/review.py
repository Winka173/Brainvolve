"""Review interface translations: strings left in English, English words
inside non-Latin locales, and translations much longer than English.

Usage: python -X utf8 tools/l10n/review.py [locale ...]
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
NON_LATIN = {"ru", "uk", "th", "ja", "ko", "zh", "zh_Hant", "ar", "ur", "hi", "bn"}
KEEP = re.compile(r"^[\W\d_]*$|Brainvolve|Cognivia|^[A-Z0-9 .:/%+-]{1,6}$")


def load(locale):
    data = json.loads((ROOT / "lib/l10n" / f"app_{locale}.arb").read_text(encoding="utf-8"))
    return {k: v for k, v in data.items() if not k.startswith("@") and isinstance(v, str)}


def strip(text):
    """Text without placeholders or ICU keywords and branch keys."""
    text = re.sub(r"\{\w+, (plural|select),", "{", text)
    text = re.sub(r"(=\d+|\w+)\{", "{", text)
    text = re.sub(r"\{\w+\}", "", text)
    return re.sub(r"[{}]", " ", text)


def main(locales):
    en = load("en")
    for locale in locales:
        tr = load(locale)
        same = [k for k, v in tr.items()
                if v == en.get(k) and len(re.findall(r"[A-Za-z]{3,}", strip(en[k]))) >= 2
                and not KEEP.search(en[k])]
        latin = []
        if locale in NON_LATIN:
            for k, v in tr.items():
                words = re.findall(r"[A-Za-z]{4,}", strip(v))
                if len(words) >= 3 and not KEEP.search(v):
                    latin.append(k)
        long = [k for k, v in tr.items() if len(en.get(k, "")) >= 12 and len(strip(v)) > 2.2 * len(strip(en[k]))]
        seen, clash = {}, []
        for k, v in tr.items():
            if k in en and "{" not in v:
                other = seen.setdefault((k[:9], v), k)
                if other != k and en[other] != en[k]:
                    clash.append((other, k))
        print(f"{locale}: identical labels for different strings {len(clash)} {clash[:2]}")
        print(f"{locale}: same-as-English {len(same)} {same[:4]} | English words {len(latin)} {latin[:3]} | over 2.2x {len(long)}")


if __name__ == "__main__":
    langs = sys.argv[1:] or sorted(p.stem[4:] for p in (ROOT / "lib/l10n").glob("app_*.arb") if p.stem != "app_en")
    main(langs)

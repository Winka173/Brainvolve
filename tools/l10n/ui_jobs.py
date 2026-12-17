"""Translate missing interface strings with Codex, then merge them into ARBs.

Usage:
  python -X utf8 tools/l10n/ui_jobs.py make <locale> [<locale> ...]
  python -X utf8 tools/l10n/ui_jobs.py merge <locale> [<locale> ...]
`make` writes build/l10n-jobs/<locale>/<n>/{prompt.txt,source.json} for keys
missing from lib/l10n/app_<locale>.arb (and earlier partial work in
tools/l10n/out/). Run the jobs with tools/content/run_jobs.sh using
build/l10n-jobs. `merge` checks every translated.json with the placeholder,
ICU and protected-text checks of assemble.py and writes the ARB in English
key order; strings that fail stay out (English fallback) and are listed.
"""
import json, pathlib, re, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from assemble import LITERALS, syntax  # noqa: E402
from collections import Counter  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
L10N = ROOT / "lib/l10n"
JOBS = ROOT / "build/l10n-jobs"
CHUNK = 350
NAMES = {
    "tr": "Turkish", "id": "Indonesian", "ms": "Malay (Malaysia)", "fil": "Filipino (Tagalog)",
    "th": "Thai", "ar": "Arabic (Modern Standard)", "ur": "Urdu", "hi": "Hindi", "bn": "Bengali",
    "de": "German", "es": "Spanish", "fr": "French", "it": "Italian", "nl": "Dutch",
    "pl": "Polish", "pt_BR": "Brazilian Portuguese", "ru": "Russian", "uk": "Ukrainian",
    "ja": "Japanese", "ko": "Korean", "zh_Hant": "Traditional Chinese (Taiwan)", "vi": "Vietnamese",
}
PROMPT = """Translate the user interface strings of Brainvolve, an offline brain-training app with 185 mini-games, into {name}.

Read source.json: an object of key -> English text (context.json gives a short note for some keys). Write translated.json: the SAME keys in the SAME order, each value translated.

Rules:
- Natural, concise, friendly app wording a native speaker expects (buttons short, sentences plain). Consistent terms across all strings.
- Keep every placeholder exactly: {{name}} stays {{name}}. ICU messages like {{count, plural, =1{{...}} other{{...}}}} or {{x, select, a{{...}} other{{...}}}}: keep the structure, the variable name, the keywords plural/select/other and every branch key exactly; translate only the text inside branches. Add plural branches your language needs (one, few, many, other) only inside plural messages; never remove "other".
- Keep unchanged: "Brainvolve", "Dot", numbers, URLs, "\\n" line breaks, symbols like × % · /, units such as ms, and emoji.
- Keep the same number of "|" characters as the English text.
- Write valid JSON (UTF-8, escape quotes and backslashes). Do not add or drop keys.
When done, re-read translated.json and fix any key whose placeholders differ from the English.
"""


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def english():
    data = read(L10N / "app_en.arb")
    return {k: v for k, v in data.items() if not k.startswith("@")}, data


def existing(locale):
    path = L10N / f"app_{locale}.arb"
    have = read(path) if path.exists() else {}
    partial = {}
    out = ROOT / "tools/l10n/out"
    for part in sorted(out.glob(f"{locale.replace('_', '-')}.part*.json")):
        partial.update(read(part))
    have = {**partial, **have}
    return {k: v for k, v in have.items() if not k.startswith("@")}


EXTRA_PLURAL = re.compile(r"(?<![A-Za-z])(zero|one|two|few|many)\{")


def without_extra_plurals(text):
    """Drops CLDR plural branches (zero/one/two/few/many) that a language
    such as Arabic needs but English does not, so the structure compares."""
    while (m := EXTRA_PLURAL.search(text)):
        depth, i = 0, m.end() - 1
        while i < len(text):
            depth += {"{": 1, "}": -1}.get(text[i], 0)
            if depth == 0:
                break
            i += 1
        text = text[:m.start()].rstrip() + " " + text[i + 1:].lstrip()
    return text


def ok(source, text):
    try:
        if syntax(source) != syntax(text) and                 syntax(source) != syntax(without_extra_plurals(text)):
            return False
    except ValueError:
        return False
    return Counter(LITERALS.findall(source)) == Counter(LITERALS.findall(text)) and \
        source.count("|") == text.count("|") and bool(text.strip() or not source)


def make(locale):
    messages, raw = english()
    have = existing(locale)
    missing = [k for k in messages if not (k in have and ok(messages[k], have[k]))]
    for n, start in enumerate(range(0, len(missing), CHUNK), 1):
        keys = missing[start:start + CHUNK]
        folder = JOBS / locale / f"{n:02d}"
        folder.mkdir(parents=True, exist_ok=True)
        (folder / "source.json").write_text(
            json.dumps({k: messages[k] for k in keys}, ensure_ascii=False, indent=1), encoding="utf-8")
        notes = {k: raw[f"@{k}"]["description"] for k in keys
                 if isinstance(raw.get(f"@{k}"), dict) and raw[f"@{k}"].get("description")}
        (folder / "context.json").write_text(json.dumps(notes, ensure_ascii=False, indent=1), encoding="utf-8")
        (folder / "prompt.txt").write_text(PROMPT.format(name=NAMES[locale]), encoding="utf-8")
    print(f"{locale}: {len(missing)} strings in {(len(missing) + CHUNK - 1) // CHUNK} jobs")


def merge(locale):
    messages, _ = english()
    have = existing(locale)
    bad = []
    for path in sorted((JOBS / locale).glob("*/translated.json")):
        try:
            data = read(path)
        except ValueError as error:
            bad.append(f"{path.parent.name}: invalid JSON ({error})")
            continue
        for key, text in data.items():
            if key in messages and isinstance(text, str) and ok(messages[key], text):
                have[key] = text
            elif key in messages:
                bad.append(key)
    out = {"@@locale": locale}
    out.update({k: have[k] for k in messages if k in have})
    (L10N / f"app_{locale}.arb").write_text(json.dumps(out, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    if locale in ("pt_BR", "zh_Hant"):
        base = dict(out)
        base["@@locale"] = locale.split("_")[0]
        (L10N / f"app_{base['@@locale']}.arb").write_text(
            json.dumps(base, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    missing = len(messages) - len(out) + 1
    print(f"{locale}: {len(out) - 1} translated, {missing} English fallback, {len(bad)} rejected")
    if bad:
        (JOBS / locale / "rejected.txt").write_text("\n".join(bad) + "\n", encoding="utf-8")


if __name__ == "__main__":
    action, *locales = sys.argv[1:]
    for locale in locales:
        (make if action == "make" else merge)(locale)

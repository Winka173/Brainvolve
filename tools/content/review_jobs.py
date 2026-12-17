"""Second-pass review jobs for generated content and interface strings.

Usage:
  python -X utf8 tools/content/review_jobs.py make <code> ...   # build/review-jobs/<code>/{content,ui}
  python -X utf8 tools/content/review_jobs.py apply <code> ...  # apply fixes that keep the format
Content fixes are lines "<file>\t<exact old line>\t<new line or DELETE>" in
fixes.tsv; interface fixes are {"key": "corrected"} in fixes.json and must
pass the same placeholder/ICU check as the translation merge.
"""
import json, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
JOBS = ROOT / "build/review-jobs"
sys.path.insert(0, str(ROOT / "tools/l10n"))
from ui_jobs import ok  # noqa: E402
sys.path.insert(0, str(ROOT / "tools/content"))
import collect  # noqa: E402


def passes(key, lines, i, new):
    """The edited line (or its Four Groups block) still passes collect.py."""
    log = []
    if key == "groups":
        start = i
        while start > 0 and lines[start - 1].strip():
            start -= 1
        end = i
        while end + 1 < len(lines) and lines[end + 1].strip():
            end += 1
        block = lines[start:i] + [new] + lines[i + 1:end + 1]
        return len(collect.check_groups(chr(10).join(block), log)) == 1
    check = collect.CHECKS.get(key)
    if check is None or key in ("associations", "stories", "sprint", "inferences"):
        return False
    return len(check(new, log)) == 1

FILES = ["groups", "analogies", "categories", "definitions", "gaps", "clues", "grammar",
         "spellings", "synonyms", "antonyms", "associations", "brevity", "sentences"]
UI_PREFIXES = ("nav", "home", "today", "settings", "paywall", "premium", "result", "daily", "streak",
               "achievement", "library", "onboarding", "training", "journey", "insights", "backup",
               "credits", "dot", "skill", "mode", "challenge", "brand", "play", "session", "language")
LOCALE = {"pt": "pt_BR"}

CONTENT_TASK = """You are a native-speaker editor for the language with code {code}. The .txt files in
this folder are word-game content for a brain-training app (formats: Four Groups blocks
"Group: w1, w2, w3, w4" separated by blank lines; choice lines "prompt | answer | d1, d2, d3";
analogies "a : b :: c : ? | answer | d1, d2, d3"; synonyms/antonyms comma lists; associations
"@relation: phrase" then "word | answer"; brevity lines with one *extra word; sentences with " / "
fragments and "||" alternatives).
Find real problems only: wrong answers, a distractor that is also correct, a Four Groups word that
fits another group in the same puzzle or a group that is wrong, misspellings, ungrammatical or
unnatural text, culturally odd or offensive items, English left in.
Write fixes.tsv in this folder, one fix per line: file name, TAB, the exact old line, TAB, the
corrected line in the same format (or DELETE). For Four Groups fix single lines only. Keep words
in each group unique; keep answers and distractors distinct. If nothing needs fixing, write an
empty fixes.tsv. Do not edit the .txt files."""

UI_TASK = """You are a native-speaker localisation reviewer for {locale}. source.json has English
interface strings of a brain-training app; current.json has the current translation. Find strings
that are wrong, mistranslated, unnatural, inconsistent in terms (use one word for "game", "score",
"streak", "premium" throughout) or too long for buttons. Write fixes.json containing only the
corrected strings as {{"key": "new translation"}}. Keep every {{placeholder}} and ICU structure
(plural/select keywords and branch keys) exactly; you may add plural branches the language needs.
Do not change the brand name Brainvolve. If nothing needs fixing write {{}}."""


def make(code):
    src = ROOT / "content" / code
    if src.exists():
        job = JOBS / code / "content"
        job.mkdir(parents=True, exist_ok=True)
        for name in FILES:
            path = src / f"{name}.txt"
            if path.exists():
                (job / f"{name}.txt").write_text(path.read_text(encoding="utf-8"), encoding="utf-8")
        (job / "prompt.txt").write_text(CONTENT_TASK.format(code=code), encoding="utf-8")
    locale = LOCALE.get(code, code)
    arb = ROOT / "lib/l10n" / f"app_{locale}.arb"
    if code not in ("en",) and arb.exists():
        en = json.loads((ROOT / "lib/l10n/app_en.arb").read_text(encoding="utf-8"))
        tr = json.loads(arb.read_text(encoding="utf-8"))
        keys = [k for k in en if not k.startswith("@") and k.lower().startswith(UI_PREFIXES) and k in tr]
        ui = JOBS / code / "ui"
        ui.mkdir(parents=True, exist_ok=True)
        (ui / "source.json").write_text(json.dumps({k: en[k] for k in keys}, ensure_ascii=False, indent=1), encoding="utf-8")
        (ui / "current.json").write_text(json.dumps({k: tr[k] for k in keys}, ensure_ascii=False, indent=1), encoding="utf-8")
        (ui / "prompt.txt").write_text(UI_TASK.format(locale=locale), encoding="utf-8")
        print(code, "content +", len(keys), "ui strings")


def apply(code):
    fixes = JOBS / code / "content" / "fixes.tsv"
    changed = 0
    if fixes.exists():
        for row in fixes.read_text(encoding="utf-8").splitlines():
            parts = row.split("\t")
            if len(parts) != 3:
                continue
            name, old, new = (p.strip() for p in parts)
            path = ROOT / "content" / code / (name if name.endswith(".txt") else f"{name}.txt")
            if not path.exists():
                continue
            lines = path.read_text(encoding="utf-8").split("\n")
            if old not in lines or ("|" in old and new != "DELETE" and old.count("|") != new.count("|")):
                continue
            i = lines.index(old)
            if new != "DELETE" and not passes(path.stem, lines, i, collect.nfc(new)):
                continue
            if new == "DELETE":
                if path.stem == "groups":
                    continue
                del lines[i]
            else:
                lines[i] = new
            path.write_text("\n".join(lines), encoding="utf-8")
            changed += 1
    ui_fixes = JOBS / code / "ui" / "fixes.json"
    ui_changed = 0
    if ui_fixes.exists():
        try:
            data = json.loads(ui_fixes.read_text(encoding="utf-8"))
        except ValueError:
            data = {}
        en = json.loads((ROOT / "lib/l10n/app_en.arb").read_text(encoding="utf-8"))
        arb = ROOT / "lib/l10n" / f"app_{LOCALE.get(code, code)}.arb"
        tr = json.loads(arb.read_text(encoding="utf-8"))
        for k, v in data.items():
            if k in tr and k in en and isinstance(v, str) and ok(en[k], v) and ("Brainvolve" in v) == ("Brainvolve" in en[k]):
                tr[k] = v
                ui_changed += 1
        arb.write_text(json.dumps(tr, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{code}: {changed} content fixes, {ui_changed} interface fixes")


if __name__ == "__main__":
    action, codes = sys.argv[1], sys.argv[2:]
    for c in codes:
        (make if action == "make" else apply)(c)

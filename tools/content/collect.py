"""Collect drafted job files into content/<code>/ and check every line.

Usage: python -X utf8 tools/content/collect.py <code> [<code> ...]
       python -X utf8 tools/content/collect.py --check <code> ...   (no copy)
Bad lines are dropped (and listed); duplicate items are removed. Groups
from groups_1.txt and groups_2.txt are merged into groups.txt.
"""
import pathlib, sys, unicodedata

ROOT = pathlib.Path(__file__).resolve().parents[2]
JOBS = ROOT / "build/content-jobs"
CONTENT = ROOT / "content"
COMBINING = range(0x300, 0x370)
TARGET = {
    "groups": 365, "synonyms": 120, "antonyms": 120, "categories": 100,
    "analogies": 100, "gaps": 100, "definitions": 100, "spellings": 100,
    "grammar": 100, "clues": 100, "sentences": 100, "brevity": 100,
    "sprint": 30, "inferences": 30, "stories": 30, "names": 40, "words": 2500,
}


def nfc(text):
    return unicodedata.normalize("NFC", text.replace("\r\n", "\n"))


def clean_marks(text):
    return not any(ord(c) in COMBINING for c in text)


def lines(text):
    return [l.strip() for l in text.split("\n") if l.strip()]


def three(field):
    items = [x.strip() for x in field.split(",")]
    return items if len(items) == 3 and all(items) else None


PRIOR = set()


def check_choice(text, log, extra=None):
    out, seen = [], set(PRIOR)
    for line in lines(text):
        parts = [p.strip() for p in line.split("|")]
        ok = len(parts) == 3 and all(parts) and three(parts[2]) and clean_marks(line)
        if ok:
            choices = [parts[1], *three(parts[2])]
            ok = len(set(choices)) == 4 and parts[0] not in seen
            if ok and extra:
                ok = extra(parts)
        if ok:
            seen.add(parts[0])
            out.append(line)
        else:
            log.append(line)
    return out


def check_pairs(text, log, low=2, high=3):
    out, seen = [], set(PRIOR)
    for line in lines(text):
        words = [w.strip() for w in line.split(",")]
        if low <= len(words) <= high and all(words) and not (set(words) & seen) \
                and len(set(words)) == len(words) and clean_marks(line):
            seen.update(words)
            out.append(", ".join(words))
        else:
            log.append(line)
    return out


def check_groups(text, log):
    out, names = [], set(PRIOR)
    for block in text.strip().split("\n\n"):
        rows = lines(block)
        words, ok = [], len(rows) == 4
        for row in rows:
            if ":" not in row:
                ok = False
                break
            name, rest = row.split(":", 1)
            items = [w.strip() for w in rest.split(",")]
            ok = ok and len(items) == 4 and all(0 < len(w) <= 14 for w in items) and name.strip()
            words += items
        key = tuple(sorted(r.split(":", 1)[0].strip() for r in rows))
        if ok and len({w.lower() for w in words}) == 16 and key not in names and clean_marks(block):
            names.add(key)
            out.append("\n".join(rows))
        else:
            log.append(rows[0] if rows else block[:40])
    return out


def check_passages(text, log, evidence=False):
    out, seen, block = [], set(PRIOR), []
    passage = None
    def flush():
        if passage and len(block) >= 2:
            out.append(passage)
            out.extend(block)
    for line in lines(text):
        if line.startswith("#"):
            flush()
            passage, block = line, []
            continue
        parts = [p.strip() for p in line.split("|")]
        n = 4 if evidence else 3
        ok = passage and len(parts) == n and all(parts) and three(parts[2]) \
            and parts[0] not in seen and len({parts[1], *three(parts[2])}) == 4
        if ok and evidence:
            ok = parts[3] in passage
        elif ok:
            ok = parts[1].split(" ")[-1].lower() in passage.lower()
        if ok:
            seen.add(parts[0])
            block.append(line)
        else:
            log.append(line)
    flush()
    return out


def check_sentences(text, log):
    out = []
    for line in lines(text):
        orders = [[f.strip() for f in o.split("/")] for o in line.split("||")]
        base = sorted(orders[0])
        ok = 3 <= len(orders[0]) <= 6 and len(set(orders[0])) == len(orders[0]) \
            and all(sorted(o) == base for o in orders) and all(all(o) for o in orders)
        (out if ok and line not in out and line not in PRIOR else log).append(line)
    return out


def check_brevity(text, log):
    out = []
    for line in lines(text):
        words = line.split(" ")
        marked = [w for w in words if w.startswith("*")]
        ok = 4 <= len(words) <= 12 and len(marked) == 1 and len(marked[0]) > 1 and line not in out and line not in PRIOR
        (out if ok else log).append(line)
    return out


def check_stories(text, log):
    out = []
    for block in text.strip().split("\n\n"):
        rows = lines(block)
        paras = [r for r in rows if r.startswith(">")]
        qs = [r for r in rows if r.startswith("?")]
        ok = rows and rows[0].startswith("#") and len(paras) == 3 and len(qs) == 3
        for i, q in enumerate(qs):
            parts = q[1:].split("|")
            ok = ok and len(parts) == 3 and len([a for a in parts[2].split(";") if a.strip()]) >= 3
            ok = ok and i < len(paras) and parts[1].strip().lower() in paras[i].lower()
            story = " ".join(paras).lower()
            ok = ok and not any(a.strip().lower() in story for a in parts[2].split(";") if a.strip())
        (out if ok else log).append("\n".join(rows) if ok else (rows[0] if rows else ""))
    return out


def check_associations(text, log):
    """Keeps one header per relation; words and answers stay unique per
    relation even when several files repeat the same header."""
    sections, order, current, header = {}, [], None, {}
    for line in lines(text):
        if line.startswith("@"):
            current = line.split(":", 1)[0]
            if current not in sections:
                sections[current] = ([], {w.lower() for w in PRIOR}, set())
                header[current] = line
                order.append(current)
            continue
        parts = [p.strip() for p in line.split("|")]
        if current is None or len(parts) != 2 or not all(parts):
            log.append(line)
            continue
        facts, words, answers = sections[current]
        w, a = parts[0].lower(), parts[1].lower()
        if w in words or a in answers or w in answers or a in words:
            log.append(line)
            continue
        words.add(w); answers.add(a); facts.append(line)
    out = []
    for key in order:
        out.append(header[key])
        out.extend(sections[key][0])
    return out


def check_words(text, log):
    seen, out = set(PRIOR), []
    for w in text.split():
        if all(unicodedata.category(c)[0] in "LM" for c in w) and w not in seen:
            seen.add(w); out.append(w)
        else:
            log.append(w)
    return [" ".join(out[i:i + 20]) for i in range(0, len(out), 20)], len(out)


def check_detective(text, log):
    source = (JOBS / "detective_en.txt").read_text(encoding="utf-8").split("\n")
    source = [s for s in source if s]
    found = {}
    for line in text.split("\n"):
        if "\t" in line:
            en, tr = line.split("\t", 1)
            if en.strip() in source and tr.strip():
                found[en.strip()] = tr.strip()
    missing = [s for s in source if s not in found]
    log.extend(missing)
    return [f"{s}\t{found[s]}" for s in source if s in found]


CHECKS = {
    "categories": check_choice, "analogies": check_choice, "gaps": lambda t, l: check_choice(t, l, lambda p: p[0].count("___") == 1),
    "definitions": check_choice, "spellings": check_choice, "grammar": check_choice, "clues": check_choice,
    "synonyms": check_pairs, "antonyms": lambda t, l: check_pairs(t, l, 2, 2),
    "sentences": check_sentences, "brevity": check_brevity, "sprint": check_passages,
    "inferences": lambda t, l: check_passages(t, l, True), "stories": check_stories,
    "associations": check_associations, "detective": check_detective,
}


def prior(code, key):
    """Identifiers already used by the app's English or Vietnamese text."""
    found = set()
    for path in (JOBS / code).glob(f"*/existing_{key}.txt"):
        text = nfc(path.read_text(encoding="utf-8"))
        if key == "words":
            found.update(text.split())
        elif key == "groups":
            for block in text.strip().split(chr(10) * 2):
                rows = lines(block)
                found.add(tuple(sorted(r.split(":", 1)[0].strip() for r in rows)))
        elif key in ("synonyms", "antonyms"):
            for line in lines(text):
                found.update(w.strip() for w in line.split(","))
        elif key in ("sentences", "brevity"):
            found.update(lines(text))
        else:
            found.update(l.split("|")[0].strip() for l in lines(text))
    return found


def collect(code, copy=True):
    src = JOBS / code
    files = {}
    for path in src.glob("*/*.txt"):
        if path.name in ("prompt.txt", "detective_en.txt") or path.name.startswith(("existing_", "dropped_")):
            continue
        key = path.stem.split("_")[0] if path.stem.startswith(("groups", "stories")) else path.stem
        files.setdefault(key, []).append(nfc(path.read_text(encoding="utf-8")))
    report = []
    for key, texts in sorted(files.items()):
        log = []
        PRIOR.clear()
        PRIOR.update(prior(code, key))
        if key == "groups":
            items = check_groups("\n\n".join(t.strip() for t in texts), log)
            body, count = "\n\n".join(items), len(items)
        elif key == "words":
            rows, count = check_words(" ".join(texts), log)
            body = "\n".join(rows)
        elif key == "names":
            items = list(dict.fromkeys(l for l in lines("\n".join(texts)) if " " not in l))
            body, count = "\n".join(items), len(items)
        elif key in CHECKS:
            items = CHECKS[key]("\n".join(texts), log)
            body = "\n".join(items)
            count = sum(1 for i in items if i.startswith("#")) if key in ("sprint", "inferences") else len(items)
            if key == "stories":
                body, count = "\n\n".join(items), len(items)
            if key == "associations":
                count = sum(1 for i in items if not i.startswith("@"))
        else:
            continue
        want = TARGET.get(key)
        flag = "" if want is None or count >= want else f"  BELOW {want}"
        report.append(f"{code}/{key}: {count} kept, {len(log)} dropped{flag}")
        if copy and body.strip():
            out = CONTENT / code / f"{key}.txt"
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_text(body.strip() + "\n", encoding="utf-8")
        if log:
            (src / f"dropped_{key}.txt").write_text("\n".join(log) + "\n", encoding="utf-8")
    print("\n".join(report))


if __name__ == "__main__":
    args = sys.argv[1:]
    copy = "--check" not in args
    for code in [a for a in args if not a.startswith("--")]:
        collect(code, copy)

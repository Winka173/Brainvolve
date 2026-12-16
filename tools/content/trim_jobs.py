"""Mark finished jobs done and narrow half-finished ones to missing files.

Usage: python -X utf8 tools/content/trim_jobs.py
A content job whose expected files all exist (and are not tiny) gets a done
marker; one with some files gets its TASK line replaced so Codex writes only
the missing files. UI jobs with a parseable translated.json are marked done.
"""
import json, pathlib, re

ROOT = pathlib.Path(__file__).resolve().parents[2]
FILES = {
    "a": ["words", "names"], "b": ["groups_1"], "c": ["groups_2"],
    "d": ["synonyms", "antonyms", "associations", "categories", "analogies"],
    "e": ["gaps", "definitions", "spellings", "grammar", "clues"],
    "f": ["sentences", "brevity", "sprint", "inferences", "stories"],
    "g": ["detective"], "s": ["stories_more"],
}
MIN_LINES = {"words": 100, "groups_1": 400, "groups_2": 400, "detective": 250}


def present(folder, name):
    path = folder / f"{name}.txt"
    if not path.exists():
        return False
    count = len([l for l in path.read_text(encoding="utf-8").splitlines() if l.strip()])
    return count >= MIN_LINES.get(name, 60 if name not in ("names",) else 20)


def main():
    done = narrowed = 0
    for folder in sorted((ROOT / "build/content-jobs").glob("*/*")):
        if not (folder / "prompt.txt").exists() or (folder / "done").exists():
            continue
        names = FILES.get(folder.name, [])
        if folder.parent.name in ("en", "vi") and folder.name == "a":
            names = ["words"]
        have = [n for n in names if present(folder, n)]
        if names and len(have) == len(names):
            (folder / "done").write_text("files present\n", encoding="utf-8")
            done += 1
        elif have:
            missing = [n for n in names if n not in have]
            prompt = (folder / "prompt.txt").read_text(encoding="utf-8")
            task = "TASK: Write only these files (others are already done): " + ", ".join(
                f"{n}.txt" for n in missing) + ". Use the sizes from the earlier task: "
            marker = "Use the sizes from the earlier task: "
            start = prompt.index("TASK: ")
            rest = prompt[start + len("TASK: "):]
            if marker in rest:
                rest = rest[rest.rindex(marker) + len(marker):]
            prompt = prompt[:start] + task + rest
            (folder / "prompt.txt").write_text(prompt, encoding="utf-8")
            narrowed += 1
    for folder in sorted((ROOT / "build/l10n-jobs").glob("*/*")):
        out = folder / "translated.json"
        if out.exists() and not (folder / "done").exists():
            try:
                json.loads(out.read_text(encoding="utf-8"))
                (folder / "done").write_text("translated\n", encoding="utf-8")
                done += 1
            except ValueError:
                pass
    print(f"marked done: {done}, narrowed: {narrowed}")


if __name__ == "__main__":
    main()

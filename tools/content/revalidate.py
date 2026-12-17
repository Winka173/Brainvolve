"""Re-run collect.py's checks on content/<code>/*.txt after manual or
review edits, keeping only lines and blocks that still pass.

Usage: python -X utf8 tools/content/revalidate.py <code> ...
"""
import pathlib, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import collect  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]

for code in sys.argv[1:]:
    for path in sorted((ROOT / "content" / code).glob("*.txt")):
        key = path.stem
        check = collect.check_groups if key == "groups" else collect.CHECKS.get(key)
        if check is None or key in ("valid", "words", "names"):
            continue
        collect.PRIOR.clear()
        collect.PRIOR.update(collect.prior(code, key))
        log = []
        text = collect.nfc(path.read_text(encoding="utf-8"))
        kept = check(text, log)
        sep = "\n\n" if key in ("groups",) or text.lstrip().startswith(("#",)) else "\n"
        if key in ("sprint", "inferences", "stories"):
            sep = "\n"
        if log:
            print(f"{code}/{key}: dropped {len(log)}")
            path.write_text(sep.join(kept).strip() + "\n", encoding="utf-8")

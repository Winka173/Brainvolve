"""Bump generatorVersion of games whose decks change with new content.

Usage: python -X utf8 tools/content/bump_versions.py LAN18 LAN23 ...
Edits the rules file that declares `gameId = '<id>'` and the matching
entry in docs/task_manifest.json.
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]


def main(ids):
    rules = {}
    for path in (ROOT / "lib/games").rglob("*_rules.dart"):
        text = path.read_text(encoding="utf-8")
        m = re.search(r"gameId = '(\w+)'", text)
        if m:
            rules[m.group(1)] = path
    manifest = ROOT / "docs/task_manifest.json"
    data = json.loads(manifest.read_text(encoding="utf-8"))
    for gid in ids:
        path = rules[gid]
        raw = path.read_bytes().decode()
        new, n = re.subn(r"static const generatorVersion = (\d+);",
                         lambda m: f"static const generatorVersion = {int(m.group(1)) + 1};", raw, count=1)
        assert n == 1, gid
        path.write_bytes(new.encode())
        for game in data["verifiedGames"]:
            if game["id"] == gid:
                game["generatorVersion"] = game.get("generatorVersion", 1) + 1
        print(gid, path.name)
    manifest.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main(sys.argv[1:])

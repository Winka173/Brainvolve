"""Record an owner-approved expansion game (beyond the 155 in the master prompt).
Usage: python -X utf8 tools/catalog/expansion_add.py LAN16 "Word Grid" Language \
         lib/games/language/word_grid_screen.dart 3000 "One-line description." [free]
Adds the docs/task_manifest.json entry and counts, the docs/CATALOG_EXPANSION.md
row and a docs/GAME_REGISTRY.md section. Safe to re-run (it replaces the entry).
"""
import json, pathlib, re, sys

gid, title, skill, source, decks, about = sys.argv[1:7]
free = len(sys.argv) > 7 and sys.argv[7] == "free"
anchor = f"{gid.lower()}-{re.sub(r'[^a-z0-9]+', '-', title.lower()).strip('-')}"

m = pathlib.Path("docs/task_manifest.json")
d = json.loads(m.read_text(encoding="utf-8"))
d["verifiedGames"] = [g for g in d["verifiedGames"] if g["id"] != gid] + [{
    "id": gid,
    "access": "free" if free else "premium",
    "status": "implemented_free" if free else "implemented_locked",
    "productionAccepted": False,
    "expansion": True,
    "source": source,
    "evidence": f"GAME_REGISTRY.md#{anchor}",
    "generatorVersion": 1,
    "scoreVersion": 1,
    "proceduralDecksValidated": int(decks),
}]
games = d["verifiedGames"]
d["current"]["playableGames"] = sum(g["access"] == "free" for g in games)
d["current"]["freePlayableGames"] = d["current"]["playableGames"]
d["current"]["implementedPremiumGamesAwaitingAccess"] = sum(g["access"] == "premium" for g in games)
m.write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

e = pathlib.Path("docs/CATALOG_EXPANSION.md")
t = e.read_text(encoding="utf-8")
row = f"| {gid} {title}{' [F]' if free else ''} | {skill} |"
t = re.sub(rf"^\| {gid} .*\|\n", "", t, flags=re.M)
e.write_text(t.rstrip("\n") + "\n" + row + "\n", encoding="utf-8")

r = pathlib.Path("docs/GAME_REGISTRY.md")
t = r.read_text(encoding="utf-8")
if "## Expansion games" not in t:
    t = t.rstrip("\n") + "\n\n## Expansion games\n\nOwner-approved additions beyond the 155-game catalog (see CATALOG_EXPANSION.md).\n"
t = re.sub(rf"\n<a id=\"{anchor}\"></a>\n### {gid} .*?(?=\n<a id=|\Z)", "", t, flags=re.S)
t = t.rstrip("\n") + f"\n\n<a id=\"{anchor}\"></a>\n### {gid} {title}\n\n- {about} Validated over {decks} seeded decks in tests. Access: {'free' if free else 'premium, locked'}. Not production accepted.\n"
r.write_text(t, encoding="utf-8")
print("recorded", gid)

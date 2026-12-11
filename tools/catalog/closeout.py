"""Record a newly verified premium game across the manifest and docs. Usage: closeout.py spec.json"""
import json, pathlib, sys
spec = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
D = pathlib.Path("docs")
WORDS = {60: "Sixty", 61: "Sixty-one", 62: "Sixty-two", 63: "Sixty-three", 64: "Sixty-four", 65: "Sixty-five",
         66: "Sixty-six", 67: "Sixty-seven", 68: "Sixty-eight", 69: "Sixty-nine", 70: "Seventy", 71: "Seventy-one",
         72: "Seventy-two", 73: "Seventy-three", 74: "Seventy-four", 75: "Seventy-five", 76: "Seventy-six",
         77: "Seventy-seven", 78: "Seventy-eight", 79: "Seventy-nine", 80: "Eighty", 81: "Eighty-one",
         82: "Eighty-two", 83: "Eighty-three", 84: "Eighty-four", 85: "Eighty-five", 86: "Eighty-six",
         87: "Eighty-seven", 88: "Eighty-eight", 89: "Eighty-nine", 90: "Ninety", 91: "Ninety-one", 92: "Ninety-two",
         93: "Ninety-three", 94: "Ninety-four", 95: "Ninety-five", 96: "Ninety-six", 97: "Ninety-seven",
         98: "Ninety-eight", 99: "Ninety-nine", 100: "One hundred", 101: "One hundred one", 102: "One hundred two",
         103: "One hundred three", 104: "One hundred four", 105: "One hundred five", 106: "One hundred six",
         107: "One hundred seven", 108: "One hundred eight", 109: "One hundred nine", 110: "One hundred ten",
         111: "One hundred eleven", 112: "One hundred twelve", 113: "One hundred thirteen", 114: "One hundred fourteen",
         115: "One hundred fifteen", 116: "One hundred sixteen", 117: "One hundred seventeen", 118: "One hundred eighteen",
         119: "One hundred nineteen", 120: "One hundred twenty", 121: "One hundred twenty-one", 122: "One hundred twenty-two",
         123: "One hundred twenty-three", 124: "One hundred twenty-four", 125: "One hundred twenty-five",
         126: "One hundred twenty-six", 127: "One hundred twenty-seven", 128: "One hundred twenty-eight",
         129: "One hundred twenty-nine", 130: "One hundred thirty"}
m = json.loads((D / "task_manifest.json").read_text(encoding="utf-8"))
old = m["current"]["implementedPremiumGamesAwaitingAccess"]; new = old + 1
rem_old = 155 - 25 - old; rem_new = rem_old - 1

def edit(path, pairs, optional=()):
    p = pathlib.Path(path); raw = p.read_bytes().decode("utf-8"); crlf = "\r\n" in raw
    s = raw.replace("\r\n", "\n")
    for o, n in pairs:
        if o in optional:
            s = s.replace(o, n); continue
        assert o in s, (path, o[:80]); s = s.replace(o, n)
    p.write_bytes((s.replace("\n", "\r\n") if crlf else s).encode("utf-8"))

def append(path, text):
    p = pathlib.Path(path); raw = p.read_bytes().decode("utf-8"); crlf = "\r\n" in raw
    s = raw.replace("\r\n", "\n").rstrip("\n") + "\n\n" + text.strip("\n") + "\n"
    p.write_bytes((s.replace("\n", "\r\n") if crlf else s).encode("utf-8"))

W, w = WORDS[old], WORDS[old].lower(); N, n = WORDS[new], WORDS[new].lower()
count = [(f"{W} premium", f"{N} premium"), (f"{w} premium", f"{n} premium")]
opt = {c[0] for c in count}
gid, title, slug = spec["id"], spec["title"], spec["slug"]
edit(D / "GAME_REGISTRY.md", count + [
    (f"remaining {rem_old} premium titles", f"remaining {rem_new} premium titles"),
    (spec["registry_after_row"] + "\n", spec["registry_after_row"] + "\n" + spec["registry_row"] + "\n"),
    (spec["registry_section_before"] + "\n", spec["registry_section"].strip("\n") + "\n\n" + spec["registry_section_before"] + "\n"),
], opt)
edit(D / "NEXT_ACTIONS.md", count + [
    (f"remaining catalog work is {rem_old} games", f"remaining catalog work is {rem_new} games"),
    (spec["next_old"], spec["next_new"]),
], opt)
edit(D / "PRODUCTION_AUDIT.md", count + [
    (f"remaining {rem_old} premium games need", f"remaining {rem_new} premium games need"),
    (f"Gameplay for {rem_old} more premium games", f"Gameplay for {rem_new} more premium games"),
], opt)
append(D / "PRODUCTION_AUDIT.md", spec["audit"])
edit(D / "RELEASE_CHECKLIST.md", count + [(f"remaining {rem_old} premium mechanics", f"remaining {rem_new} premium mechanics")], opt)
edit(D / "QA_REPORT.md", count + [("\n" + spec["qa_before"], "\n" + spec["qa_row"] + "\n" + spec["qa_before"])], opt)
entry = json.dumps({"id": gid, "access": "premium", "status": "implemented_locked", "productionAccepted": False,
                    "source": spec["source"], "evidence": f"GAME_REGISTRY.md#{spec['anchor']}",
                    "generatorVersion": spec["generatorVersion"], "scoreVersion": spec["scoreVersion"],
                    "proceduralDecksValidated": spec["decks"]}, indent=2).replace("\n", "\n    ")
tests = spec["tests"]; prev_tests = m["verification"]["automatedTestsPassed"]
cov_prev = list(m["verification"]["gameRulesLineCoverage"].items())[-1]
cov_line = f'"{cov_prev[0]}": {{"hit": {cov_prev[1]["hit"]}, "found": {cov_prev[1]["found"]}}}'
edit(D / "task_manifest.json", count + [
    (f"remains for {rem_old} premium games", f"remains for {rem_new} premium games"),
    (f'"implementedPremiumGamesAwaitingAccess": {old}', f'"implementedPremiumGamesAwaitingAccess": {new}'),
    (f'"generatedDecksChecked": {m["verification"]["generatedDecksChecked"]}', f'"generatedDecksChecked": {m["verification"]["generatedDecksChecked"] + spec["decks"]}'),
    (f'"automatedTestsPassed": {prev_tests}', f'"automatedTestsPassed": {tests}'),
    (f'"{prev_tests} automated tests passed.', f'"{tests} automated tests passed.'),
    (f'"lastVerifiedDate": "{m["lastVerifiedDate"]}"', f'"lastVerifiedDate": "{spec["date"]}"'),
    (f'"latestVerificationDate": "{m["verification"]["latestVerificationDate"]}"', f'"latestVerificationDate": "{spec["date"]}"'),
    ('"verifiedGames": [\n', '"verifiedGames": [\n    ' + entry + ",\n"),
    (cov_line, cov_line + f',\n      "{gid}": {{"hit": {spec["coverage"][0]}, "found": {spec["coverage"][1]}}}'),
    (json.dumps(m["nextCatalogTask"]["id"]) + ', "title": ' + json.dumps(m["nextCatalogTask"]["title"]),
     json.dumps(spec["next_id"]) + ', "title": ' + json.dumps(spec["next_title"])),
], opt | {f'"lastVerifiedDate": "{spec["date"]}"', f'"latestVerificationDate": "{spec["date"]}"'})
edit(D / "QA_REPORT.md", [(f"| {prev_tests} tests passed", f"| {tests} tests passed")])
edit("tools/qa/android_backup_smoke.py", [(f'"{spec["backup_after"]}", ', f'"{spec["backup_after"]}", "{gid}", ')])
json.loads((D / "task_manifest.json").read_text(encoding="utf-8"))
print(f"{gid}: premium {old}->{new}, remaining {rem_old}->{rem_new}, tests {prev_tests}->{tests}")

"""Clone every storage, catalog and app hook of an existing game for a new one.

Usage: python -X utf8 tools/catalog/wire.py ShadowMatch BlockConstruction
Each hook is copied as a whole statement, from its marker line to the line ending
with the given terminator, so formatter line wrapping does not matter.
The enum entry in game_definition.dart and the preview case are added by hand.
"""
import pathlib, re, sys

OLD, NEW = sys.argv[1], sys.argv[2]
NEW_FAMILY = sys.argv[3] if len(sys.argv) > 3 else None
old_l, new_l = OLD[0].lower() + OLD[1:], NEW[0].lower() + NEW[1:]
snake = lambda s: re.sub(r'(?<!^)(?=[A-Z])', '_', s).lower()
old_s, new_s = snake(OLD), snake(NEW)


def ren(t):
    # Rename file paths first, so a one-word template name keeps snake_case paths.
    out = re.sub(r"/" + re.escape(old_s) + r"_(rules|session|screen)\.dart", r"/@@\1.dart", t)
    out = out.replace(OLD, NEW).replace(old_l, new_l).replace(old_s, new_s)
    out = out.replace("/@@", f"/{new_s}_")
    if NEW_FAMILY:
        out = re.sub(rf"/\w+/{new_s}_", f"/{NEW_FAMILY}/{new_s}_", out)
    return out


class F:
    def __init__(s, path):
        s.p = pathlib.Path(path)
        raw = s.p.read_bytes().decode()
        s.crlf = "\r\n" in raw
        s.lines = raw.replace("\r\n", "\n").split("\n")

    def find(s, marker):
        hits = [i for i, l in enumerate(s.lines) if marker in l]
        if len(hits) > 1:
            hits = [i for i in hits if s.lines[i].strip() == marker.strip()]
        assert len(hits) == 1, (str(s.p), marker, len(hits))
        return hits[0]

    def clone(s, marker, until=",", before=0):
        i = s.find(marker) - before
        j = i
        depth = 0
        while True:
            line = s.lines[j]
            depth += sum(line.count(o) for o in "([{") - sum(line.count(c) for c in ")]}")
            if depth <= 0 and line.rstrip().endswith(until):
                break
            j += 1
        block = s.lines[i:j + 1]
        s.lines[j + 1:j + 1] = [ren(l) for l in block]

    def replace(s, old, new):
        t = "\n".join(s.lines)
        assert t.count(old) == 1, (str(s.p), old)
        s.lines = t.replace(old, new).split("\n")

    def save(s):
        t = "\n".join(s.lines)
        s.p.write_bytes((t.replace("\n", "\r\n") if s.crlf else t).encode())


st = "lib/core/storage/"
files = []

f = F(st + "memory_sql_store.dart")
f.clone(f"/{old_s}_session.dart';", ";")
f.clone(f"/{old_s}_rules.dart';", ";")
f.clone(f"{old_l}Sessions: await _{old_l}Sessions")
f.clone(f"final {old_l} = await _{old_l}Sessions", ");")
f.clone(f"      {old_l},")
files.append(f)

f = F(st + "progress_backup.dart")
f.clone(f"/{old_s}_session.dart';", ";")
f.clone(f"/{old_s}_rules.dart';", ";")
f.clone(f"    Iterable<{OLD}Session>? {old_l}Sessions,")
f.clone(f"         {old_l}Sessions,")
f.clone(f"             {old_l}Sessions != null ||", "||")
f.replace(f"    Iterable<{OLD}Session>? {old_l}Sessions, {{",
          f"    Iterable<{OLD}Session>? {old_l}Sessions,\n    Iterable<{NEW}Session>? {new_l}Sessions, {{")
f.clone(f"       {old_l}Sessions = {old_l}Sessions == null")
f.clone(f"    {OLD}Deck.gameId,")
f.clone(f"  final List<{OLD}Session>? {old_l}Sessions;", ";")
f.clone(f"    {OLD}Deck.gameId: ?{old_l}Sessions,")
f.clone(f"    final {old_l}Sessions = <{OLD}Session>[];", ";")
f.clone(f"      if (value['game'] == {OLD}Deck.gameId) {{", "}")
f.clone(f"games.contains({OLD}Deck.gameId)")
files.append(f)

f = F(st + "completed_game_history_sql.dart")
f.replace(f"'${{{OLD}Deck.gameId}}')", f"'${{{OLD}Deck.gameId}}', '${{{NEW}Deck.gameId}}')")
f.clone(f"      GameDefinition.{old_l} => (", "),")
files.append(f)

for path in [st + "daily_training_sql.dart", "lib/app/cognivia_app.dart"]:
    f = F(path)
    f.clone(f"GameDefinition.{old_l} ||", "||")
    files.append(f)

f = F(st + "reference_game_store.dart")
a = f.find(f"Future<{OLD}Session?> active{OLD}() async =>") - 1
b = f.find(f"_transaction((db) => _{old_l}Sessions.discard(db, session));")
block = f.lines[a:b + 2]
f.lines[b + 2:b + 2] = [ren(l) for l in block]
files.append(f)

f = F(st + "reference_progress_sql.dart")
f.clone(f"final _{old_l}Sessions = _ReferenceSessions(", ");")
f.lines.insert(f.find(f"final _{new_l}Sessions = _ReferenceSessions("), "")
files.append(f)

f = F("lib/games/framework/expansion_game_store.dart")
f.clone(f"/{old_s}_session.dart';", ";")
f.replace(f"        {OLD}Store {{}}", f"        {OLD}Store,\n        {NEW}Store {{}}")
files.append(f)

f = F("lib/l10n/game_copy.dart")
f.clone(f"GameDefinition.{old_l} => copy.{old_l}Title")
f.clone(f"GameDefinition.{old_l} => copy.{old_l}Play")
files.append(f)

for f in files:
    f.save()
print("wired", NEW)

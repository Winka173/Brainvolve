"""Clone every storage, catalog and app hook of an existing game for a new one.

Usage: python tools/catalog/wire.py ShadowMatch BlockConstruction
The enum entry in game_definition.dart and the preview case are added by hand.
"""
import pathlib, sys
OLD, NEW = sys.argv[1], sys.argv[2]
old_l, new_l = OLD[0].lower()+OLD[1:], NEW[0].lower()+NEW[1:]
import re
snake = lambda s: re.sub(r'(?<!^)(?=[A-Z])', '_', s).lower()
old_s, new_s = snake(OLD), snake(NEW)
def ren(t): return t.replace(OLD, NEW).replace(old_l, new_l).replace(old_s, new_s)
class F:
    def __init__(s, path):
        s.p = pathlib.Path(path); raw = s.p.read_bytes().decode(); s.crlf = "\r\n" in raw
        s.lines = raw.replace("\r\n", "\n").split("\n")
    def find(s, marker):
        hits = [i for i, l in enumerate(s.lines) if marker in l]
        if len(hits) > 1: hits = [i for i in hits if s.lines[i].strip() == marker.strip()]
        assert len(hits) == 1, (str(s.p), marker, len(hits)); return hits[0]
    def clone(s, marker, n=1, before=0):
        i = s.find(marker) - before
        block = s.lines[i:i+n]; s.lines[i+n:i+n] = [ren(l) for l in block]
    def replace(s, old, new):
        t = "\n".join(s.lines); assert t.count(old) == 1, (str(s.p), old); s.lines = t.replace(old, new).split("\n")
    def save(s):
        t = "\n".join(s.lines); s.p.write_bytes((t.replace("\n", "\r\n") if s.crlf else t).encode())
st = "lib/core/storage/"
f = F(st+"memory_sql_store.dart")
f.clone(f"import '../../games/spatial/{old_s}_rules.dart';", 2)
f.clone(f"{old_l}Sessions: await _{old_l}Sessions.export(db),")
f.clone(f"final {old_l} = await _{old_l}Sessions.restore(", 6)
f.clone(f"      {old_l},\n".rstrip("\n")) if False else None
i = [k for k,l in enumerate(f.lines) if l == f"      {old_l},"]; assert len(i)==1, i
f.lines.insert(i[0]+1, f"      {new_l},"); f.save()
f = F(st+"progress_backup.dart")
f.clone(f"import '../../games/spatial/{old_s}_rules.dart';", 2)
f.clone(f"    Iterable<{OLD}Session>? {old_l}Sessions,")
i = [k for k,l in enumerate(f.lines) if l == f"         {old_l}Sessions,"]; assert len(i)==1; f.lines.insert(i[0]+1, f"         {new_l}Sessions,")
f.clone(f"             {old_l}Sessions != null ||")
f.replace(f"    Iterable<{OLD}Session>? {old_l}Sessions, {{", f"    Iterable<{OLD}Session>? {old_l}Sessions,\n    Iterable<{NEW}Session>? {new_l}Sessions, {{")
f.clone(f"       {old_l}Sessions = {old_l}Sessions == null", 3)
f.clone(f"    {OLD}Deck.gameId,")
f.clone(f"  final List<{OLD}Session>? {old_l}Sessions;")
f.clone(f"    {OLD}Deck.gameId: ?{old_l}Sessions,")
f.clone(f"    final {old_l}Sessions = <{OLD}Session>[];")
f.clone(f"      if (value['game'] == {OLD}Deck.gameId) {{", 4)
f.clone(f"games.contains({OLD}Deck.gameId) ? {old_l}Sessions : null,")
f.save()
f = F(st+"completed_game_history_sql.dart")
f.replace(f"'${{{OLD}Deck.gameId}}')", f"'${{{OLD}Deck.gameId}}', '${{{NEW}Deck.gameId}}')")
f.clone(f"      GameDefinition.{old_l} => (", 4); f.save()
for path in [st+"daily_training_sql.dart", "lib/app/cognivia_app.dart"]:
    f = F(path); f.clone(f"GameDefinition.{old_l} ||"); f.save()
f = F(st+"reference_game_store.dart")
a = f.find(f"Future<{OLD}Session?> active{OLD}() async =>") - 1
b = f.find(f"_transaction((db) => _{old_l}Sessions.discard(db, session));")
block = f.lines[a:b+2]; f.lines[b+2:b+2] = [ren(l) for l in block]; f.save()
f = F(st+"reference_progress_sql.dart"); f.clone(f"final _{old_l}Sessions = _ReferenceSessions(", 6); f.save()
f = F("lib/games/framework/expansion_game_store.dart")
f.clone(f"import '../spatial/{old_s}_session.dart';")
f.replace(f"        {OLD}Store {{}}", f"        {OLD}Store,\n        {NEW}Store {{}}"); f.save()
f = F("lib/l10n/game_copy.dart")
f.clone(f"GameDefinition.{old_l} => copy.{old_l}Title,"); f.clone(f"GameDefinition.{old_l} => copy.{old_l}Play,"); f.save()
print("ok")

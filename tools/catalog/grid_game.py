"""Wire a new shared-grid puzzle game after the most recent grid game.
Usage: python -X utf8 tools/catalog/grid_game.py Prev New ID primary secondary [family]
  e.g. grid_game.py Nonogram LogicMines LOG22 logic attention
Needs lib/games/<family>/<new>_rules.dart (with <New>Deck, <New>Tier,
<new>ScoreVersion and typedef <New>Run) and <new>_screen.dart. Writes the
session (from the previous grid game's), runs wire.py, and adds the
GameDefinition entry and the premium factory case.
"""
import pathlib, re, subprocess, sys

prev, new, gid, primary, secondary = sys.argv[1:6]
family = sys.argv[6] if len(sys.argv) > 6 else "logic"
snake = lambda s: re.sub(r"(?<!^)(?=[A-Z])", "_", s).lower()
title = lambda s: re.sub(r"(?<!^)(?=[A-Z])", " ", s)
lo = lambda s: s[0].lower() + s[1:]
prev_dir = next(pathlib.Path("lib/games").glob(f"*/{snake(prev)}_session.dart")).parent

src = (prev_dir / f"{snake(prev)}_session.dart").read_text(encoding="utf-8")
out = src.replace(f"{snake(prev)}_rules.dart", "@@RULES@@")
for word in ("Invalid", "Unsupported"):
    out = out.replace(f"'{word} {title(prev)} ", f"'{word} @@TITLE@@ ")
out = (out.replace(prev, new).replace(lo(prev), lo(new))
          .replace("@@RULES@@", f"{snake(new)}_rules.dart")
          .replace("@@TITLE@@", title(new)))
pathlib.Path(f"lib/games/{family}/{snake(new)}_session.dart").write_text(out, encoding="utf-8")

subprocess.run([sys.executable, "-X", "utf8", "tools/catalog/wire.py", prev, new, family], check=True)


def edit(path, old, new_text, imp=None):
    p = pathlib.Path(path)
    raw = p.read_bytes().decode()
    crlf = "\r\n" in raw
    s = raw.replace("\r\n", "\n")
    assert old in s, (path, old[:80])
    s = s.replace(old, new_text, 1)
    if imp and imp not in s:
        lines = s.split("\n")
        idx = max(i for i, l in enumerate(lines) if l.startswith("import '"))
        lines.insert(idx + 1, imp)
        s = "\n".join(lines)
    p.write_bytes((s.replace("\n", "\r\n") if crlf else s).encode())


gd = pathlib.Path("lib/games/framework/game_definition.dart").read_text(encoding="utf-8").replace("\r\n", "\n")
m = re.search(r"\n  (\w+)\(\n    \w+Deck\.gameId,(?:.|\n)*?\n  \);\n", gd)
last = list(re.finditer(r"\n  (\w+)\(\n    \w+Deck\.gameId,(?:.|\n)*?\n  \);\n", gd))[-1]
block = last.group(0)
edit("lib/games/framework/game_definition.dart", block,
     block[:-4] + "),\n" + f"""  {lo(new)}(
    {new}Deck.gameId,
    access: GameAccess.premium,
    primary: SkillAxis.{primary},
    secondary: {{SkillAxis.{secondary}}},
    generatorVersion: {new}Deck.generatorVersion,
    scoreVersion: {lo(new)}ScoreVersion,
    cues: {{GameCue.shape}},
    dailyTraining: false,
  );
""", f"import '../{family}/{snake(new)}_rules.dart';")

pg = pathlib.Path("lib/app/premium_games.dart").read_text(encoding="utf-8").replace("\r\n", "\n")
last_case = re.findall(r"\n  '[A-Z]{3}\d{2}' => \w+Screen\(initialSeed: seed, store: store\),", pg)[-1]
edit("lib/app/premium_games.dart", last_case,
     last_case + f"\n  '{gid}' => {new}Screen(initialSeed: seed, store: store),",
     f"import '../games/{family}/{snake(new)}_screen.dart';")
print("grid game wired", new)

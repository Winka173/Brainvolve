"""Refresh the Vietnamese handoff after closing a game. Usage: handoff.py ID "Title" anchor tests "next sentence" "family note" """
import json, pathlib, re, sys
gid, title, anchor, tests, next_text, family = sys.argv[1:7]
m = json.loads(pathlib.Path("docs/task_manifest.json").read_text(encoding="utf-8"))
premium = m["current"]["implementedPremiumGamesAwaitingAccess"]; played = 25 + premium; remaining = 155 - played
p = pathlib.Path("docs/IMPLEMENTATION_HANDOFF.md"); raw = p.read_bytes().decode("utf-8"); crlf = "\r\n" in raw
s = raw.replace("\r\n", "\n")
def sub(pattern, repl, count=1):
    global s
    s, n = re.subn(pattern, repl, s, count=count); assert n, pattern
sub(r"\*\*\d+/155 cơ chế chơi\*\*", f"**{played}/155 cơ chế chơi**")
sub(r"\*\*\d+ trò premium chơi được", f"**{premium} trò premium chơi được")
sub(r"Còn \*\*\d+ cơ chế chưa có trong mã\*\*", f"Còn **{remaining} cơ chế chưa có trong mã**")
sub(r"\| Bộ kiểm thử \| [^\n]*\|", f"| Bộ kiểm thử | **{tests} test pass** trong lần chạy full suite có coverage ngày {m['lastVerifiedDate'][8:10]}/{m['lastVerifiedDate'][5:7]}/{m['lastVerifiedDate'][:4]}, sau khi chốt {gid}. |")
sub(r"\| Phần đã có đủ cơ chế theo họ \| [^\n]*\|", f"| Phần đã có đủ cơ chế theo họ | {family} |")
sub(r"[A-Z]{3}\d\d [^\n]*? đã được chốt: manifest `implemented_locked`[^\n]*", f"{gid} {title} đã được chốt: manifest `implemented_locked`, bằng chứng PNG trong `docs/audit-evidence/`, mục trong registry, audit, QA report, checklist và whitelist backup Android. [Audit {gid}](PRODUCTION_AUDIT.md#{anchor})")
sub(r"## Catalog tiếp theo · \d+ cơ chế cần triển khai", f"## Catalog tiếp theo · {remaining} cơ chế cần triển khai")
sub(r"\*\*Open\.\*\* Tiếp tục \*\*[^\n]*?(?= Với các trò sau)", "**Open.** " + next_text)
sub(r"và \d+ ID trong manifest", f"và {played} ID trong manifest")
row = re.search(rf"\n\| [^|]+ \| (\d+) \| ([^\n]*{gid} {re.escape(title)}[^\n]*) \|", s)
assert row, gid
items = [x for x in row.group(2).split(", ") if not x.startswith(gid + " ")]
new_row = row.group(0).replace(f"| {row.group(1)} | {row.group(2)} |", f"| {len(items)} | {', '.join(items) or '—'} |")
s = s.replace(row.group(0), new_row)
p.write_bytes((s.replace("\n", "\r\n") if crlf else s).encode("utf-8"))
print("handoff ok", played, premium, remaining)

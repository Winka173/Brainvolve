"""Append authored lines to a const ''' string in a content file.

Usage: python -X utf8 tools/catalog/append_content.py <content.dart> <constName> <lines.txt>
Lines whose first field (before " | ") already exists are skipped, except in
passage files (lines starting with "#"), where questions may repeat.
"""
import pathlib, re, sys, unicodedata

path, name, src = sys.argv[1:4]
p = pathlib.Path(path)
raw = p.read_bytes().decode()
nl = "\r\n" if "\r\n" in raw else "\n"
text = raw.replace("\r\n", "\n")
m = re.search(r"const " + name + r" = '''(.*?)'''", text, re.S)
existing = {l.split(" | ")[0].strip() for l in m.group(1).split("\n") if l.strip()}
src_lines = pathlib.Path(src).read_text(encoding="utf-8").split(chr(10))
passages = any(l.startswith("#") for l in src_lines)
new = []
for line in pathlib.Path(src).read_text(encoding="utf-8").split("\n"):
    line = unicodedata.normalize("NFC", line.rstrip())
    if not line:
        continue
    key = line.split(" | ")[0].strip()
    if key in existing and not passages:
        continue
    existing.add(key)
    new.append(line)
body = m.group(1).rstrip("\n") + "\n" + "\n".join(new) + "\n"
text = text[: m.start(1)] + body + text[m.end(1):]
p.write_bytes(text.replace("\n", nl).encode())
print(f"{name}: +{len(new)}")

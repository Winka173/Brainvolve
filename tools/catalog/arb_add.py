"""Append EN and VI strings from a spec file. Usage: python tools/catalog/arb_add.py tools/catalog/<id>_l10n.json"""
import json, pathlib, sys
def add(path, entries):
    p = pathlib.Path(path); raw = p.read_bytes().decode(); crlf = "\r\n" in raw
    s = raw.replace("\r\n", "\n").rstrip()
    assert s.endswith("}")
    body = s[:-1].rstrip()
    data = json.loads(s)
    chunks = []
    for key, value in entries:
        assert key not in data, key
        chunks.append(f"  {json.dumps(key)}: " + json.dumps(value, ensure_ascii=False, indent=2).replace("\n", "\n  "))
    s = body + ",\n" + ",\n".join(chunks) + "\n}\n"
    json.loads(s)
    p.write_bytes((s.replace("\n", "\r\n") if crlf else s).encode())
def meta(*names, **types):
    return {"placeholders": {n: {"type": types.get(n, "int")} for n in names}}
spec = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))
en, vi = [], []
for key, item in spec.items():
    en.append((key, item["en"]))
    if "meta" in item: en.append(("@" + key, item["meta"]))
    elif "args" in item: en.append(("@" + key, meta(*item["args"], **item.get("types", {}))))
    vi.append((key, item["vi"]))
add("lib/l10n/app_en.arb", en); add("lib/l10n/app_vi.arb", vi)
print(len(spec), "keys")

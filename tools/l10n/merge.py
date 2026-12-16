import json, re, sys, pathlib
R = pathlib.Path(__file__).resolve().parents[2]
en = json.load(open(R/'lib/l10n/app_en.arb', encoding='utf-8'))
keys = [k for k in en if not k.startswith('@')]
def ph(s):
    out=set(); depth=0; cur=''
    for ch in s:
        if ch=='{':
            depth+=1; cur=''
        elif ch in ',}' and depth==1 and cur:
            out.add(cur); cur=''
            if ch=='}': depth-=1
        elif ch=='}': depth-=1
        elif depth==1: cur+=ch
        if ch=='}' and depth==0: cur=''
    return {x.strip() for x in out if re.fullmatch(r'\s*\w+\s*',x)}
def plural_ok(e,t): return ('plural,' not in e) or ('plural,' in t and 'other{' in t)
bad_total=0
for f in sorted((R/'tools/l10n/out').glob('*.json')):
    if '.part' in f.name: continue
    code=f.stem; d=json.load(open(f,encoding='utf-8')); bad=[]; missing=[]
    for k in keys:
        t=d.get(k)
        if t is None: missing.append(k); continue
        if t.count('{')!=t.count('}') or ph(en[k])!=ph(t) or not plural_ok(en[k],t): bad.append((k,'ph'))
    if bad:
        print(code,'PROBLEMS',len(bad),bad[:5]); bad_total+=len(bad); continue
    loc=code.replace('-','_')
    out={'@@locale':loc}; out.update({k:d[k] for k in keys if k in d})
    json.dump(out,open(R/f'lib/l10n/app_{loc}.arb','w',encoding='utf-8'),ensure_ascii=False,indent=2)
    if code in ('pt-BR','zh-Hant'):
        base=code.split('-')[0]; o2=dict(out); o2['@@locale']=base
        json.dump(o2,open(R/f'lib/l10n/app_{base}.arb','w',encoding='utf-8'),ensure_ascii=False,indent=2)
    print(code,'merged, untranslated (English fallback):',len(missing))
sys.exit(1 if bad_total else 0)

"""Static, offline-friendly marketing site from the catalog export.

1. flutter test --no-pub tools/store/site_data_test.dart   (writes build/site.json)
2. python -X utf8 tools/store/build_site.py               (writes docs/site/)
Each game gets its own page with a title, skill and illustration, which
search engines can index; no scripts, trackers or external requests.
"""
import html
import json
import pathlib
import shutil

ROOT = pathlib.Path(__file__).resolve().parents[2]
SITE = ROOT / "docs/site"
games = json.loads((ROOT / "build/site.json").read_text(encoding="utf-8"))

CSS = """
body{margin:0;font-family:system-ui,-apple-system,Segoe UI,Roboto,sans-serif;background:#f7f5f0;color:#17181c}
header{background:linear-gradient(120deg,#4338ca,#7c3aed,#be185d);color:#fff;padding:48px 24px}
header h1{margin:0 0 8px;font-size:44px}main{max-width:1080px;margin:0 auto;padding:24px}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(160px,1fr));gap:16px}
.card{background:#fff;border-radius:20px;overflow:hidden;text-decoration:none;color:inherit;box-shadow:0 1px 3px #0001}
.card img{width:100%;aspect-ratio:1;display:block}.card div{padding:10px 12px}
.card b{display:block}.card small{color:#555}.tag{font-size:12px;color:#4338ca}
a{color:#4338ca}.lang{float:right;color:#fff}footer{padding:24px;color:#555;font-size:14px}
"""
COPY = {
    "en": {
        "lang": "en", "title": "Brainvolve: 185 brain games", "other": "vi", "otherLabel": "Tiếng Việt",
        "intro": "Short, colourful games for memory, logic, focus and more. 25 free forever, offline, no ads, no account needed.",
        "free": "Free", "premium": "Premium", "back": "All games",
        "note": "Scores show in-app performance only. Brainvolve does not measure IQ and is not a medical product.",
    },
    "vi": {
        "lang": "vi", "title": "Brainvolve: 185 trò luyện não", "other": "en", "otherLabel": "English",
        "intro": "Những trò ngắn, nhiều màu sắc luyện trí nhớ, logic, tập trung và hơn thế. 25 trò miễn phí mãi mãi, offline, không quảng cáo, không cần tài khoản.",
        "free": "Miễn phí", "premium": "Premium", "back": "Tất cả trò",
        "note": "Điểm chỉ thể hiện kết quả trong ứng dụng. Brainvolve không đo IQ và không phải sản phẩm y tế.",
    },
}


def page(lang, title, body, depth=0):
    up = "../" * depth
    return f"""<!doctype html><html lang="{lang}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>{html.escape(title)}</title><meta name="description" content="{html.escape(COPY[lang]['intro'])}">
<link rel="stylesheet" href="{up}style.css"></head><body>{body}
<footer>{html.escape(COPY[lang]['note'])}</footer></body></html>"""


shutil.rmtree(SITE, ignore_errors=True)
(SITE / "art").mkdir(parents=True)
(SITE / "style.css").write_text(CSS, encoding="utf-8")
for g in games:
    shutil.copy(ROOT / g["art"], SITE / "art" / f"{g['name']}.webp")
for lang, c in COPY.items():
    base = SITE / lang
    (base / "games").mkdir(parents=True)
    cards = "".join(
        f'<a class="card" href="games/{g["id"]}.html"><img src="../art/{g["name"]}.webp" alt="" loading="lazy">'
        f'<div><b>{html.escape(g["title"][lang])}</b><small>{html.escape(g["skillLabel"][lang])}</small><br>'
        f'<span class="tag">{c["free"] if g["access"] == "free" else c["premium"]}</span></div></a>'
        for g in games
    )
    header = (f'<header><a class="lang" href="../{c["other"]}/index.html">{c["otherLabel"]}</a>'
              f'<h1>Brainvolve</h1><p>{html.escape(c["intro"])}</p></header>')
    (base / "index.html").write_text(
        page(lang, c["title"], f'{header}<main><div class="grid">{cards}</div></main>', 1), encoding="utf-8")
    for g in games:
        body = (f'<header><h1>{html.escape(g["title"][lang])}</h1><p>{html.escape(g["skillLabel"][lang])} · '
                f'{c["free"] if g["access"] == "free" else c["premium"]}</p></header>'
                f'<main><p><a href="../index.html">{c["back"]}</a></p>'
                f'<img src="../../art/{g["name"]}.webp" alt="{html.escape(g["title"][lang])}" width="320" height="320" '
                f'style="border-radius:28px"><p>{html.escape(c["intro"])}</p></main>')
        (base / "games" / f'{g["id"]}.html').write_text(
            page(lang, f'{g["title"][lang]} · Brainvolve', body, 2), encoding="utf-8")
(SITE / "index.html").write_text(
    '<!doctype html><meta charset="utf-8"><meta http-equiv="refresh" content="0; url=en/index.html">'
    '<link rel="alternate" hreflang="vi" href="vi/index.html"><a href="en/index.html">Brainvolve</a>', encoding="utf-8")
print(len(games), "games,", sum(1 for _ in SITE.rglob("*.html")), "pages")

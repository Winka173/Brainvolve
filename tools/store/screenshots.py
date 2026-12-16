"""Captioned store screenshots and a short preview video from the web build.

Serve build/web on http://127.0.0.1:8091 first, then run:
    python -X utf8 tools/store/screenshots.py
Writes docs/store/screens/<locale>-<n>.png (1080x1920) and docs/store/preview.webm.
"""
import pathlib
import re
import shutil

from PIL import Image, ImageDraw, ImageFont
from playwright.sync_api import sync_playwright

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "docs/store/screens"
URL = "http://127.0.0.1:8091/"
CAPTIONS = {
    "en": [
        "185 colourful brain games",
        "Play a game in minutes",
        "Free for real: no ads, offline",
        "Ten skills, one profile",
        "Daily Training made for you",
    ],
    "vi": [
        "185 trò luyện não nhiều màu",
        "Chơi ngay trong vài phút",
        "Miễn phí thật: không quảng cáo",
        "Mười kỹ năng, một hồ sơ",
        "Luyện tập hằng ngày cho bạn",
    ],
}
PLAY = {"en": "Play Number Sequence", "vi": "Chơi Tìm số tiếp theo"}
START = {"en": "^Start", "vi": "^Bắt đầu"}
ACHIEVEMENTS = {"en": "^Achievements", "vi": "^Thành tựu"}


def font(size):
    return ImageFont.truetype(str(ROOT / "assets/fonts/BeVietnamPro-ExtraBold.ttf"), size)


def compose(raw: pathlib.Path, caption: str, out: pathlib.Path):
    canvas = Image.new("RGB", (1080, 1920), (67, 56, 202))
    draw = ImageDraw.Draw(canvas)
    for y in range(1920):
        t = y / 1919
        draw.line([(0, y), (1080, y)], fill=(round(67 + 57 * t), round(56 + 2 * t), round(202 + 35 * t)))
    f = font(64)
    width = draw.textlength(caption, font=f)
    if width > 980:
        f = font(round(64 * 980 / width))
        width = draw.textlength(caption, font=f)
    draw.text(((1080 - width) / 2, 120), caption, font=f, fill="white")
    shot = Image.open(raw).convert("RGB")
    shot = shot.resize((820, round(820 * shot.height / shot.width)))
    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, *shot.size), radius=48, fill=255)
    canvas.paste(shot, ((1080 - 820) // 2, 300), mask)
    canvas.save(out)


def capture(p, locale: str, video_dir: pathlib.Path | None):
    browser = p.chromium.launch()
    context = browser.new_context(
        viewport={"width": 412, "height": 915},
        device_scale_factor=2,
        locale="vi-VN" if locale == "vi" else "en-US",
        record_video_dir=str(video_dir) if video_dir else None,
        record_video_size={"width": 412, "height": 915} if video_dir else None,
    )
    page = context.new_page()
    page.goto(URL, wait_until="load")
    page.wait_for_timeout(6000)
    page.locator("flt-semantics-placeholder").dispatch_event("click")
    page.wait_for_timeout(800)
    raw = []

    def shot(name):
        page.wait_for_timeout(1200)
        path = OUT / f"raw-{locale}-{name}.png"
        page.screenshot(path=str(path))
        raw.append(path)

    def press(pattern):
        # Flutter semantics nodes off screen count as hidden to Playwright,
        # so find the button by its text and click it directly.
        page.evaluate(
            """p => { const r = new RegExp(p);
                 const b = [...document.querySelectorAll('[role=button]')]
                   .find(e => r.test((e.getAttribute('aria-label') || e.textContent || '').trim()));
                 if (!b) throw new Error('no button ' + p); b.click(); }""",
            pattern,
        )
        page.wait_for_timeout(1500)

    def tab(i):
        page.mouse.click(412 * (i + .5) / 5, 885)
        page.wait_for_timeout(1400)

    # Off-screen semantics nodes are hidden from role queries; match the label.
    press(f"^{PLAY[locale]}$")
    press(START[locale])
    page.wait_for_timeout(800)
    page.mouse.click(70, 330)
    shot("play")
    page.go_back()
    page.wait_for_timeout(1500)
    try:
        press("^(Leave|Save and leave|Rời|Lưu và rời)")
    except Exception:
        pass
    for _ in range(12):
        page.mouse.wheel(0, -800)
    page.wait_for_timeout(600)
    shot("home")
    press(ACHIEVEMENTS[locale])
    shot("achievements")
    page.go_back()
    page.wait_for_timeout(1000)
    tab(2)
    shot("library")
    tab(1)
    shot("daily")
    context.close()
    browser.close()
    return raw


OUT.mkdir(parents=True, exist_ok=True)
video_dir = ROOT / "build/store-video"
shutil.rmtree(video_dir, ignore_errors=True)
with sync_playwright() as p:
    for locale in ("en", "vi"):
        raw = capture(p, locale, video_dir if locale == "en" else None)
        order = ["library", "play", "home", "achievements", "daily"]
        by_name = {path.stem.split("-")[-1]: path for path in raw}
        for i, (name, caption) in enumerate(zip(order, CAPTIONS[locale]), 1):
            compose(by_name[name], caption, OUT / f"{locale}-{i}.png")
            by_name[name].unlink()
videos = sorted(video_dir.glob("*.webm"))
if videos:
    shutil.copy(videos[-1], ROOT / "docs/store/preview.webm")
print(sorted(f.name for f in OUT.glob("*.png")))

"""Contact sheets from the key frames of game_ui_v2_films_test.dart.

python tool/game_ui_v2_sheets.py <frames dir> <out dir>
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

src, out = Path(sys.argv[1]), Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
GROUND, INK = '#dcdad4', '#17181c'
LOOKS = {
    '1A': 'Màu tươi, nền sáng', '1B': 'Màu in áp phích, nền tối',
    '2A': 'Màu biểu tượng, nền đậm', '2B': 'Khối đậm, nền nhạt',
}
OPTIONS = {'1': 'Phương án 1: Mảng màu', '2': 'Phương án 2: Khối nổi'}
GAMES = {'odd': 'Tìm ô khác biệt', 'grid': 'Ô nhớ vị trí', 'word': 'Ghép từ'}
STATES = {
    'idle': 'Đang chơi', 'right': 'Trả lời đúng', 'combo': '3 lần đúng liên tiếp',
    'wrong': 'Trả lời sai', 'result': 'Kết quả',
}


def font(size, weight=900):
    f = ImageFont.truetype(
        str(Path(__file__).parents[1] / 'assets/fonts/Nunito-Variable.ttf'), size)
    f.set_variation_by_axes([weight])
    return f


def shot(look, game, state, width):
    im = Image.open(src / f'{look}-{game}-{state}.png').convert('RGB')
    return im.resize((width, im.height * width // im.width), Image.LANCZOS)


def overview():
    """The four looks side by side: one row per state, games taking turns."""
    w, gap, pad = 380, 34, 44
    h = w * 760 // 360
    rows = [('idle', 'odd'), ('right', 'odd'), ('combo', 'odd'), ('wrong', 'grid'),
            ('idle', 'word'), ('result', 'word')]
    im = Image.new('RGB', (pad * 2 + w * 4 + gap * 3, 190 + len(rows) * (h + 66)), GROUND)
    d = ImageDraw.Draw(im)
    for c, (look, name) in enumerate(LOOKS.items()):
        x = pad + c * (w + gap)
        d.text((x, 34), look, INK, font(64))
        d.text((x, 112), name, INK, font(27, 800))
        for r, (state, game) in enumerate(rows):
            y = 176 + r * (h + 66)
            d.text((x, y), f'{STATES[state]} ({GAMES[game]})', INK, font(20, 700))
            im.paste(shot(look, game, state, w), (x, y + 36))
    im.save(out / 'overview.jpg', quality=88)


def option(n):
    w, gap, pad = 300, 22, 40
    h = w * 760 // 360
    looks = [k for k in LOOKS if k[0] == n]
    block = 80 + 3 * (h + 58)
    im = Image.new('RGB', (pad * 2 + w * 5 + gap * 4, 110 + 2 * block + 20), GROUND)
    d = ImageDraw.Draw(im)
    d.text((pad, 28), OPTIONS[n], INK, font(58))
    for b, look in enumerate(looks):
        top = 116 + b * block
        d.text((pad, top), f'{look}. {LOOKS[look]}', INK, font(40))
        for r, game in enumerate(GAMES):
            y = top + 66 + r * (h + 58)
            for c, (state, name) in enumerate(STATES.items()):
                x = pad + c * (w + gap)
                d.text((x, y), f'{GAMES[game]}: {name.lower()}' if c == 0 else name,
                       INK, font(20, 700))
                im.paste(shot(look, game, state, w), (x, y + 30))
    im.save(out / f'phuong-an-{n}.jpg', quality=88)


overview()
option('1')
option('2')

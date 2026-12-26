"""Uygulama simgesi ve Sahne Haber görseli. -> assets/icon/*.png, assets/pixel/haber.png"""
from pathlib import Path
from PIL import Image, ImageDraw
ROOT = Path(__file__).resolve().parents[2]
BAYER = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
N, K = 108, 10  # uyarlanabilir simge 108 birimlik; görünen orta kısım 72
STAR = ['.....#.....', '.....#.....', '....###....', '....###....', '###########', '.#########.',
        '..#######..', '..#######..', '.####.####.', '.##.....##.', '.#.......#.']


def back():
    im = Image.new('RGB', (N, N))
    stops = [hx('2a0f5e'), hx('6a1f9c'), hx('d42a90'), hx('ff6cb8')]
    for y in range(N):
        for x in range(N):
            t = min(2.999, max(0, (y - 14) / 76 * 3)); i = int(t)
            im.putpixel((x, y), stops[i + 1] if (t - i) * 16 > BAYER[y % 4][x % 4] + .5 else stops[i])
    d = ImageDraw.Draw(im)
    for cx, w in ((26, 9), (82, 9), (54, 12)):  # sahne ışıkları
        for y in range(0, 74):
            for x in range(N):
                c = cx + (54 - cx) * y / 110
                if abs(x - c) < w * (.4 + y / 70) and (x + y) % 2 == 0:
                    im.putpixel((x, y), hx('ff9ad0') if cx == 54 else hx('6cc8ff'))
    for x, y in ((24, 30), (84, 34), (30, 52), (80, 56), (22, 74), (87, 78)):
        d.line((x - 2, y, x + 2, y), fill='white'); d.line((x, y - 2, x, y + 2), fill='white')
    return im


def front(no):
    im = Image.new('RGBA', (N, N))
    p = Image.open(ROOT / f'assets/portraits/{no}.png').convert('RGBA')
    p = p.crop((64, 0, 128, 64)) if p.width > 64 else p.crop((0, 64, 64, 128))  # mutlu yüz
    ring = Image.new('RGBA', (64, 64), hx('2a0f3e') + (255,))
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, -1)):
        im.paste(ring, (22 + dx, 27 + dy), p)
    im.alpha_composite(p, (22, 27))
    im.paste(im.crop((22, 90, 86, 91)).resize((64, 17), 0), (22, 91))
    for k, col in (((-1, 0), '2a0f3e'), ((1, 0), '2a0f3e'), ((0, -1), '2a0f3e'), ((0, 1), '2a0f3e'), ((0, 0), None)):
        for y, row in enumerate(STAR):
            for x, c in enumerate(row):
                if c == '#':
                    f = hx(col) if col else hx('fff6c0') if y < 5 else hx('ffc83c')
                    for a in (0, 1):
                        for b in (0, 1): im.putpixel((62 + x * 2 // 1 * 1 + a - x + k[0], 70 + y + b + k[1]), f + (255,))
    return im


def haber():
    st = Image.open(ROOT / 'assets/pixel/oda_sahne.png').convert('RGBA').crop((14, 0, 214, 84))
    mi = Image.open(ROOT / 'assets/pixel/mini.png').convert('RGBA')
    for k, (n, f) in enumerate([(33, 3), (5, 6), (12, 4), (55, 6), (41, 5)]):
        st.alpha_composite(mi.crop((f * 28, (n - 1) * 30, f * 28 + 28, n * 30)), (28 + k * 29, 34))
    st.convert('RGB').save(ROOT / 'assets/pixel/haber.png')


if __name__ == '__main__':
    import sys
    no = int(sys.argv[1]) if len(sys.argv) > 1 else 33
    b, f = back(), front(no)
    up = lambda i: i.resize((i.width * K, i.height * K), 0)
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / 'assets/icon'
    up(b).save(out / 'icon_arka.png'); up(f).save(out / 'icon_on.png')
    full = b.convert('RGBA'); full.alpha_composite(f)
    full.crop((18, 18, 90, 90)).resize((1152, 1152), 0).convert('RGB').save(out / 'app_icon.png')
    haber()

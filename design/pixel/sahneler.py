"""Arka planlar, logo ve grup görseli -> assets/pixel/"""
import random
from pathlib import Path

from PIL import Image, ImageDraw

import harfler
from cizim import hx, portrait
from karakterler import cast

OUT = Path(__file__).parents[2] / 'assets/pixel'
BAYER = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
W, H = 360, 720


def dither(im, x, y, w, h, c1, c2):
    px = im.load(); c1, c2 = hx(c1), hx(c2)
    for j in range(y, min(y + h, im.height)):
        for i in range(x, min(x + w, im.width)):
            px[i, j] = c2 if (j - y) / h * 16 > BAYER[j % 4][i % 4] + .5 else c1


def city(beams):
    im = Image.new('RGB', (W, H), hx('1c1048')); d = ImageDraw.Draw(im)
    dither(im, 0, 120, W, 240, '1c1048', '3a1a78'); dither(im, 0, 360, W, 200, '3a1a78', '6a2494' if not beams else '8a2c9c')
    d.rectangle((0, 560, W, H), fill=hx('6a2494' if not beams else '8a2c9c'))
    if beams:
        px = im.load()
        for x0, x1, half, c in ((90, 20, 26, '6a3cc8'), (270, 340, 26, '3a64d8'), (130, 250, 22, 'c03aa4'), (230, 110, 22, 'c03aa4')):
            m = Image.new('1', (W, H)); ImageDraw.Draw(m).polygon([(x0 - 2, 560), (x0 + 2, 560), (x1 + half, 0), (x1 - half, 0)], fill=1); a = m.load()
            for j in range(560):
                for i in range(W):
                    if a[i, j] and (i + j) % 2 == 0:
                        px[i, j] = hx(c)
    r = random.Random(9)
    for layer, (c, lo, hi, p) in enumerate((('4a1e86', 90, 170, .16), ('2c1560', 40, 120, .3))):
        x = 0
        while x < W:
            w, h = r.randrange(18, 36), r.randrange(lo, hi)
            d.rectangle((x, H - h, x + w, H), fill=hx(c)); d.line((x, H - h, x + w - 1, H - h), fill=hx('ff74b4' if layer else '8a4cc8'))
            for a in range(x + 3, x + w - 4, 5):
                for b in range(H - h + 5, H, 7):
                    if r.random() < p:
                        d.rectangle((a, b, a + 1, b + 2), fill=hx(r.choice(('ff9ad0', '6cc8ff', 'fff2a8', 'c6a2f4')) if layer else '7a48b8'))
            x += w
    return im


def logo():
    w1 = harfler.width('GIRLBAND', 4); W0, H0 = w1 + 28, 72
    im = Image.new('RGBA', (W0, H0)); d = ImageDraw.Draw(im)
    d.rectangle((2, 0, W0 - 3, H0 - 1), fill=hx('2a0f3e')); d.rectangle((0, 2, W0 - 1, H0 - 3), fill=hx('2a0f3e')); d.rectangle((3, 3, W0 - 4, H0 - 4), fill=hx('2c1250'), outline=hx('e83a94'))
    for i in range(6, W0 - 6, 6):
        for y in (3, H0 - 4):
            d.rectangle((i, y, i + 1, y), fill=hx('ffffff' if i % 12 else 'ffc2e0'))
    x = 14
    for a in range(-2, 4):
        for b in range(-2, 4):
            if abs(a - .5) + abs(b - .5) < 4:
                harfler.draw(d, x + a, 12 + b, 'GIRLBAND', hx('b81f86'), k=4)
    harfler.draw(d, x, 12, 'GIRLBAND', hx('ff8cc8'), k=4)
    a = im.load()
    for j in range(12, 24):
        for i in range(W0):
            if a[i, j][:3] == hx('ff8cc8'):
                a[i, j] = (*hx('ffffff' if j < 18 else 'ffd3ee'), 255)
    s = 'S I M U L A T O R'; x = (W0 - harfler.width(s, 1) * 1) // 2
    x = (W0 - harfler.width('SIMULATOR', 2)) // 2
    harfler.draw(d, x + 1, 49, 'SIMULATOR', hx('1f4aa0'), k=2); harfler.draw(d, x, 48, 'SIMULATOR', hx('9ce0ff'), k=2)
    return im


def group():
    c = cast(); pick = [47, 43, 14, 6, 0]                       # arka iki, ön üç
    im = Image.new('RGBA', (212, 92)); d = ImageDraw.Draw(im)
    for k, (i, x, y, m) in enumerate(((pick[0], 32, 0, 'acik'), (pick[1], 116, 0, 'mutlu'), (pick[2], 2, 18, 'mutlu'), (pick[4], 146, 18, 'acik'), (pick[3], 74, 18, 'mutlu'))):
        p = portrait(c[i], m); im.paste(p, (x, y), p)
        if k < 2:                                               # arkadakilerin bedeni sahneye kadar insin
            row = p.crop((0, 63, 64, 64)).resize((64, 18), 0); im.paste(row, (x, y + 64), row)
    d.rectangle((0, 82, 211, 91), fill=hx('2c1250'), outline=hx('2a0f3e')); d.rectangle((1, 82, 210, 83), fill=hx('ff74b4'))
    for i in range(4, 208, 8):
        d.rectangle((i, 86, i + 3, 87), fill=hx(('ff4fa8', '5aa8ff', 'c060f0')[i // 8 % 3]))
    return im


if __name__ == '__main__':
    city(False).quantize(64, dither=0).save(OUT / 'gece.png', optimize=True)
    city(True).quantize(64, dither=0).save(OUT / 'sahne.png', optimize=True)
    logo().save(OUT / 'logo.png', optimize=True)
    group().save(OUT / 'grup.png', optimize=True)

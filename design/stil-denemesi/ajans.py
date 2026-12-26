"""Ajans ekranı stil denemesi: 270x600 iç çözünürlük, 4x büyütme = 1080x2400."""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

import yazi
from portre import CAST, CLOTH, HAIR, SKIN, hx, portrait

HERE = Path(__file__).parent
W, H, K = 270, 600, 4

INK = hx('2a0f3e')
UI = [hx(x) for x in ('4f0f45', 'a81c74', 'e83a94', 'ff74b4', 'ffc2e0')]      # parlak pembe çerçeve
PAPER = [hx(x) for x in ('c79be0', 'ecc8f2', 'fbe6fa', 'ffffff')]             # lila panel
FURN = [hx(x) for x in ('38205e', '6a45a4', '9a72d6', 'c6a2f4', 'efdcff')]    # lake mobilya
BAYER = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))

BASE = """
....oooooooo....
...oHHHhhHHHo...
..oHHhhhhHHHHo..
..oHhhhHHHHHDo..
..oHHHHHHHHHDo..
..oHHsHssHHsDo..
..oHsssssssSDo..
..oHsessssesDo..
..oHsesssseSDo..
..oDbssssssbDo..
...oSssssssSo...
....oSSSSSSo....
...oocccccCoo...
..oCcccccccCCo..
..occcccccccCo..
..osoccccccoSo..
..ooocccccCooo..
....opppppPo....
....opppppPo....
....oppooPPo....
....oppooPPo....
....offooffo....
....oooooooo....
""".strip().split('\n')
BACK_ROWS = {6: '..oHHHHHHHHHDo..', 7: '..oHhHHHHHHHDo..', 8: '..oHHHHHHHHHDo..', 9: '..oDHHHHHHHDDo..'}


def mini(c, eyes='acik', arms='asagi', back=False):
    """16x23 yürüyen karakter; portreyle aynı saç, ten ve kıyafet renkleri."""
    im = Image.new('RGBA', (28, 30))
    p = im.load()
    hr, sk, cl, c2 = HAIR[c['sac_renk']], SKIN[c['ten']], CLOTH[c['renk']], CLOTH[c['renk2']]
    pants = CLOTH[c['alt']]
    pal = {'o': INK, 'H': hr[2], 'h': hr[3], 'D': hr[1], 's': sk[3], 'S': sk[2], 'e': INK, 'b': hx('e8806a') if c['ten'] != 'koyu' else hx('b8583f'),
           'c': cl[3], 'C': cl[1], 'p': pants[2], 'P': pants[1], 'f': hx('ffffff') if c['alt'] == 'siyah' else hx('1f1838')}
    ox, oy = 6, 7

    def put(x, y, col):
        if 0 <= x < 28 and 0 <= y < 30:
            p[x, y] = (*col, 255)

    def blob(x0, y0, x1, y1):
        d = ImageDraw.Draw(im)
        d.ellipse((x0, y0, x1, y1), fill=hr[2], outline=INK)
        put(x0 + 2, y0 + 2, hr[4]); put(x0 + 3, y0 + 2, hr[3]); put(x0 + 2, y0 + 3, hr[3])

    st = c['sac']
    if st == 'topuz':
        blob(6, 2, 13, 9); blob(14, 2, 21, 9)
    if st == 'kivircik':
        for q in ((6, 7, 13, 14), (14, 7, 21, 14), (5, 11, 11, 18), (16, 11, 22, 18), (9, 5, 18, 13)):
            blob(*q)
    if st == 'atkuyrugu':
        d = ImageDraw.Draw(im)
        d.polygon([(18, 8), (22, 8), (24, 13), (23, 20), (21, 22), (20, 15)], fill=hr[1], outline=INK)
        put(18, 9, hx('ffe08a')); put(18, 10, hx('ffe08a'))
    for j, row in enumerate(BASE):
        if back and j in BACK_ROWS:
            row = BACK_ROWS[j]
        for i, ch in enumerate(row):
            if ch != '.':
                put(ox + i, oy + j, pal[ch])
    if not back:
        if eyes == 'kapali':
            for x in (5, 10):
                put(ox + x, oy + 7, sk[3])
                put(ox + x - 1, oy + 8, INK)
        elif eyes == 'mutlu':
            for x in (5, 10):
                put(ox + x, oy + 8, sk[3]); put(ox + x - 1, oy + 8, INK); put(ox + x + 1, oy + 8, INK)
            put(ox + 7, oy + 10, hx('a83248')); put(ox + 8, oy + 10, hx('a83248'))
    if st in ('dalgali', 'kut'):
        n = 5 if st == 'dalgali' else 2
        for k in range(n):
            for x, col in ((2, INK), (3, hr[2])):
                put(ox + x, oy + 10 + k, col)
            for x, col in ((12, hr[1]), (13, INK)):
                put(ox + x, oy + 10 + k, col)
        put(ox + 3, oy + 10 + n, INK); put(ox + 12, oy + 10 + n, INK)
    if st == 'kivircik':
        for x in range(4, 12):
            put(ox + x, oy + 2, hx('ff74b4'))
    if arms != 'asagi':
        sides = {'yukari': (0, 1), 'sol': (0,), 'sag': (1,)}[arms]
        for s in sides:
            for y in range(13, 17):
                for x in range(2, 5):
                    X = ox + (x if not s else 15 - x)
                    p[X, oy + y] = (0, 0, 0, 0)
                put(ox + (4 if not s else 11), oy + y, INK)
            for y, col in ((8, INK), (9, sk[3]), (10, sk[3]), (11, cl[3]), (12, cl[3]), (13, cl[2]), (14, INK)):
                a = ox + (1 if not s else 14) + (0 if y < 12 else (1 if not s else -1))
                put(a, oy + y, col)
                put(a - 1, oy + y, INK); put(a + 1, oy + y, INK if y < 12 else col)
    return im


class Scene:
    def __init__(self, fr):
        self.fr = fr
        self.im = Image.new('RGB', (W, H))
        self.d = ImageDraw.Draw(self.im)

    def r(self, x, y, w, h, c, o=None):
        self.d.rectangle((x, y, x + w - 1, y + h - 1), fill=hx(c) if isinstance(c, str) else c, outline=o)

    def t(self, x, y, s, c=INK, sh=None, center=False, k=1):
        if sh:
            yazi.draw(self.d, x + 1, y + 1, s, sh, center, k)
        yazi.draw(self.d, x, y, s, c, center, k)

    def dither(self, x, y, w, h, c1, c2, side=False):
        """İki düz renk arasında piksel geçişi (yumuşak gradyan yok)."""
        c1, c2 = (hx(c) if isinstance(c, str) else c for c in (c1, c2))
        px = self.im.load()
        for j in range(max(y, 0), min(y + h, H)):
            for i in range(max(x, 0), min(x + w, W)):
                t = (i - x) / w if side else (j - y) / h
                px[i, j] = c2 if t * 16 > BAYER[j % 4][i % 4] + .5 else c1

    def beam(self, x, y, x2, half, c):
        """Sahne ışığı: seyrek pikselli huzme."""
        m = Image.new('1', (W, H)); ImageDraw.Draw(m).polygon([(x - 1, y), (x + 1, y), (x2 + half, 0), (x2 - half, 0)], fill=1)
        a, px = m.load(), self.im.load()
        for j in range(y):
            for i in range(W):
                if a[i, j] and (i + j) % 2 == 0:
                    px[i, j] = hx(c)

    def star(self, x, y, c='ffffff', big=False):
        self.r(x, y, 1, 1, 'ffffff')
        n = 2 if big else 1
        self.r(x - n, y, 2 * n + 1, 1, c); self.r(x, y - n, 1, 2 * n + 1, c); self.r(x, y, 1, 1, 'ffffff')

    def neon(self, pts, c, glow):
        self.d.line(pts, fill=hx(glow), width=3); self.d.line(pts, fill=hx(c))

    def panel(self, x, y, w, h):
        """Parlak pembe çerçeve, lila zemin, köşelerde pırıltı."""
        self.r(x + 2, y, w - 4, h, UI[0]); self.r(x, y + 2, w, h - 4, UI[0]); self.r(x + 1, y + 1, w - 2, h - 2, UI[0])
        self.r(x + 2, y + 1, w - 4, h - 2, UI[2]); self.r(x + 1, y + 2, w - 2, h - 4, UI[2])
        self.r(x + 2, y + 1, w - 4, 1, UI[4]); self.r(x + 2, y + h - 2, w - 4, 1, UI[1])
        for i in range(x + 5, x + w - 5, 6):
            on = (i // 6 + self.fr) % 3 == 0
            self.r(i, y + 2, 1, 1, 'ffffff' if on else UI[3]); self.r(i, y + h - 3, 1, 1, 'ffffff' if on else UI[3])
        self.r(x + 4, y + 4, w - 8, h - 8, PAPER[2], UI[0])
        self.r(x + 5, y + 5, w - 10, 1, PAPER[3])
        self.star(x + 3, y + 3, UI[4], True); self.star(x + w - 4, y + h - 4, UI[4], True)

    def button(self, x, y, w, s, col=UI):
        self.r(x, y, w, 19, col[0]); self.r(x + 1, y + 1, w - 2, 15, col[3]); self.r(x + 1, y + 1, w - 2, 1, col[4])
        self.r(x + 1, y + 14, w - 2, 3, col[1])
        self.r(x + 3, y + 3, 5, 1, 'ffffff'); self.r(x + 3, y + 3, 1, 3, 'ffffff')
        self.t(x + w // 2, y + 8, s, hx('ffffff'), col[0], True)

    def put(self, im, x, y, shadow=True):
        if shadow:
            self.d.ellipse((x + 8, y + 27, x + 19, y + 31), fill=self.shade(x + 14, y + 31))
        self.im.paste(im, (x, y), im)

    def shade(self, x, y):
        return tuple(int(v * .68) for v in self.im.getpixel((min(x, W - 1), min(y, H - 1))))

    def room(self, x, y, w, h, wall, wall2, floor, floor2, led, name):
        self.r(x, y, w, h, wall)
        self.dither(x, y + 8, w, h - 34, wall, wall2)
        self.r(x, y + h - 26, w, 4, wall2)
        self.r(x, y, w, 1, 'ffffff'); self.r(x, y + 1, w, 2, led)            # tavan LED'i
        self.r(x, y + h - 23, w, 1, led)
        self.r(x, y + h - 22, w, 22, floor); self.dither(x, y + h - 22, w, 10, floor2, floor)
        for i in range(x + 10, x + w - 14, 37):                              # parlak zemin yansıması
            self.r(i, y + h - 9, 12, 1, floor2); self.r(i + 4, y + h - 6, 5, 1, floor2)
        self.names = getattr(self, 'names', []) + [(x + 4, y + 6, yazi.width(name) + 8, name, led)]

    def window(self, x, y):
        self.r(x, y, 24, 22, FURN[4], INK); self.r(x + 2, y + 2, 20, 18, '2b1a66')
        self.dither(x + 2, y + 6, 20, 14, '2b1a66', 'b03a9c')
        for a, b, c in ((3, 12, 4), (8, 9, 5), (14, 13, 6)):
            self.r(x + a, y + b, c, 20 - b, '24104a'); self.r(x + a + 1, y + b + 2, 1, 1, 'fff2a8')
        self.r(x + 11, y + 2, 2, 18, FURN[4])
        self.r(x + 6, y + 3 + self.fr * 2, 1, 1, 'ffffff'); self.r(x + 17, y + 3 + (self.fr * 2 + 5) % 9, 1, 1, 'ffffff')

    def plant(self, x, y):
        self.r(x + 2, y + 10, 8, 7, 'e83a94', INK); self.r(x + 1, y + 9, 10, 3, 'ff74b4', INK)
        for a, b, c in ((1, 3, '1f8a8c'), (5, 0, '3cc4b4'), (8, 4, '1f8a8c'), (4, 5, '7cf0d0')):
            self.d.ellipse((x + a - 1, y + b, x + a + 4, y + b + 6), fill=hx(c), outline=hx('123c5c'))


def frame(fr):
    s = Scene(fr); d = s.d; bob = [0, 1, 1, 0][fr]; bob2 = [1, 0, 0, 1][fr]
    # gece göğü + sahne ışıkları + şehir
    s.r(0, 0, W, H, '1c1048'); s.dither(0, 20, W, 90, '1c1048', '3a1a78'); s.dither(0, 110, W, 110, '3a1a78', '8a2c9c'); s.dither(0, 220, W, 170, '8a2c9c', 'd8489c')
    sw = [-8, -3, 4, 0][fr]
    s.beam(40, 112, 70 + sw, 16, '6a3cc8'); s.beam(230, 112, 196 - sw, 16, '3a64d8'); s.beam(120, 112, 18 - sw, 12, 'c03aa4'); s.beam(150, 112, 254 + sw, 12, 'c03aa4')
    rng = random.Random(5)
    for i in range(22):
        a, b = rng.randrange(W), rng.randrange(4, 110)
        if (i + fr) % 4 == 0:
            s.star(a, b, 'd8b4ff')
        else:
            s.r(a, b, 1, 1, 'f0dcff')
    x = 0
    while x < W:
        w, h = rng.randrange(16, 30), rng.randrange(40, 110)
        s.r(x, 200 - h, w, 400, '2c1560'); s.r(x, 200 - h, w, 1, 'ff74b4')
        for a in range(x + 3, x + w - 3, 5):
            for b in range(204 - h, 420, 7):
                if rng.random() < .35:
                    s.r(a, b, 2, 3, rng.choice(('ff9ad0', '6cc8ff', 'fff2a8', 'c6a2f4')))
        x += w
    s.r(0, 424, W, 176, '2c1560'); s.dither(0, 424, W, 90, '6a2a94', '2c1560')
    for i in range(0, W, 14):
        s.r(i, 432 + (i * 7) % 5, 8, 1, 'ff74b4' if i % 28 else '6cc8ff')
    # bina: koyu mor kabuk, iki yanda akan LED şeritleri
    s.r(11, 120, 248, 306, '2c1250', INK); s.r(6, 114, 258, 8, '4a2482', INK); s.r(7, 115, 256, 2, 'ff74b4'); s.r(7, 115, 256, 1, 'ffd3ee')
    for y in range(126, 422, 6):
        c = ('ff4fa8', 'c060f0', '5aa8ff')[(y // 6 - fr) % 3]
        s.r(13, y, 2, 4, c); s.r(255, y, 2, 4, c)
    # neon tabela
    for x0 in (76, 192):
        s.r(x0, 100, 3, 15, '4a2482', INK)
    s.r(50, 70, 170, 32, INK); s.r(52, 72, 166, 28, '2c1250')
    for i in range(52, 218, 6):
        on = (i // 6 + fr) % 2
        for y in (71, 100):
            s.r(i, y, 2, 1, 'ffffff' if on else 'ff4fa8')
    wtxt = yazi.width('YILDIZ AJANS', 2); tx = 135 - wtxt // 2
    for a, b in ((-1, 0), (2, 0), (0, -1), (0, 2), (-1, 1), (2, 1), (1, -1), (1, 2)):
        yazi.draw(d, tx + a, 79 + b, 'YILDIZ AJANS', hx('b81f86'), k=2)
    s.t(tx, 79, 'YILDIZ AJANS', hx('ffe0f2'), k=2)
    ipek, ruya, defne, nil, lina, ece = CAST
    # ---------------------------------------------------------- Stüdyo
    s.room(17, 132, 114, 88, '3a1f7a', '6a34b0', '2a1458', '5a2c9c', 'c060f0', 'Stüdyo')
    for i in range(3):
        for j in range(2):
            s.r(72 + i * 18, 140 + j * 15, 16, 13, '2a1458'); s.r(74 + i * 18, 142 + j * 15, 5, 3, '4a2a90'); s.r(81 + i * 18, 148 + j * 15, 4, 3, '4a2a90')
    s.r(22, 184, 46, 26, FURN[1], INK); s.r(23, 185, 44, 2, FURN[3]); s.r(22, 180, 46, 8, '1f1838', INK)
    for i in range(10):
        s.r(25 + i * 4, 182 + (i * 7 + fr) % 3, 2, 2, ['ff4fa8', 'fff2a8', '6cf0e0'][(i + fr) % 3])
    s.r(27, 157, 36, 22, '1f1838', INK); s.r(29, 159, 32, 17, '160c34')
    for i in range(10):
        h = 2 + (i * 5 + fr * 4) % 13
        for q in range(h):
            s.r(31 + i * 3, 174 - q, 2, 1, '5aa8ff' if q < 5 else ('c060f0' if q < 9 else 'ff74b4'))
    s.r(108, 182, 2, 27, 'b0b4dc'); s.r(103, 208, 12, 2, '7c7cae', None); s.r(105, 174, 8, 9, 'dcdff6', INK); s.r(107, 176, 2, 2, 'ffffff')
    s.put(mini(ipek, 'mutlu', 'sol'), 78, 179 + bob)
    for k, (a, b) in enumerate(((95, 164), (117, 160))):
        b -= (fr + k) % 4; c = ('ff74b4', '6cc8ff')[k]
        s.r(a, b, 2, 7, c); s.r(a, b, 6, 2, c); s.r(a - 2, b + 6, 4, 3, c); s.r(a - 1, b + 6, 1, 1, 'ffffff')
    # ---------------------------------------------------------- Ofis
    s.room(138, 132, 114, 88, 'c83a90', 'ff8cc0', '7a2478', 'd8589c', 'ffd3ee', 'Ofis')
    s.window(176, 142)
    for a, b, c in ((224, 141, 'ffd860'), (238, 149, 'dcdff6'), (222, 157, 'ff74b4')):    # plaklar
        d.ellipse((a, b, a + 12, b + 12), fill=hx(c), outline=INK); s.r(a + 5, b + 5, 3, 3, INK); s.r(a + 3, b + 3, 2, 1, 'ffffff')
    s.put(mini(ece), 190, 163 + bob2)
    s.r(172, 191, 60, 21, 'dcdff6', INK); s.r(173, 204, 58, 7, 'b0b4dc'); s.r(170, 188, 64, 5, 'ffffff', INK); d.polygon([(202, 194), (204, 199), (209, 199), (205, 202), (207, 207), (202, 204), (197, 207), (199, 202), (195, 199), (200, 199)], fill=hx('ff4fa8'))
    s.r(216, 178, 14, 10, 'ffc2e0', INK); s.r(221, 181, 4, 4, 'ff4fa8'); s.r(174, 184, 11, 4, 'c6a2f4', INK); s.r(175, 181, 9, 4, '6cc8ff', INK)
    s.r(143, 171, 18, 38, 'ffffff', INK)
    for j in range(3):
        s.r(145, 173 + j * 12, 14, 10, 'c6a2f4')
        if j != 1:
            for i in range(4):
                s.r(146 + i * 3, 175 + j * 12 + i % 2, 2, 8 - i % 2, ['a81c74', '3a8af0', 'fff2a8', '6a45a4'][(i + j) % 4])
        else:                                                            # ödül
            s.r(149, 186, 6, 5, 'ffd860', INK); s.r(151, 191, 2, 3, 'c98a2e')
    b = [-7, -8, -9, -8][fr]
    s.r(203, 158 + b, 13, 16, INK); s.r(204, 159 + b, 11, 14, 'ffffff'); s.r(208, 161 + b, 3, 6, 'e8206c'); s.r(208, 169 + b, 3, 2, 'e8206c'); s.r(207, 174 + b, 4, 2, INK)
    # ---------------------------------------------------------- Prova Odası
    s.room(17, 228, 235, 92, '4a1f8c', 'c03aa4', '1f0f4a', '4a2482', 'ff4fa8', 'Prova Odası')
    s.r(90, 240, 132, 48, INK); s.r(91, 241, 130, 46, 'ffc2e0'); s.r(94, 244, 124, 40, '5a3ab4'); s.dither(94, 244, 124, 30, '5a3ab4', 'b488f0'); s.r(94, 272, 124, 12, '3a2478')
    for i in range(3):
        d.polygon([(106 + i * 42, 283), (120 + i * 42, 244), (124 + i * 42, 244), (110 + i * 42, 283)], fill=hx('d0b4ff'))
    for i in range(92, 220, 8):                                          # ayna ampulleri
        on = (i // 8 + fr) % 2
        s.r(i, 242, 2, 1, 'ffffff' if on else 'ff4fa8'); s.r(i, 285, 2, 1, 'ff4fa8' if on else 'ffffff')
    dance = ['yukari', 'sol', 'yukari', 'sag'][fr]
    tiles = ('ff4fa8', 'c060f0', '5aa8ff', '7a34c8')                     # ışıklı dans pisti
    for j in range(3):
        for i in range(10):
            c = tiles[(i * 3 + j * 2 + fr) % 4]; a, b = 92 + i * 13 - j * 3 + (i - 5) * j, 299 + j * 7
            s.r(a, b, 12 + j, 6, c); s.r(a + 1, b, 5, 1, 'ffffff')
    for c, px in ((defne, 113), (ruya, 168)):
        full = mini(c, back=True, arms=dance).crop((0, 0, 28, 24))
        ref = Image.blend(full, Image.new('RGBA', full.size, (150, 110, 220, 255)), .4); ref.putalpha(full.getchannel('A'))
        s.im.paste(ref, (px, 260 - bob), ref)
    # disko topu + yansımaları
    s.r(155, 231, 1, 6, 'dcdff6'); d.ellipse((147, 236, 163, 252), fill=hx('b0b4dc'), outline=INK)
    for j in range(5):
        for i in range(5):
            if (i - 2) ** 2 + (j - 2) ** 2 < 7:
                s.r(149 + i * 3, 238 + j * 3, 2, 2, ['ffffff', 'ff9ad0', '7c7cae', '9ce0ff', 'dcdff6'][(i * 2 + j + fr) % 5])
    for i in range(16):
        a, b = 24 + (i * 53 + fr * 6) % 220, 250 + (i * 17) % 42
        if not (88 < a < 224) :
            s.r(a, b, 3, 2, ('ffc2e0', '9ce0ff', 'ffffff')[i % 3])
    s.star(151, 240, 'ffffff', True) if fr % 2 else None
    for x0 in (24, 226):
        s.r(x0, 262, 22, 46, '1f1838', INK); s.r(x0 + 1, 263, 20, 1, '5c4a8c')
        for cy, rr in ((273, 5), (292, 7)):
            rr += bob; cx = x0 + 11
            d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=hx('ff4fa8' if x0 < 99 else '5aa8ff'), outline=INK); d.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=hx('1f1838'))
    s.put(mini(defne, 'mutlu', dance), 113, 285 - bob, False); s.put(mini(ruya, 'acik', dance), 168, 285 - bob, False)
    # ---------------------------------------------------------- Yatakhane
    s.room(17, 328, 114, 92, '5a4ac0', 'b49cf4', '4a3a94', '8a74d8', '9ce0ff', 'Yatakhane')
    s.window(99, 346)
    for i in range(9):                                                   # ışık zinciri
        a, b = 24 + i * 9, 352 + [0, 2, 3, 2, 0, 2, 3, 2, 0][i]
        s.r(a, b, 9, 1, '38205e'); c = ('ff74b4', 'fff2a8', '9ce0ff')[i % 3]
        s.star(a + 3, b + 3, c if (i + fr) % 2 else 'ffffff')
    s.r(24, 383, 74, 24, 'e83a94', INK); s.r(20, 366, 8, 42, 'ff74b4', INK); s.r(21, 367, 2, 40, 'ffc2e0'); s.r(95, 378, 6, 30, 'ff74b4', INK)
    s.r(28, 380, 67, 14, 'ffffff', INK); d.ellipse((29, 374, 51, 389), fill=hx('ffffff'), outline=INK)
    head = mini(nil, 'kapali').crop((0, 3, 28, 19)); s.im.paste(head, (27, 368), head)
    s.r(50, 380 + bob // 2, 45, 21, 'c6a2f4', INK)
    for i in range(55, 92, 11):
        s.star(i, 388, 'ffffff'); s.star(i + 5, 395, 'ffffff')
    s.r(50, 380 + bob // 2, 45, 4, 'ffc2e0', INK)
    for k in range(3):
        q = (fr + k) % 4; a, b, z = 58 + k * 9, 373 - k * 5 - q % 2, 4 + k
        s.r(a, b, z, 1, 'ffffff'); s.r(a, b + z, z, 1, 'ffffff'); d.line((a, b + z, a + z - 1, b), fill=hx('ffffff'))
    s.r(107, 393, 18, 16, 'ffffff', INK); s.r(115, 386, 2, 7, 'b0b4dc'); s.r(109, 376, 14, 11, 'ff74b4', INK); s.r(110, 377, 12, 2, 'ffd3ee')
    # ---------------------------------------------------------- Kafe
    s.room(138, 328, 114, 92, '1f5cb8', '6cc8ff', '24408c', '4a8ce0', 'ff9ad0', 'Kafe')
    s.neon([(212, 343), (212, 354), (215, 357), (225, 357), (228, 354), (228, 343), (212, 343)], 'ffe0f2', 'ff4fa8'); s.neon([(228, 346), (232, 346), (232, 351), (228, 352)], 'ffe0f2', 'ff4fa8')
    for k in range(3):
        s.r(215 + k * 5 + (fr + k) % 2, 336, 1, 4, 'fff2a8')
    s.put(mini(lina, 'mutlu' if fr < 2 else 'acik'), 160, 374 + bob)
    s.r(196, 385, 54, 28, 'ff74b4', INK); s.r(194, 381, 58, 6, 'ffffff', INK)
    for i in range(198, 248, 10):
        s.r(i, 388, 5, 24, 'ffc2e0')
    s.r(230, 363, 18, 18, 'c6a2f4', INK); s.r(233, 367, 12, 5, 'ffffff'); s.r(237, 373, 4, 6, INK)
    s.r(206, 372, 9, 9, 'ffc2e0', INK); s.r(207, 369, 7, 4, 'ffffff', INK); s.r(211, 364, 1, 6, 'e83a94')
    s.plant(142, 392)
    # kat araları: ışıklı şerit
    for y in (220, 320):
        s.r(15, y, 240, 8, '4a2482', INK); s.r(16, y + 1, 238, 1, 'c6a2f4')
        for i in range(20, 252, 8):
            s.r(i, y + 4, 3, 1, 'ffffff' if (i // 8 + fr) % 3 == 0 else 'ff4fa8')
    for y0, y1 in ((132, 220), (328, 420)):
        s.r(131, y0 - 2, 7, y1 - y0 + 2, '4a2482', INK); s.r(132, y0 - 1, 1, y1 - y0, 'c6a2f4')
    for a, b, n, name, led in s.names:
        s.r(a, b, n, 14, led); s.r(a + 1, b + 1, n - 2, 12, INK); s.t(a + 4, b + 3, name, hx('ffffff'))
    # üst panel
    s.panel(5, 28, 260, 28)
    s.r(13, 36, 11, 12, 'ffffff', INK); s.r(13, 36, 11, 4, 'e83a94', INK); s.r(16, 43, 2, 2, INK); s.r(20, 43, 2, 2, INK)
    s.t(31, 39, '1. Yıl  ·  Kış  ·  2. Hafta')
    d.ellipse((182, 36, 193, 47), fill=hx('ffd860'), outline=INK); s.r(186, 39, 3, 6, 'c98a2e'); s.r(185, 38, 2, 1, 'ffffff')
    s.t(200, 39, '20.000₺')
    # alt panel
    s.panel(5, 438, 260, 132)
    s.r(14, 447, 70, 70, UI[0]); s.r(16, 449, 66, 66, '5a3ab4'); s.dither(16, 449, 66, 56, '3a5cd8', '9ce0ff')
    s.star(22, 456, 'ffffff', fr % 2 == 0); s.star(75, 460, 'ffffff', fr % 2 == 1); s.star(24, 478, 'ffffff')
    pt = portrait(CAST[0], 'mutlu'); s.im.paste(pt, (17, 451), pt); s.r(16, 515, 66, 2, UI[0])
    s.t(92, 451, 'İpek'); s.r(118, 447, 36, 14, UI[2], INK); s.t(136, 454, 'Vokal', hx('ffffff'), None, True)
    s.t(92, 466, '"Nakaratı buldum! Bir', hx('6a2a7c')); s.t(92, 477, 'kez daha söyleyeyim mi?"', hx('6a2a7c'))
    for j, (n, v, c, c2) in enumerate((('Moral', 82, 'ff4fa8', 'ffb0d8'), ('Enerji', 46, '3a8af0', '9ce0ff'))):
        y = 489 + j * 14
        s.t(92, y + 3, n); s.r(126, y + 2, 128, 9, INK); s.r(127, y + 3, 126, 7, PAPER[0])
        s.r(127, y + 3, 126 * v // 100, 7, c); s.r(127, y + 3, 126 * v // 100, 2, c2)
    s.button(14, 524, 76, 'Prova', CLOTH['fusya']); s.button(97, 524, 76, 'Dinlen', CLOTH['neon']); s.button(180, 524, 76, 'Konuş', CLOTH['lila'])
    s.t(135, 555, 'Üyeyi seç, sonra bir odaya gönder', hx('8a4a9c'), None, True)
    s.button(75, 575, 120, 'Haftayı bitir')
    return s.im


def portraits():
    o = Image.new('RGB', (4 + 3 * 82, 4 + 2 * 98)); s = Scene(0); s.im = o; s.d = ImageDraw.Draw(o)
    s.r(0, 0, o.width, o.height, '3a1a78'); s.dither(0, 0, o.width, o.height, '3a1a78', 'c03aa4')
    bg = (('3a5cd8', '9ce0ff'), ('a81c74', 'ff8cc0'), ('4a2aa8', 'c6a2f4'), ('d83a8c', 'ffc2e0'), ('5a3ab4', 'c6a2f4'), ('a83aa8', 'ffa8dc'))
    for i, c in enumerate(CAST):
        x, y = 5 + i % 3 * 82, 5 + i // 3 * 98
        s.r(x, y, 78, 92, UI[0]); s.r(x + 1, y + 1, 76, 90, UI[3]); s.r(x + 2, y + 2, 74, 88, PAPER[2]); s.r(x + 4, y + 4, 70, 68, UI[0]); s.dither(x + 5, y + 5, 68, 66, *bg[i])
        s.star(x + 12, y + 14, 'ffffff', True); s.star(x + 66, y + 24, 'ffffff')
        p = portrait(c); o.paste(p, (x + 7, y + 7), p)
        s.t(x + 39, y + 81, f"{c['ad']} · {c['rol']}", center=True)
    return o


def moods():
    names = (('acik', 'Normal'), ('mutlu', 'Mutlu'), ('yorgun', 'Yorgun'), ('kizgin', 'Kızgın'), ('uzgun', 'Üzgün'))
    o = Image.new('RGB', (5 * 70 + 4, 2 * 84 + 4), PAPER[1]); d = ImageDraw.Draw(o)
    for j, c in enumerate((CAST[0], CAST[3])):
        for i, (m, n) in enumerate(names):
            x, y = 4 + i * 70, 4 + j * 84
            d.rectangle((x, y, x + 65, y + 65), fill=hx('6cb4ff') if not j else hx('ff9ad0'), outline=UI[0])
            p = portrait(c, m); o.paste(p, (x + 1, y + 1), p)
            yazi.draw(d, x + 33, y + 74, n, INK, True)
    return o


if __name__ == '__main__':
    def big(im, k=K):
        return im.resize((im.width * k, im.height * k), 0)
    big(portraits()).save(HERE / '1-portreler.png')
    big(moods()).save(HERE / '2-ifadeler.png')
    fs = [big(frame(i), 3) for i in range(4)]
    big(frame(0)).save(HERE / '3-ajans-ekrani.png')
    pal = fs[0].quantize(255, dither=0)
    fs = [f.quantize(palette=pal, dither=0) for f in fs]
    fs[0].save(HERE / '4-ajans-hareketli.gif', save_all=True, append_images=fs[1:], duration=260, loop=0)

"""Küçük karakterler (56x60, 14 kare) -> assets/pixel/mini.png (satır = karakter).

Katmanlar: arka saç, beden (kıyafet + yüz), ön saç, aksesuar. gardirop.py aynı
katmanları işaret renkleriyle yazar, oyun içinde boyanır.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from cizim import CLOTH, HAIR, SKIN, hx
from karakterler import cast, cevre

FW, FH, KARE = 56, 60, 14
INK = hx('2a0f3e')
# 0 duruş, 1-2 yürüme, 3 kollar yukarı, 4 sol kol, 5 sağ kol, 6 şarkı, 7 uyku,
# 8 göz kırpma, 9-10 yürüme arası, 11 tekme, 12 kalça, 13 oturma
POZ = {
    #      gövde dy, sol ayak, sağ ayak, sol kol, sağ kol, göz, ağız
    0: (0, (0, 0), (0, 0), 'in', 'in', 'ac', 'tebessum'),
    1: (-1, (-4, 0), (4, -3), 'geri', 'ileri', 'ac', 'tebessum'),
    2: (-1, (4, -3), (-4, 0), 'ileri', 'geri', 'ac', 'tebessum'),
    3: (-1, (-2, 0), (2, 0), 'yukari', 'yukari', 'mutlu', 'acik'),
    4: (0, (-3, 0), (2, -2), 'yukari', 'bel', 'ac', 'tebessum'),
    5: (0, (-2, -2), (3, 0), 'bel', 'yukari', 'ac', 'tebessum'),
    6: (0, (-1, 0), (1, 0), 'yana', 'mikrofon', 'mutlu', 'acik'),
    7: (1, (0, 0), (0, 0), 'in', 'in', 'kapali', 'duz'),
    8: (1, (0, 0), (0, 0), 'in', 'in', 'kapali', 'tebessum'),
    9: (0, (1, -2), (0, 0), 'in', 'in', 'ac', 'tebessum'),
    10: (0, (0, 0), (-1, -2), 'in', 'in', 'ac', 'tebessum'),
    11: (-1, (-9, -5), (1, 0), 'yana', 'yukari', 'mutlu', 'acik'),
    12: (1, (-4, 0), (4, 0), 'bel', 'yana', 'ac', 'acik'),
    13: (6, (-2, -5), (2, -5), 'in', 'in', 'ac', 'tebessum'),
}


class Kat:
    """Saydam katman; şekiller kendiliğinden gölgelenir ve konturlanır."""

    def __init__(self):
        self.a = np.zeros((FH, FW, 4), np.uint8)

    def boya(self, m, ramp, hi=-.38, lo=.42, kontur=True, ton=None):
        ys, xs = np.nonzero(m)
        if not len(ys):
            return
        cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
        hw, hh = max(1, (xs.max() - xs.min()) / 2), max(1, (ys.max() - ys.min()) / 2)
        p = np.pad(m, 1)
        ic = p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
        for y, x in zip(ys, xs):
            d = (x - cx) / hw * .55 + (y - cy) / hh * .6
            t = ton if ton is not None else 3 if d < hi else 1 if d > lo else 2
            if kontur and not ic[y, x]:
                t = 0
            self.a[y, x] = (*ramp[t], 255)

    def nokta(self, x, y, c):
        if 0 <= x < FW and 0 <= y < FH:
            self.a[y, x] = (*(hx(c) if isinstance(c, str) else c), 255)

    def cizgi(self, xs, ys, c):
        for x in xs:
            for y in ys:
                self.nokta(x, y, c)


def maske(f):
    im = Image.new('1', (FW, FH)); f(ImageDraw.Draw(im)); return np.array(im)


def cok(*pts):
    return maske(lambda d: d.polygon(pts, fill=1, outline=1))


def oval(*b):
    return maske(lambda d: d.ellipse(b, fill=1))


def kutu(*b):
    return maske(lambda d: d.rectangle(b, fill=1))


def uzuv(*pts, w=5):
    r = (w - 1) // 2
    return maske(lambda d: (d.line(pts, fill=1, width=w), [d.ellipse((x - r, y - r, x + r, y + r), fill=1) for x, y in pts]))


KAFA = (16, 7, 39, 30)


def sac_arka(k, st, h, f):
    dy = POZ[f][0]
    sw = {1: -1, 2: 1, 11: 2, 12: -2, 3: 0}.get(f, 0)          # saç savrulur
    uz = {'dalgali': 44, 'uzun_duz': 47, 'kahkul_uzun': 47, 'lob': 37, 'kut': 33}.get(st)
    if st == 'puf':
        k.boya(oval(9, 1 + dy, 46, 33 + dy), h); return
    if st == 'kivircik':
        m = np.zeros((FH, FW), bool)
        for x, y, r in ((15, 16, 7), (13, 25, 7), (15, 34, 6), (40, 16, 7), (42, 25, 7), (40, 34, 6), (27, 9, 9), (20, 10, 8), (35, 10, 8)):
            m |= oval(x - r + sw * (y > 28), y - r + dy, x + r + sw * (y > 28), y + r + dy)
        k.boya(m, h); return
    if uz:
        y1 = uz + dy
        m = cok((15, 16 + dy), (40, 16 + dy), (42, 28 + dy), (41 + sw, y1 - 2), (37 + sw, y1), (18 + sw, y1), (14 + sw, y1 - 2), (13, 28 + dy))
        if st == 'dalgali':
            for i, y in enumerate(range(26, uz, 6)):
                m |= oval(11 + sw * (i > 1), y - 3 + dy, 18 + sw * (i > 1), y + 4 + dy) | oval(37 + sw * (i > 1), y - 3 + dy, 44 + sw * (i > 1), y + 4 + dy)
        k.boya(m, h, lo=.1)
        for x in (18, 22, 33, 37):
            k.cizgi([x + (sw if x > 30 else 0)], range(34 + dy, y1 - 2), h[1])
        return
    if st == 'atkuyrugu':
        k.boya(cok((33, 10 + dy), (42, 8 + dy), (47, 16 + dy), (47 + sw, 30 + dy), (43 + sw * 2, 40 + dy), (40 + sw, 32 + dy), (39, 20 + dy)), h)
    if st == 'yandan':
        k.boya(cok((37, 21 + dy), (43, 22 + dy), (47 + sw, 34 + dy), (44 + sw * 2, 46 + dy), (39 + sw, 40 + dy), (37, 30 + dy)), h)
    if st == 'iki_kuyruk':
        for s in (0, 1):
            X = lambda x: (55 - x if s else x)
            k.boya(cok((X(17), 13 + dy), (X(10), 12 + dy), (X(5) + sw, 24 + dy), (X(6) + sw * 2, 41 + dy), (X(10) + sw, 43 + dy), (X(13) + sw, 30 + dy), (X(16), 22 + dy)), h)
    if st == 'iki_orgu':
        for x in (13, 42):
            for i in range(6):
                k.boya(oval(x - 3 + sw * (i > 2), 22 + i * 4 + dy, x + 3 + sw * (i > 2), 28 + i * 4 + dy), h)
            k.boya(kutu(x - 2 + sw, 46 + dy, x + 2 + sw, 48 + dy), [hx('ff4fa8')] * 5, kontur=False)
    if st == 'topuz':
        for x in (14, 41):
            k.boya(oval(x - 6, 1 + dy, x + 6, 13 + dy), h)
    if st == 'tepe_topuz':
        k.boya(oval(21, -1 + dy, 34, 11 + dy), h)
    # ense
    k.boya(cok((17, 14 + dy), (38, 14 + dy), (39, 30 + dy), (35, 33 + dy), (20, 33 + dy), (16, 30 + dy)), h, hi=-2, lo=-2)


def sac_on(k, st, h, f):
    dy = POZ[f][0]
    bas = oval(15, 5 + dy, 40, 31 + dy)
    if st == 'puf':
        bas = oval(12, 1 + dy, 43, 31 + dy)
    kak = st in ('kahkul_uzun', 'kut', 'lob', 'iki_orgu')
    m = np.zeros((FH, FW), bool)
    for x in range(FW):
        d = x - 27.5
        if kak:
            y = 17 + (x % 5 == 0)
        elif st in ('kisa', 'dagin', 'dik'):
            y = 15 + (3, 1, 0, 2, 4)[x % 5]
        else:                                                   # yandan ayrık
            y = 11 + abs(d + 4) * .62 if d > -4 else 11 + abs(d + 4) * .8
        if abs(d) > 9.5:
            y = {'kisa': 22, 'dagin': 23, 'dik': 20, 'kut': 32, 'lob': 34}.get(st, 26)
        m[:max(0, int(y + dy)), x] = 1
    m &= bas
    if st in ('kut', 'lob', 'uzun_duz', 'kahkul_uzun', 'dalgali'):
        y1 = {'kut': 32, 'lob': 36}.get(st, 40) + dy
        w = 1 if st == 'dalgali' else 0
        m |= cok((14 - w, 18 + dy), (17, 17 + dy), (18, y1 - 4), (15, y1), (13 - w, y1 - 3)) | cok((41 + w, 18 + dy), (38, 17 + dy), (37, y1 - 4), (40, y1), (42 + w, y1 - 3))
    if st == 'dik':
        for x in (18, 23, 28, 33, 37):
            m |= cok((x - 4, 9 + dy), (x + (x - 28) // 4, 0 + dy), (x + 4, 9 + dy))
    if st == 'dagin':
        for x, y in ((15, 8), (20, 3), (28, 2), (35, 3), (41, 9)):
            m |= cok((x - 3, y + 5 + dy), (x, y - 1 + dy), (x + 4, y + 6 + dy))
    if st == 'kivircik':
        for x, y in ((18, 11), (24, 8), (31, 8), (37, 11)):
            m |= oval(x - 5, y - 5 + dy, x + 5, y + 4 + dy)
    k.boya(m, h, hi=-.3, lo=.55)
    # parlama bandı ve tutamlar
    ys, xs = np.nonzero(m)
    for x in range(19, 32):
        y = int(9 + dy + ((x - 27.5) / 9) ** 2 * 3)
        if m[y, x] and m[y + 1, x] and x % 6 != 3:
            k.nokta(x, y, h[4])
            if x % 6 in (0, 1):
                k.nokta(x, y + 1, h[3])
    for x in (21, 26, 32, 36):
        for y in range(13 + dy, 17 + dy):
            if m[y, x] and m[y + 1, x]:
                k.nokta(x, y, h[1])


def el(k, x, y, sk):
    k.boya(oval(x - 2, y - 2, x + 2, y + 2), sk)


def kol(k, s, poz, dy, ust, sk, uzun):
    X = lambda x: (x if not s else 55 - x)
    om = (X(20), 35 + dy)
    ara, uc = {'in': ((16, 40), (16, 45)), 'geri': ((15, 39), (13, 43)), 'ileri': ((17, 40), (21, 43)), 'bel': ((13, 39), (18, 43)),
               'yana': ((14, 36), (8, 34)), 'yukari': ((13, 28), (12, 19)), 'mikrofon': ((14, 38), (20, 33))}[poz]
    a, u = (X(ara[0]), ara[1] + dy), (X(uc[0]), uc[1] + dy)
    k.boya(uzuv(om, a, u, w=5), sk)
    k.boya(uzuv(om, a, u, w=5) if uzun else uzuv(om, ((om[0] + a[0]) // 2, (om[1] + a[1]) // 2), w=6), ust)
    el(k, *u, sk)
    if poz == 'mikrofon':
        x, y = u
        k.cizgi(range(x, x + 2), range(y - 1, y + 4), '1f1838'); k.boya(oval(x - 2, y - 7, x + 3, y - 2), [hx(c) for c in ('3a3460', '7c7cae', 'b0b4dc', 'dcdff6', 'ffffff')])


ETEK = ('payet', 'firfir', 'elbise')
KISA_KOL = ('tisort', 'firfir', 'elbise', 'payet', 'salopet')


def beden(k, ki, c1, c2, sk, f, koyu=False):
    dy, sol, sag, kl, kr, goz, agiz = POZ[f]
    alt = c2
    ust = CL_BEYAZ if ki == 'salopet' else c1
    kd = min(dy, 1)
    # bacaklar
    for s, (fx, fy) in enumerate((sol, sag)):
        x = 24 if s == 0 else 31
        kx, ky = x + fx // 2 + (-1 if s == 0 and fx < -5 else 0), 49 + kd + fy // 2
        ax, ay = x + fx, 55 + fy
        if f == 13:
            kx, ky, ax, ay = x + (-3 if s == 0 else 3), 52, x + (-3 if s == 0 else 3), 56
        et = ki in ETEK
        k.boya(uzuv((x, 44 + dy), (kx, ky), (ax, ay), w=6), sk if et else alt)
        if et:                                                  # diz altı çizme
            k.boya(uzuv(((kx + ax) // 2, (ky + ay) // 2), (ax, ay), w=6), alt)
        elif ki in ('esofman',):
            for y in range(min(44 + dy, ay), ay - 1):
                t = (y - 44 - dy) / max(1, ay - 44 - dy); k.nokta(round(x + (ax - x) * t) + (-2 if s == 0 else 2), y, 'ffffff')
        d = -1 if s == 0 else 1
        k.boya(oval(ax - 4 + d, ay - 1, ax + 3 + d, ay + 4), [hx(c) for c in ('4a3a78', 'b0a4dc', 'dcd4f4', 'ffffff', 'ffffff')])
        k.cizgi(range(ax - 2 + d, ax + 2 + d), [ay + 3], c1[2])
    uzun = ki not in KISA_KOL
    if ki == 'pelerin':
        sw = {1: -2, 2: 2, 11: 3, 12: -3}.get(f, 0)
        k.boya(cok((20, 33 + dy), (35, 33 + dy), (43 + sw, 53 + dy), (12 + sw, 53 + dy)), c2)
    # gövde
    k.boya(cok((20, 33 + dy), (35, 33 + dy), (36, 40 + dy), (35, 46 + dy), (20, 46 + dy), (19, 40 + dy)), ust, hi=-.3)
    X, Y = 27, 33 + dy
    if ki == 'ceket':
        k.boya(cok((25, Y), (30, Y), (29, Y + 12), (26, Y + 12)), CL_BEYAZ, kontur=False)
        k.cizgi([24], range(Y, Y + 12), c1[4]); k.cizgi([31], range(Y, Y + 12), c1[1]); k.nokta(33, Y + 4, 'ffe08a'); k.nokta(34, Y + 4, 'ffe08a')
    elif ki == 'esofman':
        k.cizgi([27, 28], range(Y, Y + 12), 'ffffff'); k.cizgi(range(20, 36), [Y + 11], c1[1])
        k.cizgi([21, 34], range(Y + 3, Y + 11), 'ffffff')
    elif ki == 'payet':
        k.boya(cok((20, Y + 8), (35, Y + 8), (39, Y + 15), (16, Y + 15)), c1)
        for i in range(26):
            x, y = 19 + (i * 7) % 18, Y + 2 + (i * 5) % 12
            k.nokta(x, y, ('ffffff', c1[4], c1[1])[i % 3])
    elif ki == 'salopet':
        k.boya(cok((21, Y + 5), (34, Y + 5), (35, Y + 13), (20, Y + 13)), c1); k.cizgi([22, 33], range(Y, Y + 6), c1[2]); k.nokta(22, Y + 5, 'ffe08a'); k.nokta(33, Y + 5, 'ffe08a')
        k.cizgi(range(25, 31), [Y + 8], c1[1])
    elif ki == 'gomlek':
        k.cizgi([27], range(Y + 1, Y + 12), c1[1]); [k.nokta(28, Y + i, 'ffffff') for i in (3, 6, 9)]
        k.boya(cok((23, Y), (27, Y + 3), (27, Y)), CL_BEYAZ, kontur=False); k.boya(cok((32, Y), (28, Y + 3), (28, Y)), CL_BEYAZ, kontur=False)
    elif ki == 'tisort':
        for a, b in ((27, 3), (28, 3), (25, 5), (26, 5), (27, 5), (28, 5), (29, 5), (30, 5), (26, 6), (27, 6), (28, 6), (29, 6), (26, 7), (29, 7), (27, 4), (28, 4)):
            k.nokta(a, Y + b, 'ffffff')
    elif ki == 'firfir':
        for i, (a, b) in enumerate(((20, 35), (18, 37), (16, 39))):
            k.boya(cok((a, Y + 7 + i * 3), (b, Y + 7 + i * 3), (b + 1, Y + 11 + i * 3), (a - 1, Y + 11 + i * 3)), c1 if i % 2 == 0 else CL_BEYAZ)
        k.cizgi(range(22, 34, 2), [Y + 1], 'ffffff')
    elif ki == 'bomber':
        k.cizgi([27, 28], range(Y, Y + 10), c2[3]); k.boya(kutu(19, Y + 10, 36, Y + 13), c2); k.nokta(22, Y + 4, 'ffe08a'); k.nokta(23, Y + 4, 'ffe08a'); k.nokta(22, Y + 5, 'ffe08a')
    elif ki == 'kazak':
        for y in (Y + 4, Y + 8):
            for x in range(20, 36):
                k.nokta(x, y + (x % 2), c1[4])
        k.boya(kutu(23, Y - 1, 32, Y + 1), c1)
    elif ki == 'kapuson':
        k.boya(cok((20, Y - 1), (35, Y - 1), (33, Y + 4), (22, Y + 4)), c1); k.boya(cok((23, Y + 8), (32, Y + 8), (34, Y + 12), (21, Y + 12)), c1); k.cizgi([25, 30], range(Y + 3, Y + 7), 'ffffff')
    elif ki == 'elbise':
        k.boya(cok((21, Y + 7), (34, Y + 7), (41, Y + 17), (14, Y + 17)), c1); k.cizgi(range(21, 35), [Y + 7], c2[2])
        for x, y in ((18, 14), (23, 11), (28, 15), (33, 12), (37, 15), (25, 3), (30, 4)):
            k.nokta(x, Y + y, 'ffffff')
    elif ki == 'zirh':
        for x in (17, 34):
            k.boya(oval(x - 1, Y - 1, x + 5, Y + 5), CL_GUMUS)
        k.boya(cok((23, Y + 2), (32, Y + 2), (30, Y + 9), (25, Y + 9)), CL_GUMUS); k.cizgi([27, 28], range(Y + 4, Y + 7), '6cf0ff')
    elif ki == 'smokin':
        k.boya(cok((24, Y), (31, Y), (28, Y + 9), (27, Y + 9)), CL_BEYAZ, kontur=False); k.cizgi([26, 29], [Y + 1, Y + 2], c2[2]); k.cizgi([27, 28], [Y + 1], c2[3]); k.nokta(27, Y + 5, INK); k.nokta(22, Y + 4, 'ff74b4')
    elif ki == 'pelerin':
        k.boya(kutu(21, Y - 1, 34, Y + 2), c2); k.cizgi([27, 28], [Y, Y + 1], 'ffe08a')
    if ki not in ETEK and ki != 'salopet':
        k.cizgi(range(21, 35), [Y + 13], alt[1])
    # boyun, kollar
    k.boya(kutu(25, 29 + dy, 30, 33 + dy), sk, hi=-2, lo=-2, kontur=False)
    yuz(k, sk, dy, goz, agiz, koyu)
    for s, p in ((0, kl), (1, kr)):
        kol(k, s, p, dy, ust if ki != 'pelerin' else c1, sk, uzun)


def yuz(k, sk, dy, goz, agiz, koyu):
    k.boya(oval(15, 19 + dy, 18, 24 + dy) | oval(37, 19 + dy, 40, 24 + dy), sk)
    x0, y0, x1, y1 = KAFA
    m = oval(x0 + 1, y0 + dy, x1 - 1, y1 + dy) | cok((18, 20 + dy), (37, 20 + dy), (33, 30 + dy), (28, 32 + dy), (22, 30 + dy))
    k.boya(m, sk, hi=9, lo=.62, ton=None)
    for x in range(18, 38):                                     # saç gölgesi
        if m[17 + dy, x]:
            k.nokta(x, 17 + dy, sk[2])
    k.cizgi(range(20, 26), [28 + dy], sk[3])
    al = (5, 0, 7) if sk[3][2] == 7 and sk[3][1] < 5 else tuple(int(sk[3][i] * .55 + hx('e8586a')[i] * .45) for i in range(3))
    for x in (18, 19, 20, 35, 36, 37):
        k.nokta(x, 25 + dy, al)
        if x not in (18, 37):
            k.nokta(x, 26 + dy, al)
    for s, x in enumerate((20, 31)):
        if goz == 'ac':
            k.cizgi(range(x, x + 5), [19 + dy], INK); k.cizgi(range(x + (s == 0), x + 4 + (s == 1)), range(20 + dy, 25 + dy), INK)
            k.nokta(x - 1 if s == 0 else x + 5, 19 + dy, INK)
            o = x + (s == 0); k.cizgi([o + 1], range(20 + dy, 22 + dy), 'ffffff'); k.cizgi([o + 1, o + 2], [23 + dy], 'a86cf0'); k.cizgi([o + 2], [24 + dy], 'e0c0ff')
        elif goz == 'mutlu':
            for i, y in enumerate((22, 21, 20, 21, 22)):
                k.nokta(x + i, y + dy, INK); k.nokta(x + i, y + 1 + dy, INK) if i in (1, 2, 3) else None
        else:
            for i, y in enumerate((21, 22, 23, 22, 21)):
                k.nokta(x + i, y + dy, INK)
        k.cizgi(range(x + 1, x + 4), [16 + dy], sk[1])
    if agiz == 'acik':
        k.cizgi(range(26, 30), range(26 + dy, 29 + dy), 'a02848'); k.cizgi(range(26, 30), [26 + dy], 'ffffff'); k.nokta(27, 28 + dy, 'ff7a9a'); k.nokta(28, 28 + dy, 'ff7a9a')
    elif agiz == 'duz':
        k.cizgi(range(27, 29), [27 + dy], sk[1])
    else:
        k.cizgi(range(26, 30), [27 + dy], 'c84a6a'); k.nokta(25, 26 + dy, sk[1]); k.nokta(30, 26 + dy, sk[1])


CL_BEYAZ = [hx(c) for c in ('6a5a9a', 'c0b4e0', 'e6defa', 'ffffff', 'ffffff')]
CL_GUMUS = [hx(c) for c in ('3a3460', '7c7cae', 'b0b4dc', 'dcdff6', 'ffffff')]


def aksesuar(k, ak, c1, f):
    dy = POZ[f][0]
    if ak == 'bere':
        k.boya(cok((15, 13 + dy), (17, 5 + dy), (24, 1 + dy), (32, 1 + dy), (38, 5 + dy), (40, 13 + dy)), c1); k.boya(kutu(14, 11 + dy, 41, 14 + dy), c1); k.boya(oval(25, -3 + dy, 31, 3 + dy), CL_BEYAZ)
    elif ak == 'kurdele':
        p = [hx(c) for c in ('7a1450', 'c02a7c', 'ff4fa8', 'ff8cc8', 'ffd3ee')]
        k.boya(cok((35, 8 + dy), (30, 4 + dy), (30, 12 + dy)), p); k.boya(cok((36, 8 + dy), (42, 4 + dy), (42, 12 + dy)), p); k.boya(oval(34, 6 + dy, 38, 10 + dy), p)
    elif ak in ('kalp', 'yildiz'):
        c = 'ff4fa8' if ak == 'kalp' else 'ffe08a'
        for a, b in (((0, 0), (1, 0), (3, 0), (4, 0), (0, 1), (1, 1), (2, 1), (3, 1), (4, 1), (1, 2), (2, 2), (3, 2), (2, 3)) if ak == 'kalp' else ((2, 0), (2, 1), (0, 2), (1, 2), (2, 2), (3, 2), (4, 2), (1, 3), (2, 3), (3, 3), (1, 4), (3, 4))):
            k.nokta(34 + a, 9 + b + dy, c)
        k.nokta(35, 9 + dy, 'ffffff')
    elif ak == 'gozluk':
        for x in (19, 30):
            for a in range(7):
                for b in range(6):
                    if a in (0, 6) or b in (0, 5):
                        k.nokta(x + a, 19 + b + dy, '1f1838')
            k.nokta(x + 1, 20 + dy, 'c8f4ff')
        k.cizgi(range(26, 30), [21 + dy], '1f1838')
    elif ak == 'bant':
        for x in range(16, 40):
            y = int(8 + dy + ((x - 27.5) / 12) ** 2 * 6); k.nokta(x, y, 'ff4fa8'); k.nokta(x, y + 1, 'c02a7c'); k.nokta(x, y - 1, 'ffc2e0')
    elif ak in ('halka', 'inci'):
        for x in (16, 39):
            k.cizgi([x], range(26 + dy, 29 + dy), 'ffe08a' if ak == 'halka' else 'ffffff')
            if ak == 'halka':
                k.nokta(x + (1 if x < 28 else -1), 29 + dy, 'ffe08a')
    elif ak == 'tas':
        for x, y in ((19, 26), (20, 27), (36, 26), (35, 27)):
            k.nokta(x, y + dy, '6cf0ff' if x % 2 else 'ffffff')
    elif ak == 'mikrofon':
        k.cizgi(range(17, 22), [27 + dy], '1f1838'); k.cizgi([22, 23], [27 + dy, 28 + dy], '1f1838')


def renkler(c):
    hr, sk, c1 = HAIR[c['sac_renk']], SKIN[c['ten']], CLOTH[c['renk']]
    c2 = CLOTH[c['renk2'] if c['renk2'] != c['renk'] else 'siyah' if c['renk'] != 'siyah' else 'fusya']
    return hr, sk, c1, c2


def katmanlar(c, f):
    hr, sk, c1, c2 = renkler(c)
    ks = [Kat() for _ in range(4)]
    sac_arka(ks[0], c['sac'], hr, f)
    beden(ks[1], c['kiyafet'], c1, c2, sk, f)
    sac_on(ks[2], c['sac'], hr, f)
    ak = c['aksesuar'] or ('mikrofon' if c.get('mikrofon') else 'tas' if c.get('tas') else None)
    if ak:
        aksesuar(ks[3], ak, c1, f)
    if f in (3, 4, 5, 6):                                       # kalkan kol saçın önünde
        on = Kat(); _, _, _, kl, kr, _, _ = POZ[f]
        ust = CL_BEYAZ if c['kiyafet'] == 'salopet' else c1
        for s, p in ((0, kl), (1, kr)):
            if p in ('yukari', 'mikrofon'):
                kol(on, s, p, POZ[f][0], ust, sk, c['kiyafet'] not in KISA_KOL)
        ks.append(on)
    return [Image.fromarray(k.a, 'RGBA') for k in ks]


def mini(c, f):
    o = Image.new('RGBA', (FW, FH))
    for k in katmanlar(c, f):
        o.alpha_composite(k)
    return o


if __name__ == '__main__':
    cs = cast() + cevre()
    o = Image.new('RGBA', (FW * KARE, FH * len(cs)))
    for i, c in enumerate(cs):
        for f in range(KARE):
            o.paste(mini(c, f), (f * FW, i * FH))
    if len(sys.argv) > 1:
        v = Image.new('RGB', (FW * KARE, FH * 16), (120, 90, 200))
        for i in range(12):
            r = o.crop((0, i * 5 * FH, FW * KARE, (i * 5 + 1) * FH)); v.paste(r, (0, i * FH), r)
        for i in range(56):
            r = o.crop((0, i * FH, FW, (i + 1) * FH)); v.paste(r, (i % 14 * FW, (12 + i // 14) * FH), r)
        v.resize((v.width * 2, v.height * 2), 0).save(sys.argv[1])
    if '--yaz' in sys.argv:
        cik = Path(__file__).parents[2] / 'assets/pixel'
        o.quantize(255, method=Image.Quantize.FASTOCTREE).save(cik / 'mini.png', optimize=True)
        a = Image.new('RGBA', (FW * KARE, FH)); c = dict(sac='kut', sac_renk='kahve', ten='bugday', renk='lila', renk2='siyah', kiyafet='kazak', aksesuar=None)
        for f in range(KARE):
            a.paste(mini(c, f), (FW * f, 0))
        a.save(cik / 'anne.png', optimize=True)

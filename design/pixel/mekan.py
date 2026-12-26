"""Bütün iç mekânlar -> assets/pixel/oda_*.png ve esya_*.png (4 kare alt alta)."""
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np

from hd import DAR, GENIS, H, INK, R, YER, Sahne, pano, yaz

FX = ('ff4fa8', '6cc8ff', 'fff2a8', 'c060f0', '6cf0e0')


def bas(w, fr, duvar, zemin, led, desen=None, dc='ffffff', tip='karo'):
    s = Sahne(w, fr); s.duvar(duvar, desen, dc); s.zemin(zemin, tip); s.led(led); return s


# ── sahneler ──
def perde(s, c='pembe', y2=126):
    g = R[c]
    for k in range(2):
        for i in range(9):
            x = i * 8 if k == 0 else s.w - 8 - i * 8; h = y2 - i * 3
            s.r(x, 6, 8, h - 6, g[2]); s.r(x, 6, 2, h - 6, g[3]); s.r(x + 6, 6, 2, h - 6, g[1])
    s.r(0, 0, s.w, 15, g[2])
    for i in range(0, s.w, 26):
        s.e(i, 5, i + 27, 28, g[2], g[1]); s.e(i + 4, 9, i + 14, 20, g[3]); s.r(i + 1, 24, 25, 1, 'ffd860')
    s.r(0, 0, s.w, 5, g[1])


def seyirci(s, y, n, renk='1a0c38', boy=1):
    rng = np.random.RandomState(4)
    for i in range(n):
        x = int(i * s.w / n + rng.randint(-3, 4)); z = y + rng.randint(5) - (2 if (s.fr + i) % 4 < 2 else 0); r = 6 * boy
        z -= 8; s.e(x - r * 1.8, z + r * 1.7, x + r * 1.8, z + 40, renk); s.e(x - r, z, x + r, z + r * 2 + 2, renk); s.e(x - r + 1, z + 1, x + r - 2, z + 4, '4a2482')
        if i % 3 == 0:
            a = (-1, 0, 1, 0)[(s.fr + i) % 4]; c = FX[i % 5]; s.l((x + r + 2, z + 8, x + r + 2 + a * 3, z - 8), c, 2); s.nokta(x + r + 2 + a * 3, z - 9, 'ffffff')


def sahne(fr):
    s = Sahne(GENIS, fr); s.tara(0, 0, GENIS, 128, ('1c0e42', '3a1470', '7a1c84', 'c03a94')); sw = (-14, -5, 9, 0)[fr]
    s.r(108, 24, 240, 72, INK); s.tara(111, 27, 234, 66, ('2b1a66', '6a2494', 'e83a94')); s.yildiz(228, 58, 'fff2a8', 12 + fr % 2 * 2)
    for i in range(18):
        s.r(116 + i * 13, 90 - (i * 7 + fr * 9) % 30, 9, 2 + (i * 7 + fr * 9) % 30, FX[i % 5])
    for x in range(108, 348, 8):
        s.r(x, 24, 3, 2, 'ffffff' if (x // 8 + fr) % 2 else 'ffd860')
    s.r(0, 124, GENIS, 44, '160a34'); s.kutu(34, 122, 388, 32, 'mor'); s.tara(35, 124, 386, 10, ('b48cf0', '6a45a4'))
    for i in range(40, 416, 12):
        s.r(i, 141, 7, 4, FX[(i // 12 + fr) % 5]); s.r(i, 141, 7, 1, 'ffffff')
    for x, x2, c in ((110, 150 + sw, 'ff4fa8'), (346, 306 - sw, '4a90ff'), (228, 228 + sw, 'c090ff')):
        s.huzme(x, x2, 44, c, 126); s.isik(x2, 128, 52, 9, c, .8)
    perde(s); s.hoparlor(20, 66, 40, 88); s.hoparlor(GENIS - 60, 66, 40, 88, 'mavi'); seyirci(s, 152, 26)
    return s


def sahne_kulup(fr):
    """Küçük kulüp: alçak tavan, neon ve az seyirci."""
    s = Sahne(GENIS, fr); s.duvar(('120a34', '2c1656', '5a1c74'), 'kapitone', 'c060f0'); s.zemin(('4a2482', '1c0e42'), 'karo', '7a3cb0')
    s.yaz(176, 26, 'GECE', 'ff8cc8' if fr % 4 else 'ffd3ee', 4, 'a81c74'); s.isik(228, 40, 90, 40, 'ff4fa8', .4); s.r(164, 60, 128, 2, '6cc8ff')
    s.r(0, 0, GENIS, 9, '0c0820')
    for i, x in enumerate(range(40, 440, 62)):
        s.kutu(x, 5, 16, 10, 'koyu'); s.huzme(x + 8, x + 8 + (228 - x) // 3 + (fr - 1) * 4, 22, FX[i % 5], 126, .34, 14)
    s.kutu(12, 74, 74, 46, 'koyu'); [s.kutu(17 + i * 12, 60 + i % 2 * 3, 7, 15 - i % 2 * 3, ('pembe', 'turk', 'altin', 'lila', 'yesil', 'kirmizi')[i]) for i in range(6)]; s.kutu(8, 73, 82, 6, 'pembe')
    s.kutu(90, 122, 276, 26, 'mor')
    for i in range(96, 360, 11):
        s.r(i, 138, 5, 3, FX[(i // 11 + fr) % 5])
    s.hoparlor(370, 60, 38, 88, 'mavi'); s.e(406, 88, 440, 120, 'd4d8f4', INK); s.r(404, 100, 38, 3, 'ffd860', INK); seyirci(s, 154, 12, boy=1.2); return s


def sahne_stadyum(fr):
    s = Sahne(GENIS, fr); s.tara(0, 0, GENIS, 124, ('0c0828', '1c1048', '4a1e86', 'a02c9c')); rng = np.random.RandomState(5)
    for i in range(1500):                                       # tribünde telefon ışıkları
        x, y = rng.randint(GENIS), 34 + rng.randint(86)
        if y > 34 + 30 * np.sin(x / GENIS * np.pi):
            s.nokta(x, y, ('ff9ad0', '6cc8ff', 'fff2a8', '6a3cc8', '4a2482')[rng.randint(5)] if (i + fr) % 6 else 'ffffff')
    for k, x in enumerate((20, 420)):
        s.r(x, 0, 16, 124, '2a2050', INK); [s.l((x, y, x + 15, y + 12), '6c60a8') for y in range(0, 120, 12)]; [s.l((x + 15, y, x, y + 12), '6c60a8') for y in range(0, 120, 12)]
    s.r(20, 4, 416, 10, '2a2050', INK); [s.l((x, 5, x + 8, 13), '6c60a8') for x in range(24, 430, 10)]
    for k, x in enumerate((60, 330)):
        s.kutu(x, 24, 66, 56, 'koyu'); s.tara(x + 3, 27, 60, 50, ('e83a94', 'c060f0', '3a8af0')); s.e(x + 20, 34, x + 46, 60, 'fbcfa8', INK); s.e(x + 18, 31, x + 48, 46, '43222a'); s.r(x + 25, 48, 4, 5, INK); s.r(x + 37, 48, 4, 5, INK); s.r(x + 30, 55, 7, 2, 'a02848')
    s.kutu(20, 122, 416, 30, 'lila'); s.kutu(196, 138, 64, 30, 'lila')
    for i in range(26, 430, 10):
        s.r(i, 142, 6, 4, FX[(i // 10 + fr) % 5])
    for i, x in enumerate(range(48, 420, 45)):
        s.huzme(x, x + (fr - 1.5) * (18 if i % 2 else -18), 20, FX[i % 5], 124, .36, 14)
    for x in (140, 316):
        for q in range(26):
            s.e(x - 3 - q // 5, 118 - q * 2 - fr % 2 * 3, x + 3 + q // 5, 122 - q * 2, ('fff6c0', 'ffd860', 'f0a830')[q % 3]) if q < 14 + fr * 3 else None
    seyirci(s, 154, 34); return s


def sahne_tv(fr):
    s = Sahne(GENIS, fr); s.tara(0, 0, GENIS, 124, ('152a66', '3a3ac8', 'a04ae0', 'ff74b4'))
    for i in range(9):
        r = 150 - i * 15; s.e(228 - r, 70 - r * .6, 228 + r, 70 + r * .6, None, FX[(i + fr) % 5])
    s.yaz(166, 34, 'CANLI', 'ffffff', 4, 'e83a94'); s.isik(228, 48, 110, 40, 'ffffff', .22)
    for x in range(16, 456, 53):
        s.kutu(x, 6, 20, 13, 'koyu'); s.r(x + 3, 17, 14, 3, 'fff6c0' if (x // 53 + fr) % 4 else 'f0a830')
    s.r(0, 124, GENIS, 44, '1c0e42'); s.kutu(50, 122, 356, 26, 'beyaz')
    for i in range(56, 400, 9):
        s.r(i, 138, 6, 3, FX[(i // 9 + fr) % 5])
    for x, a in ((14, 1), (396, -1)):
        s.kutu(x, 92, 44, 28, 'koyu'); s.kutu(x + (44 if a > 0 else -13), 98, 13, 16, 'gumus'); s.r(x + 6, 96, 5, 5, 'ff3a5c' if fr % 2 else '7a1c30'); s.l((x + 22, 120, x + 8, 166), 'a4a8d0', 3); s.l((x + 22, 120, x + 36, 166), 'a4a8d0', 3)
    seyirci(s, 156, 18); return s


# ── prova ──
def ayna_duvari(s, x, y, w, h, c='seker', renk=('45309a', '8054cc', 'c6a2f4')):
    s.kutu(x, y, w, h, c); s.tara(x + 5, y + 5, w - 10, h - 10, renk); s.r(x + 5, y + h - 22, w - 10, 17, '38205e'); s.r(x + 5, y + h - 22, w - 10, 1, '9a72d6')
    for i in range(x + 16, x + w - h // 2 - 26, 74):
        s.p([(i, y + h - 6), (i + h // 2, y + 5), (i + h // 2 + 12, y + 5), (i + 12, y + h - 6)], renk[2]); s.p([(i + 18, y + h - 6), (i + h // 2 + 18, y + 5), (i + h // 2 + 22, y + 5), (i + 22, y + h - 6)], 'efdcff')
    for i in range(x + 1, x + w - 4, 12):
        on = (i // 12 + s.fr) % 2
        for q in (y + 1, y + h - 4):
            s.r(i, q, 4, 3, 'ffffff' if on else 'ff74b4')


def disko(s, x, y, r=17):
    s.r(x, 5, 1, y - r - 4, 'd4d8f4'); s.top(x, y, r, 'gumus')
    for j in range(-r + 4, r - 3, 5):
        for i in range(-r + 4, r - 3, 5):
            if i * i + j * j < (r - 3) ** 2:
                s.r(x + i, y + j, 4, 4, ('ffffff', 'ff9ad0', '8a8cc0', '9ce0ff', 'c6a2f4')[(i // 5 * 2 + j // 5 + s.fr) % 5])
    s.isik(x, y, r * 3, r * 3, 'ffc2e0', .3)
    for i in range(26):
        a, b = (i * 61 + s.fr * 11) % s.w, 14 + (i * 37) % 100
        s.r(a, b, 4, 3, ('ffc2e0', '9ce0ff', 'ffffff')[i % 3])


def pist(s, x0, x1, renk=('ff4fa8', 'c060f0', '5aa8ff', '7a34c8')):
    n = 12; cx = (x0 + x1) / 2
    for j in range(3):
        y, y2 = YER + 4 + j * 13, YER + 16 + j * 13; k, k2 = 1 + j * .07, 1 + (j + 1) * .07
        for i in range(n):
            a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n; f = lambda v, z: cx + (v - cx) * z; c = renk[(i * 3 + j * 2 + s.fr) % 4]
            s.p([(f(a, k), y), (f(b, k) - 1, y), (f(b, k2) - 1, y2), (f(a, k2), y2)], c, INK); s.l((f(a, k) + 2, y + 1, f(b, k) - 5, y + 1), 'ffffff')


def prova(fr):
    s = bas(GENIS, fr, ('38146c', '7a24a4', 'd04ab0'), ('4a2482', '1c0e42'), 'ff4fa8', 'nokta', 'ff9ad0'); ayna_duvari(s, 92, 20, 272, 92); pist(s, 84, 372)
    disko(s, 228, 28); s.hoparlor(16, 60, 44, 92); s.hoparlor(GENIS - 60, 60, 44, 92, 'mavi'); return s


def prova_mahalle_vokal(fr):
    """Müzik evi: sıcak duvar, piyano ve mikrofon."""
    s = bas(GENIS, fr, ('a85a20', 'f0a830', 'ffd860'), ('b48cf0', '6a45a4'), 'ffffff', 'panel', 'ffffff', 'serit'); s.pencere(18, 22, 84, 56, bol=2, tohum=4)
    s.yaz(352, 22, 'MÜZİK', 'e83a94', 2, 'ffc2e0'); s.tablo(360, 46, 34, 36, '3a8af0', 'c060f0', 'dalga'); s.tablo(404, 50, 30, 32, 'ff74b4', 'ffd860')
    s.r(128, 70, 106, 16, '2a2050', INK); s.r(128, 86, 106, 32, '45309a', INK)
    for i in range(20):
        s.r(132 + i * 5, 90, 4, 12, 'ffffff', INK)
        if i % 7 not in (2, 6):
            s.r(135 + i * 5, 90, 3, 7, '120a34')
    s.r(284, 58, 2, 70, 'd4d8f4', INK); s.e(278, 48, 292, 62, '6c60a8', INK); s.r(272, 128, 26, 3, '6c60a8', INK)
    [s.r(x + (fr % 2), 52 - (x % 12), 3, 3, 'e83a94') for x in (150, 180, 214)]
    s.bitki(20, 116); s.yansit(g=.16); return s


def prova_mahalle_rap(fr):
    """Yeraltı atölyesi: koyu duvar, grafiti ve hoparlör kuleleri."""
    s = bas(GENIS, fr, ('1c0e42', '2b1a66', '45309a'), ('5a34a0', '2a2050'), '6cf0e0', 'panel', 'ffffff', 'serit')
    s.yaz(120, 26, 'RAP', '6cf0e0', 4, '1c6a80'); s.yaz(210, 48, 'ATÖLYE', 'ff4fa8', 2, '7a1c5a')
    for x in (26, 394):
        for y, r in ((58, 12), (96, 18)):
            s.r(x, y - r - 4, 40, r * 2 + 8, '120a34', INK); s.e(x + 20 - r, y - r, x + 20 + r, y + r, '45309a', INK); s.e(x + 14, y - 6 + fr % 2, x + 26, y + 6 + fr % 2, '6cf0e0', INK)
    s.masa(296, 112, 66, 34, 'mor'); s.kutu(304, 94, 48, 19, 'koyu'); [s.top(x, 104, 7 + fr % 2, 'pembe') for x in (314, 342)]
    s.yansit(g=.16); return s


def prova_mahalle(fr):
    """Mahalle kursu: sade salon, bar demiri, eski kasetçalar."""
    s = bas(GENIS, fr, ('2450b4', '4aa0f0', 'a8e4fc'), ('b48cf0', '6a45a4'), 'ffffff', 'panel', 'ffffff', 'serit'); s.pencere(18, 22, 84, 56, bol=2, tohum=3); ayna_duvari(s, 124, 26, 226, 84, 'beyaz', ('6cc8ff', 'a8e4fc', 'e0ffff'))
    s.r(120, 86, 234, 3, 'f0a830', INK); [s.r(x, 84, 4, 9, 'd4d8f4', INK) for x in (130, 236, 340)]
    s.yaz(376, 24, 'DANS', 'e83a94', 2, 'ffc2e0'); s.tablo(374, 44, 30, 38, 'ffd860', 'ff74b4'); s.tablo(412, 48, 30, 34, 'c060f0', '3a8af0', 'dalga')
    s.masa(376, 112, 66, 34, 'pembe'); s.kutu(384, 94, 48, 19, 'koyu'); [s.top(x, 104, 7 + fr % 2, 'pembe') for x in (394, 422)]; s.r(402, 98, 12, 5, 'fff2a8' if fr % 2 else 'f0a830')
    s.bitki(20, 116); s.yansit(g=.16); return s


def prova_kule(fr):
    """Büyük ajansın salonu: şehre bakan cam ve ışık çizgileri."""
    s = bas(GENIS, fr, ('0e0828', '2b1a66', '5a34a0'), ('6a45a4', '1c0e42'), '6cf0ff'); s.pencere(60, 14, 336, 98, 'gumus', 6, tohum=11, sik=1.4)
    for i, x in enumerate((10, 34, 412, 436)):
        s.r(x, 14, 6, 102, FX[(i + fr) % 4]); s.r(x + 1, 14, 2, 102, 'ffffff'); s.isik(x + 3, 70, 26, 70, FX[(i + fr) % 4], .25)
    pist(s, 84, 372, ('6cf0ff', '3a8af0', 'c060f0', '45309a')); s.isik(228, 145, 170, 24, '6cc8ff', .22); return s


# ── stüdyolar ──
def konsol(s, x, y, w):
    s.kutu(x, y, w, 46, 'mor', golge=True); s.p([(x - 3, y + 8), (x + 6, y - 6), (x + w - 6, y - 6), (x + w + 3, y + 8)], '2a2050', INK)
    for i in range((w - 14) // 8):
        s.r(x + 8 + i * 8, y - 4, 1, 10, '6c60a8'); s.r(x + 6 + i * 8, y - 3 + (i * 7 + s.fr * (i % 3)) % 8, 5, 3, ('ff4fa8', 'fff2a8', '6cf0e0', 'ffffff')[(i + s.fr // 2) % 4])
    [s.r(x + 8 + i * 9, y + 15, 5, 2, 'b48cf0') for i in range((w - 14) // 9)]


def akustik(s, x, y, n, m, c='mor'):
    g = R[c]
    for j in range(m):
        for i in range(n):
            a, b = x + i * 24, y + j * 22; s.r(a, b, 23, 21, g[1], g[0])
            for q in range(4):
                (s.r(a + 2, b + 2 + q * 5, 19, 3, g[2 + (q == 0)]) if (i + j) % 2 else s.r(a + 2 + q * 5, b + 2, 3, 17, g[2 + (q == 0)]))


def mikrofon(s, x, y=66):
    s.r(x, y + 26, 3, 156 - y - 26, 'a4a8d0', INK); s.r(x - 10, 154, 23, 4, '6c6c9c', INK); s.kutu(x - 6, y, 15, 25, 'gumus'); [s.r(x - 4, y + 4 + q * 4, 11, 1, '6c6c9c') for q in range(3)]; s.r(x - 4, y + 17, 11, 5, 'e83a94'); s.e(x - 13, y + 1, x - 7, y + 23, None, 'd4d8f4')


def notalar(s, x, y, n=3):
    for k in range(n):
        a, b = x + k * 24 + (s.fr + k) % 2 * 2, y - (s.fr * 3 + k * 5) % 14; c = FX[k % 5]; s.r(a, b, 3, 13, c); s.r(a, b, 11, 3, c); s.r(a + 9, b, 3, 11, c); s.e(a - 5, b + 10, a + 3, b + 16, c); s.e(a + 4, b + 8, a + 12, b + 14, c)


def studyo(fr, w=DAR):
    s = bas(w, fr, ('2a0f6c', '5a24a8', '8a3cc8'), ('45309a', '1a1236'), 'c060f0'); akustik(s, 106, 20, (w - 112) // 24, 3)
    s.ekran(14, 38, 84, 48); konsol(s, 10, 98, 92); mikrofon(s, w - 22, 68); notalar(s, 128, 52, 2); s.isik(56, 62, 60, 46, 'ff74b4', .22); return s


def studyo_ev(fr):
    """İlk stüdyo: yorgan asılı duvar, eski bilgisayar."""
    s = bas(GENIS, fr, ('5a2478', 'a844a8', 'f08cc8'), ('6a45a4', '2b1a66'), 'ffd860', 'cizgi', 'ffc2e0', 'hali'); s.pencere(20, 20, 64, 48, tohum=6)
    s.kutu(216, 14, 220, 102, 'lila')
    for j in range(5):
        for i in range(11):
            a, b = 217 + i * 20, 15 + j * 20; s.r(a, b, 19, 19, ('9a72d6', 'c6a2f4', 'ff9ad4', '6cc8ff')[(i * 3 + j * 5) % 4]); s.yildiz(a + 9, b + 9, 'ffffff', 1)
    s.r(212, 11, 228, 3, 'd4d8f4', INK); s.masa(18, 106, 130, 44); s.ekran(30, 70, 56, 38, 'iz'); s.kutu(96, 84, 16, 24, 'koyu'); s.top(104, 98, 5, 'pembe'); s.kutu(120, 98, 18, 9, 'altin'); s.kutu(52, 108, 20, 3, 'beyaz')
    mikrofon(s, 332, 62); s.lamba(176, 78, 76); s.ampuller(226, 22, 13); notalar(s, 268, 58, 2); s.bitki(400, 120); return s


def studyo_neon(fr):
    s = bas(GENIS, fr, ('0e0828', '1c1048', '45309a'), ('2b1a66', '0c0820'), '6cf0ff'); akustik(s, 8, 20, 5, 4, 'gece')
    s.kutu(140, 18, 176, 84, 'gumus'); s.tara(146, 24, 164, 72, ('1a7aa0', '38b8d8', '84ecf4')); s.p([(160, 95), (214, 24), (230, 24), (176, 95)], 'a8f4fc'); s.r(224, 60, 2, 36, '2e2a50'); s.kutu(218, 42, 14, 20, 'gumus')
    s.yaz(338, 28, 'KAYIT', 'ff4f6c' if fr % 4 < 3 else '7a1c30', 2, '4c0c28'); s.isik(372, 34, 60, 26, 'ff4f6c', .4 if fr % 4 < 3 else .1); [s.plak(344 + i * 32, 68, 13, ('altin', 'gumus', 'pembe')[i]) for i in range(3)]
    s.ekran(152, 74, 66, 38, 'iz'); s.ekran(224, 74, 66, 38); konsol(s, 144, 114, 156); s.hoparlor(104, 66, 28, 50); s.hoparlor(324, 88, 28, 50, 'mavi')
    for i, x in enumerate((372, 396, 420)):                     # gitarlar
        g = R[('pembe', 'altin', 'turk')[i]]; s.r(x + 7, 88, 4, 34, '43222a', INK); s.e(x, 116, x + 18, 136, g[2], INK); s.e(x + 2, 108, x + 16, 122, g[2], INK); s.e(x + 3, 118, x + 10, 128, g[4]); s.e(x + 6, 118, x + 12, 124, INK)
    s.isik(222, 100, 120, 50, 'ff74b4', .2); return s


def studyo_kule(fr):
    """Ünlü olunca: gökdelende, altın plaklı stüdyo."""
    s = bas(GENIS, fr, ('4a1250', 'a8287c', 'ff8cc0'), ('8a2c7c', '3a0f3e'), 'ffd860', 'kapitone', 'ffd3ee'); s.pencere(14, 16, 190, 78, 'altin', 3, tohum=21, sik=1.6)
    [s.plak(240 + i * 40, 36 + i % 2 * 6, 16, ('altin', 'gumus', 'altin', 'pembe', 'altin')[i]) for i in range(5)]
    s.ekran(238, 62, 88, 44, 'iz'); s.ekran(332, 62, 70, 44); konsol(s, 232, 110, 178); s.kanepe(18, 94, 112, 'beyaz', ('pembe', 'altin')); s.kutu(146, 112, 62, 8, 'koyu', golge=True); [s.r(148 + i * 5, 119, 4, 8, 'ffffff', INK) for i in range(12)]; s.r(152, 127, 4, 28, '1a1236'); s.r(196, 127, 4, 28, '1a1236')
    s.lamba(436, 64, 92); s.isik(320, 90, 110, 50, 'ffd860', .16); s.yansit(g=.24); return s


# ── ofis ──
def rafli(s, x, y, w, h, n=3):
    s.kutu(x, y, w, h, 'beyaz', golge=True); rh = (h - 4) // n; rng = np.random.RandomState(x)
    for j in range(n):
        b = y + 3 + j * rh; s.r(x + 3, b, w - 6, rh - 3, 'b48cf0'); s.r(x + 3, b, w - 6, 2, '6a45a4'); a = x + 5
        while a < x + w - 8:
            k, t = rng.randint(3, 6), rng.randint(rh // 2, rh - 5); c = R[('pembe', 'mavi', 'altin', 'mor', 'yesil', 'seker')[rng.randint(6)]]
            if rng.rand() < .08:
                s.top(a + 4, b + rh - 9, 4, 'altin'); a += 11; continue
            s.r(a, b + rh - 3 - t, k, t, c[2]); s.r(a, b + rh - 3 - t, 1, t, c[3]); a += k + (rng.rand() < .2) * 4


def ofis(fr, w=DAR):
    s = bas(w, fr, ('a82a80', 'f060a8', 'ffb4d8'), ('9a3a8c', '4a1450'), 'fff2a8', 'cizgi', 'ffd3ee'); s.pencere(62, 22, 62, 50, tohum=9); rafli(s, 10, 56, 42, 94)
    for i, (a, b, c) in enumerate(((148, 34, 'altin'), (182, 40, 'gumus'), (158, 62, 'pembe'))):
        s.plak(a, b, 13, c)
    s.kutu(w - 92, 106, 84, 44, 'gumus', golge=True); s.kutu(w - 96, 101, 92, 8, 'beyaz'); s.yildiz(w - 50, 130, 'e83a94', 7); s.kutu(w - 44, 78, 32, 24, 'seker'); s.r(w - 40, 82, 24, 14, 'ffffff'); s.yildiz(w - 28, 89, 'ff4fa8' if fr % 2 else 'ff9ad0', 3); s.kutu(w - 86, 93, 24, 9, 'lila'); s.kutu(w - 84, 87, 20, 7, 'mavi'); return s


def ofis_buyuk(fr):
    """Ajans başkanının odası."""
    s = bas(GENIS, fr, ('5a1464', 'b83490', 'ff9cc8'), ('7a2478', '2c0c3a'), 'ffd860', 'panel', 'ffd3ee'); s.pencere(136, 16, 184, 80, 'altin', 3, tohum=14, sik=1.5); rafli(s, 14, 34, 56, 116, 4); [s.plak(92, 34 + i * 34, 14, ('altin', 'gumus', 'pembe')[i]) for i in range(3)]
    s.kutu(262, 112, 150, 42, 'lila', golge=True); s.kutu(256, 106, 162, 9, 'beyaz'); s.yildiz(336, 134, 'ffd860', 9); s.ekran(356, 74, 44, 32, 'iz'); s.kutu(272, 98, 40, 9, 'beyaz'); s.kutu(275, 94, 34, 6, 'pembe'); s.kutu(324, 96, 12, 11, 'altin'); s.kutu(196, 100, 34, 54, 'pembe', golge=True); s.kutu(192, 94, 42, 26, 'pembe')
    s.bitki(424, 118, saksi='altin'); [s.tablo(340 + i * 36, 22, 28, 36, ('ff74b4', '6cc8ff', 'ffd860')[i], '8054cc', 'kisi') for i in range(3)]; s.yansit(g=.22); return s


# ── yatakhane ──
def ranza(s, x, y, w, c, o1, o2):
    s.karart(x - 4, 150, w + 8, 12, .5); [s.kutu(a, y - 8, 6, 158 - y, c) for a in (x, x + w - 6)]
    for b, o in ((y + 14, o1), (y + 60, o2)):
        s.kutu(x + 4, b, w - 8, 8, 'beyaz'); s.kutu(x + 4, b + 7, w - 8, 8, c); s.e(x + 8, b - 9, x + 32, b + 3, 'ffffff', R['beyaz'][0]); s.kutu(x + 30, b - 5, w - 38, 12, o); s.r(x + 31, b - 4, w - 40, 3, R[o][4])
    for q in range(y + 26, 150, 11):
        s.r(x + w + 1, q, 12, 3, R[c][3], INK)
    s.r(x + w + 1, y, 2, 152 - y, R[c][1]); s.r(x + w + 12, y, 2, 152 - y, R[c][1])


def yatakhane(fr, w=DAR):
    s = bas(w, fr, ('45309a', '7c6cdc', 'c6b4fc'), ('8a74d8', '3a2a7c'), '9ce0ff', 'nokta', 'ffffff', 'hali'); s.pencere(w - 62, 24, 50, 46, tohum=4); s.ampuller(10, 30, (w - 82) // 16)
    s.yatak(8, 88, 134, 'pembe', 'lila'); s.kutu(w - 48, 116, 36, 34, 'beyaz', golge=True); s.r(w - 34, 131, 8, 2, 'e83a94'); s.r(w - 32, 101, 4, 16, 'a4a8d0', INK); s.p([(w - 42, 101), (w - 37, 84), (w - 23, 84), (w - 18, 101)], 'ff74b4', INK); s.isik(w - 30, 98, 44, 40, 'ffc2e0', .4); return s


def yatakhane_buyuk(fr):
    """Stajyer yatakhanesi: iki ranza, dolaplar, ayna."""
    s = bas(GENIS, fr, ('3a2a8c', '6a5cd0', 'b4a4f8'), ('7a64cc', '2b1a66'), '9ce0ff', 'nokta', 'ffffff', 'hali'); s.pencere(196, 20, 66, 52, tohum=4); ranza(s, 8, 34, 92, 'pembe', 'lila', 'turk'); ranza(s, 336, 34, 92, 'mavi', 'seker', 'altin')
    for i, c in enumerate(('pembe', 'lila', 'turk')):
        s.kutu(128 + i * 22, 82, 22, 70, c, golge=True); s.r(144 + i * 22, 112, 2, 9, 'ffffff'); [s.r(133 + i * 22, 88 + q * 4, 10, 1, R[c][1]) for q in range(3)]
    s.kutu(272, 70, 42, 82, 'altin'); s.tara(276, 74, 34, 74, ('6cc8ff', 'c8f4ff')); s.l((280, 120, 302, 82), 'ffffff', 3); s.ampuller(108, 14, 14); s.kutu(108, 146, 22, 13, 'pembe'); s.isik(228, 150, 120, 20, 'ffc2e0', .18); return s


# ── kafeler ──
def tezgah(s, x, y, w, c='pembe'):
    s.karart(x - 4, y + 48, w + 8, 12, .45); g = R[c]; s.kutu(x, y, w, 54, c)
    for i in range(x + 6, x + w - 8, 20):
        s.r(i, y + 6, 10, 46, g[3]); s.r(i, y + 6, 2, 46, g[4])
    s.kutu(x - 4, y - 6, w + 8, 10, 'beyaz')


def vitrin(s, x, y, w):
    s.kutu(x, y, w, 26, 'gumus'); s.r(x + 3, y + 3, w - 6, 20, 'c8f4ff'); s.r(x + 3, y + 13, w - 6, 1, 'a4a8d0')
    for i in range((w - 8) // 13):
        c = R[('pembe', 'altin', 'seker', 'mor')[i % 4]]; a = x + 6 + i * 13; s.p([(a, y + 12), (a + 9, y + 12), (a + 9, y + 7)], c[3], c[1]); s.e(a, y + 16, a + 9, y + 22, c[2], c[1]); s.nokta(a + 4, y + 15, 'ff3a5c')
    s.l((x + 5, y + 20, x + 20, y + 4), 'ffffff')


def makine(s, x, y):
    s.kutu(x, y, 34, 32, 'gumus'); s.r(x + 4, y + 5, 26, 7, 'e83a94', INK); s.r(x + 6, y + 7, 4, 3, 'fff2a8' if s.fr % 2 else '6cf0e0'); s.r(x + 10, y + 14, 4, 6, INK); s.r(x + 22, y + 14, 4, 6, INK); s.kutu(x + 8, y + 22, 9, 9, 'beyaz')
    for k in range(3):
        s.r(x + 9 + k * 6 + (s.fr + k) % 2 * 2, y - 8 - (s.fr + k) % 3 * 2, 2, 6, 'ffffff')


def fincan(s, x, y, c1='ff4fa8', c2='ffe0f2', k=1):
    for c, w in ((c1, 5 * k), (c2, 2 * k)):
        s.l([(x, y), (x, y + 20 * k), (x + 6 * k, y + 27 * k), (x + 26 * k, y + 27 * k), (x + 32 * k, y + 20 * k), (x + 32 * k, y), (x, y)], c, w); s.l([(x + 32 * k, y + 5 * k), (x + 41 * k, y + 5 * k), (x + 41 * k, y + 16 * k), (x + 32 * k, y + 18 * k)], c, w)
    s.isik(x + 18, y + 12, 46, 36, c1, .4)


def kafe(fr, w=DAR):
    s = bas(w, fr, ('1a4aa4', '3a9cec', 'a4e4ff'), ('3a7ae0', '1c2f74'), 'ff9ad0', 'cizgi', 'c8f4ff'); s.kutu(14, 24, 84, 46, 'beyaz'); s.tara(18, 28, 76, 38, ('e83a94', 'ff9ad0')); s.yaz(26, 33, 'KAFE', 'ffffff', 2, 'a81c74')
    [s.e(24 + i * 22, 52, 36 + i * 22, 63, ('fff2a8', 'c060f0', '6cf0e0')[(i + fr // 2) % 3], INK) for i in range(3)]
    fincan(s, w - 78, 32); tezgah(s, w - 106, 104, 100); makine(s, w - 46, 66); vitrin(s, w - 104, 72, 52); s.bitki(8, 118); return s


def masali(s, x, y=112, c='beyaz'):
    s.karart(x - 2, y + 34, 50, 11, .4); s.r(x + 20, y + 5, 5, 34, 'a4a8d0', INK); s.r(x + 12, y + 37, 21, 4, '6c6c9c', INK); s.e(x, y, x + 46, y + 11, R[c][3], INK); s.e(x + 4, y + 1, x + 40, y + 7, R[c][4]); s.kutu(x + 12, y - 5, 9, 9, 'pembe'); s.kutu(x + 28, y - 7, 8, 12, 'turk')


def kafe_neon(fr):
    """Çalıştığın kafe."""
    s = bas(GENIS, fr, ('1a4aa4', '3a9cec', 'a4e4ff'), ('3a7ae0', '1c2f74'), 'ff9ad0', 'cizgi', 'c8f4ff'); s.pencere(16, 20, 124, 72, bol=2, tohum=8); s.kutu(160, 22, 96, 52, 'beyaz'); s.tara(164, 26, 88, 44, ('e83a94', 'ff9ad0')); s.yaz(178, 32, 'KAFE', 'ffffff', 2, 'a81c74')
    [s.e(172 + i * 24, 52, 186 + i * 24, 66, ('fff2a8', 'c060f0', '6cf0e0')[(i + fr // 2) % 3], INK) for i in range(3)]
    fincan(s, 290, 26); tezgah(s, 268, 104, 176); makine(s, 384, 66); vitrin(s, 276, 72, 96)
    for x in (300, 352, 404):
        s.r(x + 6, 5, 1, 14, INK); s.p([(x, 30), (x + 3, 19), (x + 11, 19), (x + 14, 30)], 'ffd860', INK); s.isik(x + 7, 34, 26, 30, 'fff2a8', .3)
    masali(s, 26); s.bitki(152, 118); s.yansit(g=.14); return s


def kafe_kitap(fr):
    """Kitaplı, loş ve sessiz."""
    s = bas(GENIS, fr, ('2c1656', '6a2c94', 'c060b8'), ('5a34a0', '1c0e42'), 'ffd860', 'cizgi', 'b48cf0', 'hali'); [rafli(s, 10 + i * 74, 24, 66, 126, 5) for i in range(2)]; rafli(s, 384, 24, 64, 126, 5)
    s.pencere(170, 18, 84, 62, tohum=15); s.kanepe(268, 96, 104, 'pembe'); s.tablo(274, 28, 34, 40, 'ff74b4', '45309a', 'kisi'); s.tablo(318, 34, 46, 30, 'ffd860', 'e83a94', 'dalga'); masali(s, 182, 112, 'seker'); s.lamba(256, 72, 84); s.kutu(196, 100, 16, 5, 'mavi'); s.e(300, 86, 322, 98, 'f0a830', INK); s.e(316, 82, 328, 93, 'f0a830', INK); s.nokta(319, 87, INK); s.nokta(324, 87, INK); return s


def kafe_sahil(fr):
    s = Sahne(GENIS, fr); s.tara(0, 0, GENIS, 82, ('5a24a0', 'c03aa4', 'ff7a9c', 'ffd860')); s.e(196, 36, 260, 100, 'fff6c0', 'ffd860'); s.isik(228, 68, 150, 60, 'ffd860', .4); s.tara(0, 80, GENIS, 40, ('ff9ad0', '5a7af0', '2440a0'))
    for i in range(34):
        x = (i * 67 + fr * 5) % GENIS; s.r(x, 84 + i * 11 % 34, 8 + i % 4 * 5, 1, 'ffffff' if i % 3 else 'fff2a8')
    [s.r(214 + (i * 7 + fr * 3) % 28, 84 + i * 4, 16 - i, 2, 'fff6c0') for i in range(8)]
    x = 60 + fr; s.p([(x, 92), (x + 34, 92), (x + 28, 99), (x + 6, 99)], 'ffffff', INK); s.p([(x + 16, 68), (x + 16, 90), (x + 32, 90)], 'ff74b4', INK)
    s.tara(0, 118, GENIS, 50, ('c6a2f4', '6a45a4'))
    for y in (124, 134, 148):
        s.r(0, y, GENIS, 1, '45309a')
    for x in range(6, GENIS, 50):
        s.kutu(x, 96, 6, 26, 'beyaz')
    s.r(0, 100, GENIS, 3, 'f6eeff', INK); s.r(0, 0, GENIS, 14, 'ff74b4')
    for i in range(0, GENIS, 24):
        s.r(i, 0, 12, 14, 'ffffff'); s.e(i, 8, i + 11, 20, 'ffffff', INK); s.e(i + 12, 8, i + 23, 20, 'ff74b4', INK)
    s.r(0, 0, GENIS, 12, 'ff74b4'); [s.r(i, 0, 12, 13, 'ffffff') for i in range(0, GENIS, 24)]; s.ampuller(8, 22, 28); masali(s, 40); masali(s, 362)
    for x, c in ((380, 'pembe'), (56, 'turk')):
        s.r(x + 3, 58, 3, 56, 'd4d8f4', INK); s.p([(x - 34, 62), (x + 4, 40), (x + 42, 62)], R[c][2], INK); s.p([(x - 10, 62), (x + 4, 41), (x + 18, 62)], R[c][4], INK)
    return s


def kafe_cati(fr):
    s = Sahne(GENIS, fr); s.sehir(0, 0, GENIS, 122, sik=1.5, tohum=31); s.e(368, 14, 398, 44, 'fff6c0', 'ffd860'); s.isik(383, 29, 44, 44, 'fff2a8', .3); s.zemin(('8054cc', '2b1a66'), 'karo', 'b48cf0')
    for x in range(0, GENIS, 76):
        s.kutu(x, 88, 5, 34, 'gumus')
    a = np.array(s.im); a[92:118, :, :3] = a[92:118, :, :3] * .6 + np.array((108, 200, 255)) * .4; s._koy(a); s.r(0, 90, GENIS, 3, 'ffffff', INK)
    s.ampuller(4, 26, 29, sark=9); s.yaz(150, 44, 'TERAS', 'ff8cc8' if fr % 4 else 'ffd3ee', 3, 'a81c74'); s.isik(200, 54, 90, 34, 'ff4fa8', .35); tezgah(s, 330, 108, 110, 'turk'); [s.kutu(342 + i * 15, 84 + i % 2 * 4, 9, 19 - i % 2 * 4, ('pembe', 'altin', 'lila', 'yesil', 'kirmizi', 'mavi')[i]) for i in range(6)]
    masali(s, 38); s.tabure(20, 130); s.tabure(80, 130, 'turk'); s.bitki(268, 116, saksi='altin'); s.bitki(292, 120, saksi='altin'); return s


def kafe_oyun(fr):
    """Atari salonu ve boba."""
    s = bas(GENIS, fr, ('12083a', '3a1470', '8a24a0'), ('45309a', '0e0828'), '6cf0e0', 'dalga', 'ff4fa8'); s.yaz(20, 22, 'ATARİ', '84ecf4' if fr % 4 else 'e0ffff', 4, '1a7aa0'); s.isik(76, 36, 100, 40, '38b8d8', .35)
    for i, c in enumerate(('pembe', 'mavi', 'altin')):
        x = 14 + i * 50; s.karart(x - 3, 148, 48, 12, .5); s.kutu(x, 60, 40, 94, c); s.r(x + 3, 63, 34, 11, INK); s.r(x + 6, 66, 28, 4, FX[(i + fr) % 5]); s.ekran(x + 4, 77, 32, 28, 'dalga'); s.kutu(x - 2, 108, 44, 9, 'koyu'); s.r(x + 6, 103, 2, 7, 'd4d8f4'); s.top(x + 7, 102, 3, 'kirmizi'); [s.r(x + 20 + q * 6, 111, 4, 3, FX[(q + fr) % 5]) for q in range(3)]; s.yildiz(x + 20, 134, R[c][4], 6)
    s.kutu(330, 22, 112, 50, 'koyu'); [s.r(336 + i * 26, 28, 20, 26, R[c][1], R[c][3]) for i, c in enumerate(('pembe', 'turk', 'altin', 'lila'))]
    for i, c in enumerate(('pembe', 'turk', 'altin', 'lila')):
        s.p([(341 + i * 26, 34), (351 + i * 26, 34), (349 + i * 26, 50), (343 + i * 26, 50)], R[c][3], INK); [s.r(344 + i * 26 + q * 2, 47 - q % 2 * 2, 1, 1, INK) for q in range(3)]; s.r(346 + i * 26, 29, 1, 6, 'ffffff'); s.r(337 + i * 26, 60, 18, 3, 'ffffff')
    tezgah(s, 326, 104, 118, 'lila'); [s.kutu(338 + i * 24, 84, 11, 15, ('seker', 'turk', 'altin', 'pembe')[i]) for i in range(4)]; s.kutu(182, 84, 60, 70, 'seker', golge=True); s.tara(187, 90, 50, 38, ('6cc8ff', 'e0ffff')); [s.top(194 + i * 9, 122 - i % 2 * 5, 5, ('pembe', 'altin', 'lila', 'turk', 'yesil')[i]) for i in range(5)]; s.r(210 + (fr - 1) * 4, 90, 2, 12, INK); s.r(205 + (fr - 1) * 4, 102, 12, 3, 'd4d8f4', INK); s.tabure(276, 128); s.tabure(300, 130, 'turk'); return s


def park(fr):
    s = Sahne(GENIS, fr); s.tara(0, 0, GENIS, 112, ('3a5ad8', '7a8cf4', 'd4a4f4', 'ffc2e0'))
    for x, y, w in ((40, 22, 60), (180, 12, 80), (340, 28, 70)):
        x = (x + fr) % GENIS; [s.e(x + i * w // 4, y + abs(i - 1.5) * 4, x + i * w // 4 + w // 2, y + 20, 'fff0fa') for i in range(4)]
    rng = np.random.RandomState(3); [s.r(i * 20, 96 - rng.randint(12, 44), 18, 60, 'a08ce8') for i in range(23)]
    s.tara(0, 104, GENIS, 64, ('5ce0c4', '22a89c', '14707c')); s.p([(130, 168), (200, 116), (250, 116), (330, 168)], 'efdcff'); s.p([(150, 168), (208, 116), (214, 116), (166, 168)], 'ffffff')
    for x, k in ((24, 1), (92, 0), (350, 0), (408, 1)):           # kiraz ağaçları
        s.karart(x - 26, 134 + k * 8, 64, 12, .35); s.kutu(x, 88, 9, 52 + k * 8, 'mor'); [s.e(x + a, b, x + a + 34, b + 28, R['pembe'][c], None) for a, b, c in ((-30, 60, 2), (6, 58, 2), (-14, 40, 3), (-22, 54, 3), (2, 50, 3), (-8, 44, 4))]
        [s.r(x - 26 + (i * 13) % 56, 46 + (i * 19) % 38, 3, 2, 'ffffff') for i in range(9)]
    [s.r((i * 83 + fr * 6) % GENIS, (i * 47 + fr * 7) % 160, 3, 2, 'ffc2e0') for i in range(22)]
    s.karart(270, 144, 62, 10, .35); s.kutu(268, 118, 62, 8, 'altin'); s.kutu(268, 106, 62, 7, 'altin'); s.r(274, 126, 4, 22, INK); s.r(320, 126, 4, 22, INK); s.r(142, 62, 3, 88, 'd4d8f4', INK); s.top(143, 60, 8, 'altin'); s.isik(143, 60, 40, 40, 'fff6c0', .35); return s


# ── evler ──
def ev(fr, n):
    if n == 0:
        s = bas(GENIS, fr, ('241c4c', '3f3870', '5c5494'), ('45407c', '1a1438'), '6a62a8', 'panel', '8a82b8'); s.pencere(24, 16, 62, 26, 'gumus', tohum=2, sik=.4)
        s.r(0, 48, GENIS, 9, '8a82b8', INK); s.r(0, 50, GENIS, 2, 'c0b8e8'); [s.kutu(x, 44, 11, 17, 'gumus') for x in (118, 300, 424)]
        s.r(304, 62 + fr * 18, 2, 6, '9ce0ff') if fr < 3 else s.e(296, 126, 314, 131, '6a62c8', '9ce0ff')
        for p in ([(196, 66), (204, 78), (198, 88), (208, 100)], [(204, 78), (214, 84)]):
            s.l(p, '1a1438')
        s.kutu(246, 122, 30, 28, 'lila', golge=True); s.r(247, 134, 28, 2, 'ff74b4'); s.yatak(8, 88, 130, 'mor', 'lila', 'gumus'); s.r(330, 6, 1, 20, INK); s.top(330, 30, 5, 'altin'); s.isik(330, 34, 90, 70, 'ffd860', .28 if fr != 2 else .16)
    elif n == 1:
        s = bas(GENIS, fr, ('5a2488', 'a848b4', 'f49cd4'), ('8054cc', '2b1a66'), 'ff9ad0', 'cizgi', 'ffc2e0', 'serit'); s.pencere(20, 24, 58, 54, tohum=4); s.yatak(8, 88, 130, 'pembe', 'turk'); s.isik(50, 60, 60, 60, 'c060f0', .15)
    elif n == 2:
        s = bas(GENIS, fr, ('2456b8', '56aef4', 'c0ecff'), ('6aa8f4', '1c3a8c'), 'ffffff', 'nokta', 'ffffff', 'serit'); s.pencere(16, 18, 60, 62, tohum=5); s.pencere(84, 18, 60, 62, tohum=6); s.yatak(8, 88, 130, 'pembe', 'seker'); s.isik(200, 146, 90, 20, 'ffffff', .25)
    elif n == 3:
        s = bas(GENIS, fr, ('6a1c7c', 'd044a4', 'ffb0d8'), ('a83ab4', '3a1460'), 'fff2a8', 'panel', 'ffd3ee', 'serit'); s.pencere(12, 14, 134, 70, 'altin', 3, tohum=12, sik=1.3); s.yatak(8, 88, 130, 'lila', 'seker'); s.yansit(g=.16)
    elif n == 4:
        s = bas(GENIS, fr, ('1c1048', '5a2ab8', 'a86cf4'), ('6a34c0', '1c0e42'), 'fff2a8'); s.pencere(12, 11, 432, 88, 'gumus', 7, tohum=17, sik=1.6); s.yatak(8, 88, 130, 'altin', 'beyaz'); s.isik(228, 140, 200, 22, 'ff74b4', .2); s.yansit(g=.26)
    else:                                                       # villa: havuz, palmiye, avize
        s = Sahne(GENIS, fr); s.tara(0, 0, GENIS, 96, ('2b1a86', '8a3cc0', 'ff7ab0', 'ffd890')); s.sehir(0, 50, GENIS, 40, ('ff7ab0', 'ff9ab0', 'ffc8a0'), sik=.7, tohum=40); s.tara(0, 88, GENIS, 32, ('38b8d8', '84ecf4', '1a7aa0'))
        [s.r((i * 71 + fr * 6) % GENIS, 91 + i * 7 % 26, 14, 1, 'ffffff') for i in range(20)]
        for x, m in ((176, 1), (424, -1)):
            [s.r(x + m * (j // 14), 96 - j, 5, 1, '6a3a7a' if j % 5 else '8a5a9a') for j in range(58)]
            for a in range(7):
                q = (a - 3) * 9; s.l((x + 4 * m, 40, x + 4 * m + q, 30 + abs(a - 3) * 6 + fr % 2), '14707c', 5); s.l((x + 4 * m, 39, x + 4 * m + q, 29 + abs(a - 3) * 6 + fr % 2), '5ce0c4', 1)
        for x in (0, 150, 300, GENIS - 10):
            s.kutu(x, 4, 10, 120, 'beyaz')
        s.kutu(-2, 0, GENIS + 4, 12, 'beyaz'); s.zemin(('fff0fa', 'd070b8'), 'karo', 'ffffff'); s.led('ffd860', 10, 2)
        s.r(236, 12, 1, 12, INK); s.kutu(216, 24, 42, 4, 'altin'); [(s.r(218 + i * 6, 28, 2, 5 + (3 - abs(i - 3)) * 3, 'e0ffff' if (i + fr) % 2 else 'ffffff'), s.top(219 + i * 6, 35 + (3 - abs(i - 3)) * 3, 2, 'altin')) for i in range(7)]; s.isik(237, 38, 80, 44, 'fff6c0', .3)
        s.yatak(8, 88, 130, 'altin', 'seker'); s.yansit(g=.3)
    s.masa(372, 107, 78, 40, 'beyaz' if n else 'gumus'); return s


def aile(fr):
    s = bas(GENIS, fr, ('8a2c84', 'e06cb0', 'ffc8d8'), ('b45cc0', '5a2478'), 'fff2a8', 'cizgi', 'ffe0ee', 'hali'); s.kutu(18, 30, 68, 120, 'beyaz'); s.sehir(24, 36, 56, 112, ('0e0828', '2b1a66', '5a34a0'), .5, 7); s.p([(24, 148), (80, 148), (98, 166), (6, 166)], '7a4ac0'); s.isik(52, 96, 40, 70, '6cc8ff', .16)
    s.pencere(108, 26, 58, 48, tohum=9); [s.tablo(184 + i * 38, 28 + i % 2 * 9, 30, 36, ('9ce0ff', 'fff2a8', 'ff74b4')[i], ('45309a', 'f0a830', 'a81c74')[i], 'kisi') for i in range(3)]
    s.e(120, 146, 292, 166, 'e83a94', INK); s.e(130, 149, 282, 163, 'ff9ad4'); s.e(156, 152, 256, 160, 'fff0fa'); s.kanepe(298, 94, 124, 'lila', ('pembe', 'altin')); s.lamba(438, 52, 102); s.bitki(262, 116); s.kutu(318, 86, 66, 3, 'beyaz'); return s


# ── grup evi (dar odalar) ──
TEMA = [  # daire, ev, villa: duvar, zemin, led
    (('5a2488', 'a848b4', 'f49cd4'), ('8054cc', '2b1a66'), 'ff9ad0'), (('2456b8', '7a8cf4', 'e0b4fc'), ('9a72d6', '38205e'), '6cf0ff'), (('8a1c7c', 'f060a8', 'ffd8b0'), ('ffc4e8', 'a83a94'), 'ffd860')]


def grup_salon(fr, t=0):
    d, z, l = TEMA[t]; s = bas(DAR, fr, d, z, l, 'cizgi', 'ffffff', 'hali'); s.kutu(12, 24, 78, 52, 'koyu'); s.tara(15, 27, 72, 46, ('e83a94', '8054cc', '3a8af0')); [s.r(20 + i * 11, 66 - (i * 5 + fr * 7) % 26, 8, 3 + (i * 5 + fr * 7) % 26, FX[(i + fr) % 5]) for i in range(6)]; s.isik(50, 60, 60, 60, 'ff74b4', .18)
    s.kanepe(98, 94, 116, ('lila', 'mavi', 'beyaz')[t], ('pembe', 'altin')); [s.tablo(112 + i * 36, 28 + i % 2 * 8, 28, 34, ('ff74b4', '6cc8ff', 'ffd860')[i], '5a34a0', ('kisi', 'yildiz', 'kisi')[i]) for i in range(3)]; s.bitki(8, 118); s.kutu(36, 118, 50, 8, 'beyaz', golge=True); s.kutu(44, 110, 12, 9, 'altin')
    if t == 2:
        s.plak(204, 30, 11); s.ampuller(100, 14, 7)
    return s


def grup_mutfak(fr, t=0):
    d, z, l = TEMA[t]; s = bas(DAR, fr, ('1a7aa0', '5cd0dc', 'd4fcf4') if t == 0 else d, z, l, 'kare', 'ffffff'); s.kutu(10, 58, 44, 94, ('pembe', 'turk', 'gumus')[t], golge=True); s.r(11, 90, 42, 2, INK); s.r(46, 72, 3, 12, 'ffffff', INK); s.r(46, 98, 3, 16, 'ffffff', INK); s.r(18, 66, 9, 9, 'fff2a8', INK); s.r(30, 70, 8, 8, 'c060f0', INK)
    [s.kutu(64 + i * 38, 22, 36, 34, 'beyaz') for i in range(4)]; [s.r(94 + i * 38, 42, 2, 7, 'e83a94') for i in range(4)]; s.kutu(62, 108, 152, 44, 'lila', golge=True); s.kutu(58, 102, 160, 8, 'beyaz'); [s.r(66 + i * 30, 116, 26, 32, R['lila'][3], R['lila'][1]) for i in range(5)]
    s.kutu(74, 89, 24, 14, 'koyu'); s.r(84, 84, 4, 5, 'd4d8f4', INK); [s.r(80 + k * 6 + (fr + k) % 2, 74 - (fr + k) % 3 * 3, 2, 6, 'ffffff') for k in range(3)]; s.kutu(116, 86, 18, 17, 'pembe'); s.r(144, 98, 22, 5, 'ffffff', INK); [s.top(148 + i * 6, 95, 4, ('kirmizi', 'altin', 'yesil')[i]) for i in range(3)]; s.kutu(182, 80, 24, 23, 'gumus'); s.isik(140, 80, 100, 40, 'fff6c0', .16); return s


def grup_yatak(fr, t=0):
    d, z, l = TEMA[t]; s = bas(DAR, fr, ('3a2a8c', '6a5cd0', 'c0b0fc') if t == 0 else d, z, l, 'nokta', 'ffffff', 'hali'); s.pencere(98, 22, 46, 46, tohum=4 + t)
    if t < 2:
        ranza(s, 6, 34, 72, 'pembe', 'lila', 'turk'); ranza(s, 134, 34, 72, ('mavi', 'altin')[t], 'seker', 'altin')
    else:
        s.yatak(4, 88, 104, 'altin', 'seker'); s.yatak(114, 88, 104, 'lila', 'turk')
    s.ampuller(8, 14, 13); return s


def grup_hazirlik(fr, t=0):
    d, z, l = TEMA[t]; s = bas(DAR, fr, ('a82a80', 'f060a8', 'ffc4dc') if t == 0 else d, z, l, 'nokta', 'ffffff')
    for i in range(2):
        x = 12 + i * 64; s.kutu(x, 40, 54, 58, 'beyaz'); s.tara(x + 6, 46, 42, 46, ('6cc8ff', 'e0ffff')); s.l((x + 10, 82, x + 32, 50), 'ffffff', 3); [s.e(a, b, a + 4, b + 4, 'fff6c0' if (j + fr) % 4 else 'f0a830', 'b86a1c') for j, (a, b) in enumerate([(x + 1, 44 + q * 13) for q in range(4)] + [(x + 49, 44 + q * 13) for q in range(4)] + [(x + 10 + q * 11, 41) for q in range(4)])]
        s.isik(x + 27, 70, 44, 44, 'fff6c0', .2)
    s.masa(8, 102, 126, 44, 'seker'); [s.kutu(16 + i * 14, 92 + i % 3 * 2, 7, 11 - i % 3 * 2, ('pembe', 'altin', 'lila', 'turk')[i % 4]) for i in range(8)]
    s.r(148, 58, 68, 3, 'd4d8f4', INK); s.r(150, 58, 3, 94, 'a4a8d0', INK); s.r(212, 58, 3, 94, 'a4a8d0', INK)
    for i, c in enumerate(('pembe', 'gumus', 'turk', 'lila', 'altin')):
        x = 156 + i * 11; g = R[c]; s.p([(x + 3, 62), (x + 8, 62), (x + 12, 72), (x + 11, 116), (x, 116), (x - 1, 72)], g[2], INK); s.r(x + 2, 72, 2, 42, g[3]); [s.nokta(x + 2 + (q * 5) % 8, 76 + (q * 9 + fr * 4) % 38, 'ffffff') for q in range(5)]
    s.kutu(158, 142, 22, 12, 'pembe'); s.kutu(186, 142, 22, 12, 'mavi'); return s


def grup_prova(fr, t=0):
    d, z, l = TEMA[t]; s = bas(DAR, fr, ('2a0f6c', '6a2cb0', 'd050b8') if t == 0 else d, ('4a2482', '1c0e42'), l, 'nokta', 'ff9ad0'); ayna_duvari(s, 40, 28, 142, 80); pist(s, 34, 188); s.hoparlor(6, 78, 28, 74); s.hoparlor(188, 78, 28, 74, 'mavi'); return s


def grup_teras(fr, t=0):
    s = Sahne(DAR, fr); s.sehir(0, 0, DAR, 122, sik=1.3, tohum=50 + t); s.zemin(TEMA[t][1], 'karo')
    if t == 2:
        s.tara(20, 128, 182, 36, ('84ecf4', '38b8d8', '1a7aa0')); s.d.rectangle((20, 128, 201, 163), outline=(255, 255, 255)); [s.r(26 + (i * 37 + fr * 5) % 160, 132 + i * 5 % 28, 12, 1, 'ffffff') for i in range(12)]
    [s.kutu(x, 88, 4, 34, 'gumus') for x in range(4, DAR, 53)]; s.r(0, 90, DAR, 3, 'ffffff', INK); s.r(0, 104, DAR, 2, 'd4d8f4'); s.ampuller(2, 22, 14, sark=9)
    s.bitki(4, 112, saksi='altin'); s.bitki(196, 112, saksi='altin'); s.kutu(142, 112, 46, 10, 'altin', golge=True) if t < 2 else None; s.e(150, 14, 172, 36, 'fff6c0', 'ffd860'); s.isik(161, 25, 36, 36, 'fff2a8', .3); return s


# ── klip setleri ve jüri ──
def kit(s):
    s.r(18, 84, 5, 72, '2a2050', INK); s.kutu(4, 54, 34, 30, 'gumus'); s.r(9, 59, 24, 20, 'fff6c0' if s.fr % 2 else 'ffffff'); s.isik(24, 70, 60, 50, 'fff6c0', .28); s.l((418, 108, 404, 156), 'a4a8d0', 3); s.l((418, 108, 432, 156), 'a4a8d0', 3); s.kutu(400, 84, 36, 22, 'koyu'); s.kutu(388, 88, 13, 13, 'gumus'); s.r(428, 88, 4, 4, 'ff3a5c' if s.fr < 2 else '4c0c28'); return s


def klip_cati(fr):
    s = Sahne(GENIS, fr); s.sehir(0, 0, GENIS, 124, sik=1.5, tohum=61); s.e(330, 12, 370, 52, 'fff6c0', 'ffd860'); s.isik(350, 32, 60, 60, 'fff2a8', .35); s.zemin(('6a45a4', '1c0e42'), 'karo', '9a72d6'); s.r(0, YER - 6, GENIS, 6, '8054cc', INK); s.kutu(60, 74, 54, 48, 'mor'); s.kutu(56, 70, 62, 8, 'lila'); s.r(286, 50, 3, 72, 'a4a8d0', INK); s.l((272, 62, 302, 54), 'a4a8d0', 2); s.r(286, 46, 3, 3, 'ff3a5c' if fr % 2 else '4c0c28'); return kit(s)


def klip_lunapark(fr):
    s = Sahne(GENIS, fr); s.tara(0, 0, GENIS, 124, ('2c1656', '7a24a0', 'e83a94', 'ff9ab0')); cx, cy, r = 118, 64, 54; s.l((cx, cy, cx - 28, 124), 'd4d8f4', 5); s.l((cx, cy, cx + 28, 124), 'd4d8f4', 5)
    s.e(cx - r, cy - r, cx + r, cy + r, None, 'fff2a8'); s.e(cx - r + 4, cy - r + 4, cx + r - 4, cy + r - 4, None, 'ff74b4')
    for i in range(12):
        a = (i + fr / 4) * np.pi / 6; x, y = int(cx + np.cos(a) * r), int(cy + np.sin(a) * r); s.l((cx, cy, x, y), 'c6a2f4'); s.kutu(x - 6, y, 13, 10, ('pembe', 'turk', 'altin', 'lila')[i % 4]); s.r(x - 3, y - 2, 7, 3, 'ffffff')
    s.top(cx, cy, 7, 'altin'); s.kutu(262, 70, 108, 54, 'gece'); [s.p([(256 + i * 20, 70), (276 + i * 20, 70), (316, 30)], ('ff4fa8', 'ffffff')[i % 2], INK) for i in range(6)]; [s.e(256 + i * 20, 64, 275 + i * 20, 78, ('ff4fa8', 'ffffff')[i % 2], INK) for i in range(6)]
    [(s.r(278 + i * 26, 78, 2, 44, 'ffd860'), s.kutu(271 + i * 26, 90 + (fr + i) % 2 * 5, 17, 13, ('pembe', 'turk', 'altin', 'beyaz')[i])) for i in range(4)]; s.yildiz(316, 28, 'fff2a8', 5); s.zemin(('a81c74', '38146c'), 'karo', 'ff74b4'); s.ampuller(4, 12, 29); return kit(s)


def klip_sahil(fr):
    s = kafe_sahil(fr); s.tara(0, 0, GENIS, 70, ('4a1c98', 'b03aa4', 'ff7a9c')); s.e(196, 30, 260, 94, 'fff6c0', 'ffd860'); s.isik(228, 62, 160, 70, 'ffd860', .4); s.tara(0, 78, GENIS, 38, ('ffb0c0', '5a7af0', '2440a0')); [s.r((i * 67 + fr * 5) % GENIS, 82 + i * 11 % 32, 8 + i % 4 * 5, 1, 'ffffff') for i in range(34)]; s.tara(0, 114, GENIS, 54, ('ffe8d8', 'ffc4c8', 'd890c0')); [s.nokta((i * 97) % GENIS, 120 + (i * 31) % 46, 'c070b0') for i in range(120)]; s.r(0, 114 + fr % 2, GENIS, 2, 'ffffff')
    for x, m in ((74, 1), (376, -1)):
        [s.r(x + m * (j // 10), 134 - j, 7, 1, '6a3a7a' if j % 6 else '9a6aaa') for j in range(86)]
        for a in range(7):
            q = (a - 3) * 12; s.l((x + 10 * m, 48, x + 10 * m + q, 34 + abs(a - 3) * 9 + fr % 2), '14707c', 6); s.l((x + 10 * m, 46, x + 10 * m + q, 32 + abs(a - 3) * 9 + fr % 2), '5ce0c4', 2)
    return kit(s)


def klip_tunel(fr):
    s = Sahne(GENIS, fr); s.r(0, 0, GENIS, H, '0e0530')
    for k in range(12):
        i = ((k * 4 + fr) % 48) / 48; i = i ** 1.7; x, y = 228 - i * 250, 70 - i * 78; c = FX[k % 4]
        if i > .01:
            s.d.rectangle((x, y, 456 - x, 84 + i * 92), outline=tuple(R['pembe'][3]) if c == 'ff4fa8' else (108, 200, 255) if k % 2 else (192, 96, 240), width=1 + int(i * 5))
    s.isik(228, 76, 70, 50, 'ffc2e0', .6); s.tara(0, 130, GENIS, 38, ('5a24a0', '1c0e42')); s.r(0, 130, GENIS, 2, '6cf0ff'); [s.r((i * 39 + fr * 9) % GENIS, 138 + i % 4 * 8, 18, 1, ('ff74b4', '6cc8ff')[i % 2]) for i in range(16)]; return kit(s)


def klip_uzay(fr):
    s = Sahne(GENIS, fr); s.tara(0, 0, GENIS, 124, ('0c0828', '2b1a66', '6a2494')); rng = np.random.RandomState(8)
    for i in range(130):
        x, y = rng.randint(GENIS), rng.randint(118); s.yildiz(x, y, 'c6a2f4', 2) if (i + fr) % 14 == 0 else s.nokta(x, y, 'ffffff')
    s.top(336, 50, 34, 'pembe'); s.e(284, 40, 388, 62, None, 'fff2a8'); s.e(286, 42, 386, 60, None, 'f0a830'); s.p([(304, 34), (368, 34), (364, 49), (308, 49)], R['pembe'][2]); s.top(112, 38, 16, 'turk'); s.tara(0, 120, GENIS, 48, ('efdcff', 'b0a0d8', '6a45a4')); s.isik(228, 126, 200, 30, 'ffffff', .2)
    for x, y, w in ((84, 142, 36), (184, 154, 24), (300, 138, 44), (372, 156, 20)):
        s.e(x, y, x + w, y + 9, '8a70c0', '5a34a0'); s.e(x + 3, y + 3, x + w - 3, y + 9, '6a45a4')
    return kit(s)


def juri(fr):
    s = bas(GENIS, fr, ('1c0e42', '5a1c84', 'a82a94'), ('45309a', '1c0e42'), '6cf0ff', 'kapitone', 'c060f0'); s.yildiz(228, 48, 'fff2a8', 18 + fr % 2 * 2); s.isik(228, 48, 90, 50, 'fff2a8', .3)
    for x, x2, c in ((90, 150, 'c090ff'), (366, 306, 'ff4fa8'), (228, 228, '4a90ff')):
        s.huzme(x, x2 + (fr - 1) * 5, 40, c, 126)
    for k, x in enumerate((40, 348)):
        s.kutu(x, 48, 68, 36, 'koyu'); s.top(x + 18, 66, 10, 'yesil' if fr < 2 else 'koyu'); s.top(x + 50, 66, 10, 'kirmizi' if fr > 1 else 'koyu')
    return s


def juri_masa(fr):
    s = Sahne(GENIS, fr, saydam=True); s.kutu(88, 132, 280, 36, 'lila'); s.kutu(84, 128, 288, 8, 'beyaz')
    for i, x in enumerate((118, 214, 310)):
        s.e(x, 118, x + 28, 134, R[('pembe', 'altin')[(fr // 2 + i) % 2]][2], INK); s.e(x + 4, 120, x + 18, 126, R[('pembe', 'altin')[(fr // 2 + i) % 2]][4]); s.r(x + 40, 116, 2, 13, 'a4a8d0', INK); s.top(x + 41, 114, 4, 'gumus')
    [s.r(x, 150, 9, 4, FX[(x // 18 + fr) % 5]) for x in range(96, 362, 18)]; return s


# ── ev eşyaları ──
def esya(fr, k):
    s = Sahne(GENIS, fr, saydam=True)
    if k == 'poster':
        s.kutu(148, 46, 38, 50, 'beyaz'); s.tara(151, 49, 32, 44, ('2b1a66', 'c03aa4', 'ff9ad0')); s.e(161, 58, 173, 71, 'fbcfa8', INK); s.e(159, 55, 175, 65, 'ffd860', INK); s.p([(156, 88), (161, 72), (173, 72), (178, 88)], '6cc8ff', INK); s.r(154, 89, 26, 3, 'fff2a8')
    elif k == 'isik':
        s.ampuller(146, 18, 18)
    elif k == 'neon':
        s.kutu(196, 44, 94, 40, 'gece'); c = 'ff4fa8' if fr % 4 else 'ffc2e0'; s.d.line([(208, 70), (217, 52), (226, 70), (205, 58), (229, 58), (208, 70)], fill=tuple(R['pembe'][3]) if fr % 4 else (255, 224, 240), width=2); s.yaz(238, 52, 'STAR', '84ecf4', 2); s.r(238, 73, 44, 2, c); s.isik(243, 64, 60, 34, c, .22)
    elif k == 'bitki':
        s.bitki(146, 118)
    elif k == 'hali':
        s.e(158, 140, 310, 166, 'a81c74', INK); s.e(161, 141, 307, 163, 'e83a94'); s.e(172, 143, 296, 161, 'ff9ad4'); s.e(190, 146, 278, 158, 'fff0fa'); s.yildiz(234, 152, 'ff74b4', 5)
    elif k == 'ayna':
        s.karart(300, 138, 66, 10); s.kutu(304, 40, 56, 102, 'lila'); s.tara(310, 46, 44, 90, ('6cc8ff', 'a8e4fc', 'e0ffff')); s.p([(314, 110), (344, 58), (350, 58), (320, 110)], 'ffffff'); s.l((322, 122, 350, 74), 'ffffff', 2)
        [s.e(x, 46 + j * 19, x + 5, 51 + j * 19, 'fff6c0' if (j + fr) % 2 else 'ff9ad0', INK) for j in range(5) for x in (304, 354)]
    elif k == 'yayin':
        s.kutu(382, 84, 36, 24, 'koyu'); s.tara(385, 87, 30, 18, (('3a8af0', '6cc8ff'), ('6cc8ff', 'c8f4ff'))[fr % 2]); s.e(396, 90, 404, 98, 'fbcfa8'); s.e(420, 54, 446, 80, None, 'b86a1c'); s.d.ellipse((421, 55, 445, 79), outline=(255, 246, 192), width=4); s.r(432, 80, 3, 28, '2a2050', INK); s.r(425, 105, 17, 3, '2a2050')
    elif k == 'disko':
        s.top(141, 25, 13, 'gumus'); s.r(141, 3, 1, 10, 'd4d8f4'); [s.r(141 + i, 25 + j, 4, 4, ('ffffff', '9ce0ff', 'ff9ad0', 'c6a2f4')[(i // 5 + j // 5 + fr) % 4]) for i in range(-10, 9, 5) for j in range(-10, 9, 5) if i * i + j * j < 110]
    elif k == 'klavye':
        s.l((246, 122, 292, 152), '2a2050', 4); s.l((292, 122, 246, 152), '2a2050', 4); s.kutu(234, 102, 72, 9, 'koyu'); [s.r(238 + i * 7, 104, 4, 3, FX[(i + fr) % 5]) for i in range(4)]; s.kutu(234, 109, 72, 14, 'beyaz'); [s.r(238 + i * 5, 110, 1, 12, 'b0a0d8') for i in range(13)]; [s.r(240 + i * 5, 110, 3, 7, INK) for i in range(13) if i % 7 not in (2, 6)]
    elif k == 'kedi':
        g = R['altin']; t = fr % 4 > 1; s.l((110, 100, 118, 92 - 4 * t, 114, 84 - 3 * t), g[2], 4); s.e(80, 84, 113, 108, g[2], g[0]); s.e(84, 86, 102, 98, g[3]); [s.r(92 + i * 6, 86, 3, 8, g[1]) for i in range(3)]; s.p([(70, 86), (72, 74), (79, 81)], g[2], INK); s.p([(82, 81), (89, 74), (91, 86)], g[2], INK); s.e(69, 78, 92, 100, g[2], g[0]); s.e(72, 80, 84, 90, g[3]); s.r(74, 89, 4, 1, INK); s.r(83, 89, 4, 1, INK); s.r(79, 92, 3, 2, 'ff74b4'); s.r(68, 94, 4, 1, 'ffffff'); s.r(89, 94, 4, 1, 'ffffff')
    elif k == 'raf':
        s.kutu(368, 54, 48, 6, 'beyaz')
        for i, c in enumerate(('altin', 'gumus', 'pembe')):
            x = 372 + i * 14; g = R[c]; s.p([(x, 38), (x + 11, 38), (x + 8, 47), (x + 3, 47)], g[2], INK); s.r(x + 2, 39, 2, 6, g[4]); s.r(x + 5, 47, 2, 4, g[1]); s.kutu(x + 2, 50, 8, 4, 'koyu')
    elif k == 'foto':
        s.kutu(370, 60, 24, 26, 'altin'); s.tara(373, 63, 18, 20, ('ff9ad0', '8054cc')); s.e(377, 66, 387, 77, 'eba585', INK); s.e(376, 64, 388, 71, '643434'); s.p([(374, 83), (378, 77), (386, 77), (390, 83)], 'c6a2f4', INK); s.r(364, 86, 42, 3, 'efdcff', INK); s.kutu(398, 76, 6, 11, 'beyaz'); s.e(398, 67 + fr % 2, 403, 75, 'ffd860', 'f0a830'); s.isik(400, 72, 22, 22, 'ffd860', .4)
    return s


ESYALAR = ('hali', 'poster', 'isik', 'neon', 'bitki', 'ayna', 'yayin', 'disko', 'klavye', 'kedi', 'raf', 'foto')
TEK = [sahne, sahne_kulup, sahne_stadyum, sahne_tv, prova, prova_mahalle, prova_mahalle_vokal, prova_mahalle_rap, prova_kule, studyo, studyo_ev, studyo_neon, studyo_kule, ofis, ofis_buyuk, yatakhane, yatakhane_buyuk,
       kafe, kafe_neon, kafe_kitap, kafe_sahil, kafe_cati, kafe_oyun, park, aile, klip_cati, klip_lunapark, klip_sahil, klip_tunel, klip_uzay, juri]
GRUP = [grup_salon, grup_mutfak, grup_yatak, grup_hazirlik, grup_prova, grup_teras]
IS = [(f'oda_{f.__name__}', f, {}) for f in TEK] + [(f'oda_ev{n}', ev, dict(n=n)) for n in range(6)] + [('juri_masa', juri_masa, {})] + \
     [(f'esya_{k}', esya, dict(k=k)) for k in ESYALAR] + [(f'oda_{f.__name__}{t}', f, dict(t=t)) for f in GRUP for t in range(3)]


def _yap(i):
    ad, f, kw = IS[i]
    return ad, yaz(ad, f, **kw)


if __name__ == '__main__':
    sec = [i for i, x in enumerate(IS) if len(sys.argv) < 3 or any(a in x[0] for a in sys.argv[2:])]
    with ProcessPoolExecutor(4) as ex:
        r = list(ex.map(_yap, sec))
    if len(sys.argv) > 1 and sys.argv[1] != '-':
        pano([x[1] for x in r if x[1].width == GENIS and not x[0].startswith('esya')] or [x[1] for x in r], sys.argv[1] + '_genis.png', 3, 1)
        dar = [x[1] for x in r if x[1].width == DAR]
        if dar:
            pano(dar, sys.argv[1] + '_dar.png', 6, 1)

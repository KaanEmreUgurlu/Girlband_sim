"""Dış mekân: katmanlı sokaklar, araçlar ve bina cepheleri.

gok_*.png uzak kat, sokak_*.png yakın kat, sokak_on.png en öndeki direkler;
hepsi yatayda döner. bina_*.png vardığın yerin cephesi (228x150, zemine oturur).
"""
import sys

import numpy as np
from PIL import Image

import harfler
from hd import GENIS, H, INK, R, Sahne, pano, yaz

FX = ('ff4fa8', '6cc8ff', 'fff2a8', 'c060f0', '6cf0e0')
KAL = 126                                                       # kaldırımın üst kenarı


def gok(fr, tip):
    s = Sahne(GENIS, fr)
    if tip == 'sehir':
        s.sehir(0, 0, GENIS, 128, sik=.8, tohum=71)
    elif tip == 'mahalle':
        s.tara(0, 0, GENIS, 128, ('3a5ad8', '9a8cf8', 'ffb4e0', 'ffe0c8'))
        for x, y in ((40, 24), (190, 14), (330, 34)):
            [s.e(x + i * 14, y + abs(i - 1.5) * 4, x + i * 14 + 30, y + 20, 'fff0fa') for i in range(4)]
        rng = np.random.RandomState(6); [s.r(i * 24, 128 - h, 22, h, ('b49cf0', 'a48ce8')[i % 2]) for i, h in enumerate(rng.randint(20, 62, 19))]
    else:
        s.tara(0, 0, GENIS, 84, ('4a1c98', 'c03aa4', 'ff7a9c', 'ffd890')); s.e(200, 34, 256, 90, 'fff6c0', 'ffd860'); s.isik(228, 62, 150, 60, 'ffd860', .4); s.tara(0, 82, GENIS, 46, ('ff9ad0', '5a7af0', '2440a0')); [s.r((i * 67) % GENIS, 86 + i * 11 % 38, 8 + i % 4 * 5, 1, 'ffffff') for i in range(36)]
    s.r(0, 128, GENIS, 40, '2b1a66'); return s


def pencereler(s, x, y, w, h, c, isikli='fff2a8', ara=(15, 18), boy=(9, 11), p=.55, tohum=1):
    rng = np.random.RandomState(tohum); n = max(1, (w - 8) // ara[0]); x0 = x + (w - n * ara[0] + ara[0] - boy[0]) // 2
    for b in range(y, y + h - boy[1], ara[1]):
        for i in range(n):
            a = x0 + i * ara[0]; on = rng.rand() < p; s.r(a - 1, b - 1, boy[0] + 2, boy[1] + 2, R[c][4], R[c][0]); s.r(a, b, boy[0], boy[1], isikli if on else '2b1a66'); s.r(a, b, boy[0], 2, 'ffffff' if on else '6a45a4'); s.r(a + boy[0] // 2, b, 1, boy[1], R[c][1]); s.r(a - 2, b + boy[1] + 1, boy[0] + 4, 2, R[c][3], R[c][0])
            if on and rng.rand() < .3:
                s.e(a + 1, b + 4, a + 6, b + 9, '5a2478')


def tente(s, x, y, w, c, n=8):
    for i in range(x, x + w, n):
        k = R[c][2] if (i - x) // n % 2 else 'ffffff'; s.p([(i + 3, y), (min(i + n + 2, x + w - 1), y), (min(i + n, x + w), y + 10), (i, y + 10)], k); s.e(i, y + 6, min(i + n - 1, x + w), y + 14, k, INK)
    s.r(x + 2, y - 2, w - 2, 3, R[c][3], INK)


def dukkan(s, x, w, c, cam, ad=None, y=84):
    s.kutu(x, y, w, KAL - y, c); s.r(x + 6, y + 14, w - 32, 24, cam, INK); s.l((x + 10, y + 34, x + 28, y + 16), 'ffffff'); s.kutu(x + w - 22, y + 13, 15, 29, 'mor'); s.r(x + w - 19, y + 16, 9, 12, cam); s.r(x + w - 11, y + 30, 2, 2, 'ffd860'); tente(s, x + 2, y + 2, w - 4, c)
    if ad:
        k = harfler.width(ad, 1); s.r(x + (w - k) // 2 - 3, y - 12, k + 6, 11, '1a1236', R[c][3]); s.yaz(x + (w - k) // 2, y - 10, ad, 'ffffff')


def zemin(s, tas=('8a74d8', '6a54c8'), yol='2b1a66'):
    s.r(0, KAL, s.w, 20, tas[0]); s.r(0, KAL, s.w, 2, 'efdcff'); [s.r(x, KAL + 2, 1, 14, tas[1]) for x in range(8, s.w, 38)]; s.r(0, KAL + 15, s.w, 5, tas[1], INK); s.r(0, KAL + 20, s.w, 22, yol); s.r(0, KAL + 20, s.w, 2, INK); [s.r(x, KAL + 32, 34, 2, 'fff2a8') for x in range(10, s.w, 76)]


def fener(s, x, c='fff6c0'):
    s.r(x, 62, 3, 66, '2a2050', INK); s.r(x - 4, KAL, 11, 4, '2a2050', INK); s.l((x + 1, 62, x + 12, 58), '2a2050', 3); s.e(x + 8, 56, x + 18, 64, c, INK); s.isik(x + 13, 62, 26, 30, 'fff2a8', .35)


def sokak(fr, tip):
    s = Sahne(GENIS, fr, saydam=True)
    if tip == 'sehir':
        for i, (x, w, h, c) in enumerate(((0, 70, 78, 'mor'), (72, 54, 56, 'pembe'), (128, 82, 98, 'gece'), (212, 60, 66, 'lila'), (274, 78, 88, 'mor'), (354, 100, 60, 'mavi'))):
            s.kutu(x, KAL - h, w, h, c); s.kutu(x - 1, KAL - h - 4, w + 2, 6, c); pencereler(s, x, KAL - h + 8, w, h - 56, c, tohum=i + 3); dukkan(s, x + 2, w - 4, ('pembe', 'turk', 'altin', 'mavi', 'pembe', 'altin')[i], ('ffd3ee', 'c8f4ff', 'fff2a8')[i % 3], ('MÜZİK', 'GİYİM', 'PİZZA', 'KİTAP', 'MODA', 'MARKET')[i], KAL - 42)
            if i % 2 == 0:
                s.kutu(x + w - 26, KAL - h - 18, 16, 15, 'gumus'); s.r(x + 12, KAL - h - 20, 1, 17, 'd4d8f4')
        zemin(s); [fener(s, x) for x in (64, 208, 350)]
    elif tip == 'mahalle':
        for i, (x, c, cat) in enumerate(((6, 'seker', 'pembe'), (124, 'turk', 'mavi'), (238, 'altin', 'kirmizi'), (352, 'lila', 'mor'))):
            s.kutu(x, 76, 78, 50, c); s.p([(x - 6, 78), (x + 39, 44), (x + 84, 78)], R[cat][2], INK); [s.l((x - 2 + q * 5, 76 - q * 4, x + 80 - q * 5, 76 - q * 4), R[cat][3]) for q in range(1, 7)]; s.kutu(x + 32, 92, 16, 34, 'mor'); s.r(x + 44, 108, 2, 3, 'ffd860'); pencereler(s, x + 2, 90, 28, 22, 'beyaz', tohum=i); pencereler(s, x + 50, 90, 28, 22, 'beyaz', tohum=i + 9); s.e(x + 33, 60, x + 45, 72, 'fff2a8', INK)
            s.r(x + 58, 46, 9, 18, R[cat][1], INK); a = x + 96; s.r(a, 92, 6, 34, '5a34a0', INK); [s.e(a + q, b, a + q + 24, b + 24, R['yesil'][k]) for q, b, k in ((-14, 70, 1), (2, 68, 1), (-6, 58, 2))]; [s.r(a - 10 + (q * 11) % 30, 64 + (q * 7) % 24, 3, 3, 'ff9ad4') for q in range(7)]
        zemin(s, ('d4a4f0', 'a878d8'), '6a5cd0')
        for x in range(0, GENIS, 10):
            s.r(x, 116, 5, 11, 'ffffff', INK) if not any(q - 4 < x < q + 82 for q in (6, 124, 238, 352)) else None
    else:
        for x in range(4, GENIS, 57):
            s.kutu(x, 98, 6, 28, 'beyaz')
        s.r(0, 102, GENIS, 3, 'f6eeff', INK); s.r(0, 112, GENIS, 2, 'f6eeff')
        for x in (52, 280):
            [s.r(x + j // 14, 126 - j, 6, 1, '6a3a7a' if j % 6 else '9a6aaa') for j in range(76)]; [(s.l((x + 8, 50, x + 8 + (a - 3) * 11, 36 + abs(a - 3) * 8), '14707c', 6), s.l((x + 8, 48, x + 8 + (a - 3) * 11, 34 + abs(a - 3) * 8), '5ce0c4', 2)) for a in range(7)]
        for x, c, ad in ((132, 'pembe', 'DONDURMA'), (356, 'turk', 'BALIK')):
            dukkan(s, x, 78, c, 'fff2a8', ad, KAL - 44)
        zemin(s, ('ffc8b8', 'e89ab0'), '45309a')
    return s


def on(fr):
    """Kameraya en yakın kat: hızlı akar."""
    s = Sahne(GENIS, fr, saydam=True)
    s.r(70, 0, 9, 168, '120a34'); s.r(72, 0, 2, 168, '2b1a66'); [s.e(300 + a, 140 + b, 326 + a, 176 + b, '16305a') for a, b in ((-22, 10), (0, 0), (20, 6), (38, 14))]; [s.e(304 + a, 143 + b, 314 + a, 152 + b, '1a5a7a') for a, b in ((-20, 10), (0, 0), (22, 6))]
    return s


# ── araçlar ──
def teker(s, cx, cy, r, fr):
    s.e(cx - r, cy - r, cx + r, cy + r, '120a34', INK); s.e(cx - r + 3, cy - r + 3, cx + r - 3, cy + r - 3, 'a4a8d0', '6c6c9c')
    for k in range(3):
        a = k * np.pi / 3 + fr * np.pi / 6; q = r - 4; s.l((cx - np.cos(a) * q, cy - np.sin(a) * q, cx + np.cos(a) * q, cy + np.sin(a) * q), 'ffffff', 1)
    s.e(cx - 2, cy - 2, cx + 2, cy + 2, 'ff4fa8')


def motor(fr):
    s = Sahne(104, fr, 60, True); teker(s, 17, 44, 14, fr); teker(s, 86, 44, 14, fr); g = R['pembe']
    s.p([(8, 22), (50, 22), (54, 30), (12, 30)], '2a2050', INK); s.r(12, 23, 36, 2, '6c60a8'); s.p([(18, 30), (58, 30), (66, 42), (58, 48), (28, 48), (18, 40)], g[2], INK); s.p([(20, 31), (56, 31), (60, 36), (22, 36)], g[3]); s.l((22, 32, 54, 32), g[4]); s.p([(60, 44), (72, 34), (80, 40), (70, 50)], g[1], INK)
    s.p([(68, 8), (75, 6), (90, 40), (82, 44)], g[2], INK); s.l((72, 9, 85, 40), g[4], 2); s.r(58, 3, 16, 5, '2a2050', INK); s.r(56, 4, 4, 3, 'ff4fa8'); s.e(76, 12, 86, 22, 'fff6c0', INK); s.e(78, 14, 83, 19, 'ffffff'); s.p([(76, 0), (82, 10), (78, 11), (73, 1)], 'c8f4ff', INK); s.r(3, 24, 6, 6, 'ff3a5c', INK); s.yildiz(38, 40, 'fff2a8', 3); s.r(4, 46, 14, 3, 'd4d8f4', INK)
    if fr:
        s.e(-2, 44, 4, 50, 'efdcff')
    return s


def araba(fr):
    s = Sahne(168, fr, 64, True); g = R['pembe']; s.karart(6, 54, 156, 9)
    s.p([(106, 24), (118, 4), (122, 4), (114, 26)], 'c8f4ff', INK); s.l((111, 22, 119, 6), 'ffffff', 1); s.p([(4, 30), (10, 23), (106, 22), (150, 27), (163, 34), (164, 46), (4, 46)], g[2], INK); s.p([(8, 26), (104, 24), (148, 29), (158, 34), (8, 34)], g[3]); s.l((10, 25, 104, 24), 'ffffff'); s.r(6, 42, 156, 4, g[1]); s.r(6, 37, 156, 1, g[4])
    s.p([(36, 18), (48, 14), (54, 26), (40, 26)], 'efdcff', INK); s.p([(84, 18), (90, 16), (96, 26), (86, 26)], 'efdcff', INK); s.l((66, 27, 66, 45), g[1]); s.l((112, 27, 110, 45), g[1]); s.r(100, 31, 8, 2, 'ffffff'); s.e(152, 29, 163, 38, 'fff6c0', INK); s.r(3, 30, 5, 8, 'ff3a5c', INK); s.r(148, 41, 14, 4, 'd4d8f4', INK); s.yildiz(88, 38, 'fff2a8', 4)
    for x in (30, 134):
        s.e(x - 17, 30, x + 17, 64, INK); teker(s, x, 48, 14, fr)
    return s


def minibus(fr):
    s = Sahne(208, fr, 96, True); g = R['gece']; s.karart(8, 84, 190, 10); s.p([(4, 14), (12, 6), (160, 6), (184, 22), (200, 42), (202, 78), (4, 78)], g[2], INK); s.p([(12, 8), (160, 8), (172, 16), (10, 16)], g[4]); s.r(6, 54, 194, 2, 'ff4fa8'); s.r(6, 57, 196, 1, 'ffd860'); s.r(5, 70, 196, 7, g[1])
    for x, w in ((16, 40), (60, 42), (106, 34)):
        s.r(x, 20, w, 28, '1c1048', INK); s.p([(x + 6, 47), (x + 24, 21), (x + 32, 21), (x + 14, 47)], '45309a')
    s.p([(146, 20), (166, 20), (184, 40), (186, 48), (146, 48)], 'c8f4ff', INK); s.e(154, 27, 166, 40, 'fbcfa8', INK); s.r(152, 24, 16, 5, '120a34', INK); s.p([(150, 48), (154, 40), (166, 40), (170, 48)], '2a2050', INK); s.nokta(162, 33, INK); s.r(174, 38, 2, 10, INK)
    s.l((102, 16, 102, 72), INK); s.l((142, 16, 142, 72), INK); s.r(108, 58, 10, 2, 'd4d8f4'); s.e(190, 56, 202, 66, 'fff6c0', INK); s.r(3, 56, 5, 10, 'ff3a5c', INK); s.yildiz(56, 64, 'fff2a8', 5); s.yildiz(122, 65, 'fff2a8', 3); s.r(178, 72, 24, 5, 'd4d8f4', INK)
    for x in (36, 162):
        s.e(x - 17, 60, x + 17, 94, INK); teker(s, x, 80, 14, fr)
    return s


def otobus(fr):
    s = Sahne(192, fr, 92, True); g = R['pembe']; s.karart(6, 80, 180, 10); s.kutu(3, 5, 186, 72, 'pembe'); s.r(5, 7, 182, 5, 'ffc2e0'); s.r(4, 56, 184, 4, 'fff2a8'); s.r(4, 62, 184, 2, 'c060f0'); s.r(4, 69, 184, 7, g[1])
    rng = np.random.RandomState(2)
    for i in range(5):
        x = 12 + i * 30; s.r(x, 18, 26, 28, 'c8f4ff', INK); s.p([(x + 4, 45), (x + 16, 19), (x + 22, 19), (x + 10, 45)], 'ffffff'); c = ('43222a', 'd9628a', '3d3852', 'd79a42', 'c44a2a')[i]; s.e(x + 6, 26 + (fr + i) % 2, x + 19, 40, c, INK); s.r(x + 9, 32 + (fr + i) % 2, 8, 9, 'eba585'); s.nokta(x + 14, 35 + (fr + i) % 2, INK)
    s.r(164, 18, 24, 34, 'c8f4ff', INK); s.p([(168, 50), (178, 19), (184, 19), (174, 50)], 'ffffff'); s.e(180, 60, 190, 70, 'fff6c0', INK); s.r(2, 60, 5, 9, 'ff3a5c', INK); s.r(62, 47, 60, 8, '1a1236', INK); s.yaz(70, 48, 'TURNE', 'fff2a8'); s.yildiz(146, 66, 'fff2a8', 4)
    for x in (40, 152):
        s.e(x - 16, 58, x + 16, 90, INK); teker(s, x, 76, 14, fr)
    return s


# ── cepheler ──
def cephe(fr, w, kat, c, cam, ad, ac='pembe', cati=None, giris='cam', p=.55, tohum=1, k=2, ek=None):
    s = Sahne(228, fr, 150, True); h = 44 + kat * 18; h = min(h, 132); x = (228 - w) // 2; y = 150 - h
    s.kutu(x, y, w, h, c); s.r(x + 3, y + 4, 3, h - 6, R[c][3]); s.kutu(x - 4, y - 4, w + 8, 8, c)
    pencereler(s, x + 4, y + 12, w - 8, h - 76 if ad else h - 62, c, cam, p=p, tohum=tohum)
    g = R[ac]
    if giris == 'cam':
        s.kutu(x + 8, 112, w - 16, 38, 'gumus'); s.tara(x + 11, 115, w - 22, 35, ('fff6c0', cam)); [s.r(x + 11 + i * 20, 115, 1, 35, 'a4a8d0') for i in range(1, (w - 22) // 20 + 1)]; s.r(110, 116, 2, 34, INK); s.r(118, 116, 2, 34, INK); s.r(112, 116, 6, 34, 'fff6c0')
    else:
        s.kutu(102, 114, 24, 36, 'mor'); s.r(106, 118, 16, 13, cam, INK); s.r(120, 134, 2, 3, 'ffd860'); s.kutu(98, 109, 32, 6, ac)
    if ad:
        tw = harfler.width(ad, k); a = 114 - tw // 2; b = 92 - (k - 2) * 7; s.r(a - 7, b, tw + 14, 7 * k + 8, '120a34', g[3]); s.yaz(a, b + 4, ad, 'ffffff' if fr % 4 else g[4], k, g[2]); s.isik(114, b + 10, tw // 2 + 26, 22, g[3], .32)
        [s.r(q, b - 1, 3, 2, 'fff6c0' if (q // 8 + fr) % 2 else g[2]) for q in range(a - 6, a + tw + 4, 8)]
    if ek:
        ek(s, x, y, w)
    return s


def anten(s, x, y, w):
    s.r(114, y - 22, 2, 20, 'a4a8d0', INK); s.r(112, y - 25, 6, 4, 'ff3a5c' if s.fr % 2 else '7a1c30')


def teras_ek(s, x, y, w):
    s.ampuller(x, y - 16, (w - 6) // 16); s.bitki(x + 4, y - 30, saksi='altin'); s.bitki(x + w - 26, y - 30, saksi='altin')


def yildiz_ek(s, x, y, w):
    s.p([(114 + np.cos(-np.pi / 2 + i * np.pi / 5) * (18 if i % 2 == 0 else 8), y - 10 + np.sin(-np.pi / 2 + i * np.pi / 5) * (18 if i % 2 == 0 else 8)) for i in range(10)], 'ffd860', INK); s.isik(114, y - 10, 34, 30, 'ffd860', .35)


def villa(fr, ad=None, c='beyaz'):
    s = Sahne(228, fr, 150, True); s.kutu(20, 72, 150, 78, c); s.kutu(78, 34, 108, 46, c); s.kutu(72, 28, 120, 8, 'pembe'); s.kutu(14, 66, 162, 8, 'pembe'); s.kutu(90, 44, 84, 28, 'gumus'); s.tara(93, 47, 78, 22, ('ffd860', 'fff6c0')); [s.r(93 + i * 20, 47, 1, 22, 'a4a8d0') for i in range(1, 4)]
    s.kutu(30, 86, 62, 46, 'gumus'); s.tara(33, 89, 56, 40, ('ff9ad0', 'fff2a8')); s.r(60, 89, 2, 40, 'a4a8d0'); s.kutu(106, 96, 26, 54, 'altin'); s.r(110, 101, 18, 20, 'fff6c0', INK); s.r(126, 126, 2, 4, INK); s.tara(170, 134, 58, 16, ('84ecf4', '1a7aa0')); s.r(168, 132, 60, 3, 'ffffff', INK); [s.r(176 + (i * 17 + fr * 3) % 44, 138 + i * 3, 8, 1, 'ffffff') for i in range(4)]
    for x in (8, 204):
        [s.r(x + j // 16, 150 - j, 6, 1, '6a3a7a' if j % 6 else '9a6aaa') for j in range(84)]; [(s.l((x + 8, 66, x + 8 + (a - 3) * 8, 52 + abs(a - 3) * 8 + fr % 2), '14707c', 6), s.l((x + 8, 64, x + 8 + (a - 3) * 8, 50 + abs(a - 3) * 8 + fr % 2), '5ce0c4', 2)) for a in range(7)]
    if ad:
        tw = harfler.width(ad, 1); s.r(119 - tw // 2 - 4, 82, tw + 8, 12, '120a34', R['altin'][3]); s.yaz(119 - tw // 2, 84, ad, 'fff2a8')
    return s


def grupev(fr):
    s = Sahne(228, fr, 150, True); s.kutu(36, 58, 156, 92, 'mavi'); s.p([(26, 62), (114, 14), (202, 62)], R['pembe'][2], INK); [s.l((30 + q * 11, 60 - q * 6, 198 - q * 11, 60 - q * 6), R['pembe'][3]) for q in range(1, 7)]; pencereler(s, 40, 70, 60, 34, 'beyaz', ara=(26, 22), boy=(18, 17), p=.9, tohum=5); pencereler(s, 128, 70, 60, 34, 'beyaz', ara=(26, 22), boy=(18, 17), p=.9, tohum=8); s.e(102, 32, 126, 56, 'fff2a8', INK); s.yildiz(114, 44, 'ff4fa8', 6); s.kutu(100, 104, 28, 46, 'mor'); s.r(105, 109, 18, 16, 'fff2a8', INK); s.kutu(94, 98, 40, 7, 'beyaz'); s.ampuller(38, 58, 9)
    for x in (40, 146):
        s.kutu(x, 126, 42, 8, 'altin'); [s.e(x + 2 + i * 10, 118, x + 10 + i * 10, 127, ('ff74b4', 'fff2a8', 'c060f0', 'ffffff')[i], INK) for i in range(4)]
    return s


def stadyum(fr):
    s = Sahne(228, fr, 150, True)
    for x in (30, 80, 148, 198):
        s.huzme(x, x + (fr - 1.5) * 10 + (x - 114) // 3, 14, 'ffffff', 80, .3, 4)
    s.e(4, 50, 224, 130, '5a34a0', INK); s.r(4, 90, 220, 60, '5a34a0'); s.e(14, 56, 214, 112, 'e83a94', INK); s.e(30, 62, 198, 100, 'fff2a8', INK); s.r(5, 92, 218, 58, '6a45a4'); [s.kutu(8 + i * 24, 94, 14, 56, 'lila') for i in range(9)]; s.kutu(60, 96, 108, 24, 'koyu'); s.yaz(114 - harfler.width('ARENA', 2) // 2, 101, 'ARENA', 'ffffff' if fr % 4 else 'ffc2e0', 2, 'e83a94'); s.isik(114, 108, 80, 24, 'ff4fa8', .35); s.kutu(94, 122, 40, 28, 'altin'); s.r(98, 126, 32, 24, 'fff6c0'); s.r(113, 126, 2, 24, INK)
    [s.r(8 + i * 11, 90, 6, 3, FX[(i + fr) % 5]) for i in range(20)]
    for x in (18, 206):
        s.r(x, 30, 4, 62, 'a4a8d0', INK); s.kutu(x - 8, 20, 20, 12, 'gumus'); [s.r(x - 5 + q * 5, 23, 4, 6, 'ffffff') for q in range(3)]
    return s


def parkkapi(fr):
    s = Sahne(228, fr, 150, True); [s.kutu(x, 76, 14, 74, 'lila') for x in (62, 152)]; s.d.arc((62, 44, 165, 124), 180, 360, fill=tuple(R['altin'][2]), width=6); s.r(84, 60, 60, 14, '120a34', R['yesil'][3]); s.yaz(114 - harfler.width('PARK', 1) // 2, 63, 'PARK', 'ffffff')
    for x in (30, 196):
        s.r(x, 90, 8, 60, '5a34a0', INK); [s.e(x + a, b, x + a + 36, b + 32, R['pembe'][k]) for a, b, k in ((-28, 58, 2), (0, 56, 2), (-14, 38, 3))]; [s.r(x - 24 + (i * 13) % 50, 46 + (i * 19) % 38, 3, 2, 'ffffff') for i in range(8)]
    return s


BINA = dict(
    ev0=lambda f: cephe(f, 118, 3, 'gece', '9ad0ff', None, 'mor', giris='kapi', p=.25, tohum=3),
    ev1=lambda f: cephe(f, 108, 4, 'pembe', 'fff2a8', None, 'altin', giris='kapi', p=.6, tohum=4),
    ev2=lambda f: cephe(f, 128, 4, 'mavi', 'fff2a8', None, 'pembe', p=.7, tohum=5),
    ev3=lambda f: cephe(f, 140, 5, 'seker', 'ffd860', 'REZİDANS', 'pembe', p=.8, tohum=6, k=1),
    ev4=lambda f: cephe(f, 104, 6, 'gece', '6cf0ff', 'KULE', 'mavi', p=.75, tohum=7, ek=anten),
    ev5=lambda f: villa(f),
    grup0=lambda f: cephe(f, 146, 4, 'lila', 'fff2a8', 'GRUP DAİRESİ', 'pembe', p=.7, tohum=9, k=1),
    grup1=grupev, grup2=lambda f: villa(f, 'GRUP VİLLASI', 'seker'),
    kafe_neon=lambda f: cephe(f, 132, 2, 'mavi', 'fff2a8', 'KAFE', 'pembe', tohum=10),
    kafe_kitap=lambda f: cephe(f, 128, 2, 'mor', 'ffd860', 'KİTAP', 'altin', p=.8, tohum=11),
    kafe_sahil=lambda f: cephe(f, 134, 1, 'seker', 'c8f4ff', 'SAHİL', 'turk', tohum=12),
    kafe_cati=lambda f: cephe(f, 122, 3, 'lila', '84ecf4', 'TERAS', 'pembe', tohum=13, ek=teras_ek),
    kafe_oyun=lambda f: cephe(f, 136, 2, 'gece', '6cf0e0', 'ATARİ', 'turk', tohum=14),
    studyo_ev=lambda f: cephe(f, 112, 3, 'seker', 'fff2a8', 'STÜDYO', 'pembe', giris='kapi', tohum=15, k=1),
    studyo_neon=lambda f: cephe(f, 142, 2, 'gece', '6cf0ff', 'KAYIT', 'mavi', p=.4, tohum=16),
    studyo_kule=lambda f: cephe(f, 118, 5, 'mor', 'ffd860', 'STÜDYO', 'altin', p=.8, tohum=17, ek=yildiz_ek),
    kurs=lambda f: cephe(f, 126, 2, 'turk', 'fff2a8', 'DANS KURSU', 'pembe', giris='kapi', tohum=18, k=1),
    kurs_vokal=lambda f: cephe(f, 130, 2, 'pembe', 'fff2a8', 'MÜZİK EVİ', 'altin', giris='kapi', tohum=26, k=1),
    kurs_rap=lambda f: cephe(f, 138, 2, 'gece', '6cf0e0', 'RAP ATÖLYE', 'turk', p=.4, giris='kapi', tohum=27, k=1),
    kozmik=lambda f: cephe(f, 142, 5, 'gece', '6cf0e0', 'KOZMİK', 'turk', p=.7, tohum=19, ek=anten),
    gece_sefasi=lambda f: cephe(f, 150, 4, 'mor', 'ff9ad0', 'GECE SEFASI', 'lila', p=.7, tohum=20, k=1, ek=teras_ek),
    neon_kugu=lambda f: cephe(f, 146, 4, 'beyaz', '84ecf4', 'NEON KUĞU', 'mavi', p=.8, tohum=21, k=1, ek=anten),
    manifesto=lambda f: cephe(f, 156, 4, 'pembe', 'ffd860', 'MANİFESTO', 'altin', p=.85, tohum=22, k=1, ek=yildiz_ek),
    salon=lambda f: cephe(f, 168, 2, 'pembe', 'fff2a8', 'KONSER', 'altin', p=.9, tohum=23, ek=yildiz_ek),
    kulup=lambda f: cephe(f, 124, 2, 'gece', 'ff4fa8', 'GECE', 'pembe', p=.4, giris='kapi', tohum=24),
    tv=lambda f: cephe(f, 150, 4, 'mavi', 'c8f4ff', 'KANAL 7', 'kirmizi', p=.9, tohum=25, ek=anten),
    arena=stadyum, park=parkkapi)

if __name__ == '__main__':
    ims = []
    for t in ('sehir', 'mahalle', 'sahil'):
        a = yaz(f'gok_{t}', gok, 1, 128, tip=t); b = yaz(f'sokak_{t}', sokak, 1, 255, tip=t); a = a.copy(); a.alpha_composite(b); a.alpha_composite(yaz('sokak_on', on, 1)); ims.append(a)
    for f in (motor, araba, minibus, otobus):
        ims.append(yaz(f.__name__, f, 2))
    for k, f in BINA.items():
        ims.append(yaz(f'bina_{k}', f, 2))
    if len(sys.argv) > 1:
        pano([x for x in ims if x.width == GENIS], sys.argv[1] + '_sokak.png', 2, 1); pano([x for x in ims if x.width != GENIS], sys.argv[1] + '_bina.png', 6, 1)

"""Mekân çizim motoru: 2 kat çözünürlük, ışık, gölge ve parlak zemin.

Bir ekran pikseli = 2 sanat pikseli. Geniş oda 456x168, dar oda 222x168.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import harfler
from cizim import hx

OUT = Path(__file__).parents[2] / 'assets/pixel'
GENIS, DAR, H, YER = 456, 222, 168, 122
INK = hx('2a0f3e')
B4 = np.array(((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))) / 16 + 1 / 32
R = {k: [hx(x) for x in v.split()] for k, v in dict(       # koyu kontur -> parıltı
    pembe='4f0f45 a81c74 e83a94 ff74b4 ffc2e0', lila='2c1656 6a45a4 9a72d6 c6a2f4 efdcff', mavi='152a66 2450b4 3a8af0 6cc8ff c8f4ff',
    mor='1c0e42 38205e 5a34a0 8054cc b48cf0', gece='0e0828 1c1048 2b1a66 45309a 6a54c8', altin='5a2c14 b86a1c f0a830 ffd860 fff6c0',
    beyaz='4a3a78 b0a0d8 dcd0f4 f6eeff ffffff', gumus='2e2a50 6c6c9c a4a8d0 d4d8f4 ffffff', yesil='0c3a48 14707c 22a89c 5ce0c4 c0fff0',
    koyu='0c0820 1a1236 2a2050 443a78 6c60a8', kirmizi='4c0c28 a01c3c e03a5a ff7a8c ffc8cc', ten='6b2f3a c9785f eba585 fbcfa8 ffe6c9',
    seker='7a2a78 d070b8 ff9ad4 ffc4e8 fff0fa', turk='0c3a5a 1a7aa0 38b8d8 84ecf4 e0ffff').items()}


def c_(c):
    return hx(c) if isinstance(c, str) else c


class Sahne:
    def __init__(self, w=GENIS, fr=0, h=H, saydam=False):
        self.w, self.h, self.fr, self.saydam = w, h, fr, saydam
        self.im = Image.new('RGBA', (w, h), (0, 0, 0, 0 if saydam else 255)); self.d = ImageDraw.Draw(self.im)

    # ── temel ──
    def r(self, x, y, w, h, c, o=None):
        if w > 0 and h > 0:
            self.d.rectangle((x, y, x + w - 1, y + h - 1), fill=c_(c), outline=o)

    def e(self, x0, y0, x1, y1, c, o=None):
        self.d.ellipse((x0, y0, x1, y1), fill=c_(c) if c else None, outline=c_(o) if o else None)

    def l(self, pts, c, w=1):
        self.d.line(pts, fill=c_(c), width=w)

    def p(self, pts, c, o=None):
        self.d.polygon(pts, fill=c_(c), outline=o)

    def nokta(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.im.putpixel((int(x), int(y)), (*c_(c), 255))

    def yaz(self, x, y, t, c, k=1, golge=None):
        if golge:
            harfler.draw(self.d, x + k, y + k, t, c_(golge), k=k)
        harfler.draw(self.d, x, y, t, c_(c), k=k)

    def tara(self, x, y, w, h, renkler):
        """Dikey geçiş: düz bantlar, yalnızca birleşimlerde tarama."""
        x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, self.w), min(y + h, self.h)
        if x1 <= x0 or y1 <= y0:
            return
        cs = np.array([c_(c) for c in renkler], float); n = len(cs) - 1
        yy, xx = np.mgrid[y0:y1, x0:x1]
        t = np.clip((yy - y) / max(1, h - 1) * n, 0, n - 1e-6); i = t.astype(int); f = np.clip((t - i - .5) * 1.9 + .5, 0, 1)
        k = i + (f > B4[yy % 4, xx % 4]); a = np.array(self.im); a[y0:y1, x0:x1, :3] = cs[np.minimum(k, n)]; a[y0:y1, x0:x1, 3] = 255
        self._koy(a)

    def _koy(self, a):
        self.im = Image.fromarray(a.astype(np.uint8), 'RGBA'); self.d = ImageDraw.Draw(self.im)

    def isik(self, cx, cy, rx, ry, c, g=.5, kat=5):
        """Halka halka taranmış yumuşak ışık."""
        a = np.array(self.im).astype(float); yy, xx = np.mgrid[0:self.h, 0:self.w]
        d = np.clip(1 - np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2), 0, 1) * kat
        k = (np.floor(d) + (d % 1 > B4[yy % 4, xx % 4])) / kat * g
        k = k * (a[..., 3] > 0)
        a[..., :3] += (np.array(c_(c)) - a[..., :3] * .35) * k[..., None]
        a[..., :3] = np.clip(a[..., :3], 0, 255); self._koy(a)

    def huzme(self, x, x2, yari, c, y2, g=.42, y1=8):
        """Sahne ışığı: ortası parlak, kenarı taranmış."""
        a = np.array(self.im).astype(float); yy, xx = np.mgrid[0:self.h, 0:self.w]
        t = np.clip((yy - y1) / max(1, y2 - y1), 0, 1); w = 2 + yari * t; d = 1 - np.abs(xx - (x + (x2 - x) * t)) / w
        k = np.clip(d, 0, 1) * 3 * (1 - t * .45); k = (np.floor(k) + (k % 1 > B4[yy % 4, xx % 4])) / 3 * g * ((yy >= y1) & (yy <= y2))
        a[..., :3] += (np.array(c_(c)) - a[..., :3] * .3) * k[..., None]; a[..., :3] = np.clip(a[..., :3], 0, 255); self._koy(a)

    def karart(self, x, y, w, h, g=.35, yuvarlak=True):
        a = np.array(self.im).astype(float); yy, xx = np.mgrid[0:self.h, 0:self.w]
        if yuvarlak:
            d = 1 - np.sqrt(((xx - x - w / 2) / (w / 2)) ** 2 + ((yy - y - h / 2) / (h / 2)) ** 2); m = d * 3 > B4[yy % 4, xx % 4]
        else:
            m = (xx >= x) & (xx < x + w) & (yy >= y) & (yy < y + h)
        m = m & (a[..., 3] > 0)
        a[m, :3] = a[m, :3] * (1 - g) + np.array(INK) * g * .5; self._koy(a)

    def yansit(self, y0=YER, g=.2):
        """Parlak zemin: üstteki sahneyi tarayarak yansıtır."""
        a = np.array(self.im).astype(float); n = self.h - y0 - 4
        for j in range(n):
            s = y0 - 2 - j; k = g * (1 - j / n)
            m = B4[(y0 + 4 + j) % 4, np.arange(self.w) % 4] < .75
            a[y0 + 4 + j, m, :3] = a[y0 + 4 + j, m, :3] * (1 - k) + a[s, m, :3] * k
        self._koy(a)

    # ── yapı ──
    def duvar(self, renkler, desen=None, dc=None):
        self.tara(0, 0, self.w, YER, renkler)
        if desen:
            dc = c_(dc); a = np.array(self.im).astype(float); yy, xx = np.mgrid[0:self.h, 0:self.w]; ic = (yy > 9) & (yy < YER - 8)
            m = {'cizgi': (xx % 24 < 12), 'panel': (xx % 57 < 1) | ((yy == 78) & (xx % 57 > 3) & (xx % 57 < 54)),
                 'kare': ((xx % 22 == 0) | (yy % 22 == 0)), 'nokta': ((xx + yy // 12 * 9) % 18 < 2) & (yy % 12 < 2),
                 'dalga': np.abs((yy % 26) - 13 - np.round(4 * np.sin(xx / 14))) < 1, 'kapitone': (((xx + yy) % 26 == 0) | ((xx - yy) % 26 == 0))}[desen] & ic
            a[m, :3] = a[m, :3] * .72 + np.array(dc) * .28; self._koy(a)

    def zemin(self, renkler, tip='karo', c2=None):
        self.tara(0, YER, self.w, H - YER, renkler); c2 = c_(c2 or renkler[-1])
        if tip == 'karo':                                       # kaçış noktalı karolar
            for y in (YER + 6, YER + 15, YER + 28):
                self.r(0, y, self.w, 1, c2)
            for i in range(-8, 9):
                self.l((self.w // 2 + i * 34, YER, self.w // 2 + i * 62, H), c2)
        elif tip == 'serit':
            for i, y in enumerate((YER + 5, YER + 12, YER + 21, YER + 33)):
                self.r(0, y, self.w, 1, c2)
                for x in range((i * 47) % 90, self.w, 90):
                    self.r(x, y, 1, (7, 9, 12, 13)[i], c2)
        elif tip == 'hali':
            for i in range(170):
                self.nokta((i * 97) % self.w, YER + 5 + (i * 31) % 40, c2)
        self.r(0, YER - 5, self.w, 5, renkler[0]); self.r(0, YER - 5, self.w, 1, c2); self.r(0, YER, self.w, 1, INK); self.karart(0, YER + 1, self.w, 3, .3, False)

    def led(self, c, y=3, h=2):
        self.r(0, 0, self.w, y, INK); self.r(0, y, self.w, h, c); self.r(0, y, self.w, 1, 'ffffff')
        a = np.array(self.im).astype(float)
        for j in range(16):
            k = (1 - j / 16) * .5; m = B4[(y + h + j) % 4, np.arange(self.w) % 4] < k * 1.6
            a[y + h + j, m, :3] = np.clip(a[y + h + j, m, :3] * .6 + np.array(c_(c)) * .5, 0, 255)
        self._koy(a)

    def kutu(self, x, y, w, h, rp, o=True, golge=False):
        """Işığı soldan üstten alan kutu."""
        rp = R[rp] if isinstance(rp, str) else rp
        if golge:
            self.karart(x - 4, y + h - 4, w + 10, 10, .4)
        self.r(x, y, w, h, rp[2], rp[0] if o else None); k = 1 if o else 0
        self.r(x + k, y + k, w - 2 * k, 1, rp[4]); self.r(x + k, y + k + 1, w - 2 * k, 1, rp[3]); self.r(x + k, y + k, 1, h - 2 * k, rp[3])
        self.r(x + w - k - 1, y + k + 1, 1, h - 2 * k - 1, rp[1]); self.r(x + k, y + h - k - 1, w - 2 * k, 1, rp[1])
        if h > 14:
            self.r(x + k + 1, y + h - k - 3, w - 2 * k - 2, 2, rp[1])

    def top(self, x, y, r, rp):
        rp = R[rp] if isinstance(rp, str) else rp
        self.e(x - r, y - r, x + r, y + r, rp[1], rp[0]); self.e(x - r + 1, y - r + 1, x + r - 3, y + r - 3, rp[2])
        if r > 4:
            self.e(x - r + 2, y - r + 2, x + r // 3, y + r // 3, rp[3]); self.r(x - r // 2, y - r // 2, 2, 2, rp[4])

    def yildiz(self, x, y, c='ffffff', n=2):
        self.r(x - n, y, 2 * n + 1, 1, c); self.r(x, y - n, 1, 2 * n + 1, c); self.r(x, y, 1, 1, 'ffffff')
        if n > 2:
            self.r(x - 1, y - 1, 3, 3, c); self.r(x, y, 1, 1, 'ffffff')

    # ── manzara ──
    def sehir(self, x, y, w, h, gok=('1c1048', '3a1a78', '8a2c9c', 'e0508c'), sik=1, tohum=1):
        self.tara(x, y, w, h, gok); rng = np.random.RandomState(tohum)
        for _ in range(w * h // 420):
            a, b = x + rng.randint(w), y + rng.randint(max(1, h // 2)); self.r(a, b, 1, 1, 'ffffff' if (a + self.fr) % 5 else 'c6a2f4')
        for kat, (c, kc, lo, hi) in enumerate((('4a2088', '7a3cb0', .35, .75), ('1e1048', 'ff74b4', .2, .55))):
            i = x
            while i < x + w:
                bw = int(rng.randint(9, 20) * (1 + kat * .3)); bh = int(h * (lo + rng.rand() * (hi - lo))); bw = min(bw, x + w - i)
                self.r(i, y + h - bh, bw, bh, c); self.r(i, y + h - bh, bw, 1, kc)
                if bw > 12 and rng.rand() < .4:
                    self.r(i + bw // 2, y + h - bh - 5, 1, 5, c); self.r(i + bw // 2, y + h - bh - 6, 1, 1, 'ff4f94' if self.fr % 2 else '7a1450')
                for q in range(i + 2, i + bw - 2, 3):
                    for b in range(y + h - bh + 3, y + h - 1, 4):
                        if rng.rand() < (.18, .38)[kat] * sik:
                            self.r(q, b, 1, 2, ('fff2a8', '6cc8ff', 'ff9ad0')[rng.randint(3)] if rng.rand() < .95 or self.fr % 2 else c)
                i += bw + (0 if kat else rng.randint(0, 3))

    def pencere(self, x, y, w, h, cerceve='beyaz', bol=2, **kw):
        self.kutu(x, y, w, h, cerceve); self.sehir(x + 4, y + 4, w - 8, h - 8, **kw)
        for i in range(1, bol):
            self.r(x + i * w // bol - 1, y + 4, 3, h - 8, R[cerceve][3]); self.r(x + i * w // bol + 1, y + 4, 1, h - 8, R[cerceve][1])
        for i in range(bol):                                    # cam parıltısı
            a = x + 8 + i * w // bol; m = min(h - 14, w // bol - 16)
            if m > 6:
                self.l((a, y + 6 + m, a + m, y + 6), 'b48cf0'); self.l((a + 4, y + 6 + m, a + 4 + m, y + 6), '8054cc')
        self.kutu(x - 3, y + h - 3, w + 6, 6, cerceve)

    # ── eşya ──
    def bitki(self, x, y, b=1, saksi='pembe'):
        self.karart(x - 3, y + 26, 26, 8, .4); self.kutu(x + 2, y + 15, 17, 16, saksi); self.kutu(x, y + 12, 21, 5, saksi)
        for a, q, c in ((-3, 3, 1), (16, 4, 1), (2, -3, 1), (13, -4, 2), (7, -9, 2), (0, 8, 2), (15, 9, 3), (8, 1, 3)):
            g = R['yesil']; dx = (self.fr % 4 > 1) * (1 if q < 0 else 0); self.e(x + a - 1 + dx, y + q, x + a + 7 + dx, y + q + 11, g[c], g[0]); self.l((x + a + 3 + dx, y + q + 2, x + a + 3 + dx, y + q + 8), g[min(4, c + 1)])

    def hoparlor(self, x, y, w=36, h=80, c='pembe'):
        self.karart(x - 4, y + h - 5, w + 8, 11, .45); self.kutu(x, y, w, h, 'koyu'); n = self.fr % 2
        for cy, r in ((y + h * .27, w * .24), (y + h * .66, w * .38)):
            cx = x + w / 2; self.e(cx - r - n, cy - r - n, cx + r + n, cy + r + n, R[c][1 + n], R[c][3]); self.e(cx - r * .7, cy - r * .7, cx + r * .7, cy + r * .7, '1a1236', R['koyu'][3]); self.e(cx - r * .3, cy - r * .3, cx + r * .3, cy + r * .3, R[c][2 + n])
        self.r(x + 4, y + 4, 2, 2, '6cf0e0' if n else 'ff4f94')

    def lamba(self, x, y, h=60, c='altin'):
        self.karart(x - 9, y + h - 4, 22, 8, .4); self.r(x, y + 14, 2, h - 14, R['gumus'][2]); self.r(x - 6, y + h - 2, 14, 3, R['gumus'][1], INK)
        self.p([(x - 6, y), (x + 7, y), (x + 12, y + 15), (x - 11, y + 15)], R[c][3], INK); self.r(x - 5, y + 2, 5, 11, R[c][4]); self.isik(x, y + 14, 46, 42, R[c][3], .34)

    def ampuller(self, x, y, n, ara=16, sark=5):
        for i in range(n):
            a, b = x + i * ara, y + (0, sark // 2, sark, sark // 2)[i % 4]; b2 = y + (0, sark // 2, sark, sark // 2)[(i + 1) % 4]
            self.l((a, b, a + ara, b2), '38205e'); on = (i + self.fr) % 3; c = ('ff74b4', 'fff2a8', '84ecf4')[i % 3]
            self.e(a - 2, b + 1, a + 2, b + 6, c if on else R['mor'][3], INK); self.r(a - 1, b + 2, 1, 2, 'ffffff')

    def tablo(self, x, y, w, h, c1, c2, sekil='yildiz'):
        self.kutu(x, y, w, h, 'beyaz'); self.tara(x + 3, y + 3, w - 6, h - 6, (c1, c2)); cx, cy = x + w // 2, y + h // 2
        if sekil == 'yildiz':
            self.yildiz(cx, cy, 'ffffff', min(w, h) // 4)
        elif sekil == 'kisi':
            self.e(cx - 4, cy - 7, cx + 4, cy + 1, 'fbcfa8', INK); self.e(cx - 5, cy - 8, cx + 5, cy - 2, '43222a'); self.p([(cx - 8, y + h - 4), (cx - 5, cy + 2), (cx + 5, cy + 2), (cx + 8, y + h - 4)], 'e83a94', INK)
        elif sekil == 'dalga':
            for i in range(w - 8):
                self.r(x + 4 + i, cy + int(3 * np.sin(i / 3)), 1, 2, 'fff2a8')

    def plak(self, x, y, r, c='altin'):
        self.e(x - r, y - r, x + r, y + r, R[c][2], INK); self.e(x - r + 3, y - r + 3, x + r - 3, y + r - 3, None, R[c][1]); self.p([(x, y), (x - r + 2, y - r // 3), (x - r // 2, y - r + 2)], R[c][4]); self.e(x - 3, y - 3, x + 3, y + 3, 'e83a94', INK); self.nokta(x, y, INK)

    def yatak(self, x, y, w, rp, ort, yas='beyaz'):
        """Yandan yatak; y yastığın üstü."""
        rp, ort = R[rp], R[ort]; self.karart(x - 4, y + 52, w + 10, 13, .5)
        self.kutu(x, y - 10, 13, 70, rp); self.e(x - 1, y - 14, x + 13, y - 2, rp[3], rp[0]); self.kutu(x + w - 11, y + 12, 11, 48, rp); self.kutu(x + 10, y + 36, w - 18, 17, rp)
        self.kutu(x + 13, y + 18, w - 24, 20, yas); self.e(x + 15, y + 4, x + 50, y + 27, R[yas][3], R[yas][0]); self.e(x + 19, y + 7, x + 40, y + 17, 'ffffff')
        self.kutu(x + 47, y + 13, w - 58, 32, ort); self.r(x + 48, y + 14, w - 60, 7, ort[4]); self.r(x + 48, y + 21, w - 60, 1, ort[1])
        for i in range(x + 58, x + w - 16, 17):
            self.yildiz(i, y + 29 + (i // 17 % 2) * 6, ort[4], 1); self.l((i + 6, y + 23, i + 4, y + 43), ort[1])

    def kanepe(self, x, y, w, rp, yas=('seker', 'altin')):
        rp = R[rp]; self.karart(x - 5, y + 48, w + 10, 13, .5); self.kutu(x + 8, y, w - 16, 34, rp); n = (w - 28) // 2
        for i in range(2):
            self.kutu(x + 14 + i * n, y + 5, n, 24, rp); self.kutu(x + 14 + i * n, y + 27, n, 13, rp)
        self.kutu(x + 8, y + 38, w - 16, 14, rp); self.kutu(x, y + 14, 16, 40, rp); self.kutu(x + w - 16, y + 14, 16, 40, rp); self.e(x, y + 9, x + 15, y + 20, rp[3], rp[0]); self.e(x + w - 16, y + 9, x + w - 1, y + 20, rp[3], rp[0])
        for i, c in enumerate(yas):
            self.kutu(x + 20 + i * (w - 60), y + 11, 20, 18, c)

    def masa(self, x, y, w, h=30, rp='beyaz'):
        rp = R[rp]; self.karart(x, y + h - 2, w, 9, .4); self.r(x + 5, y + 5, 5, h, rp[1], rp[0]); self.r(x + w - 10, y + 5, 5, h, rp[1], rp[0]); self.kutu(x, y, w, 7, rp)

    def tabure(self, x, y, c='pembe'):
        self.karart(x - 3, y + 24, 24, 8, .4); self.r(x + 8, y + 5, 3, 21, R['gumus'][2], INK); self.r(x + 2, y + 25, 15, 3, R['gumus'][1], INK); self.kutu(x, y, 19, 7, c)

    def ekran(self, x, y, w, h, tip='dalga'):
        self.kutu(x, y, w, h, 'koyu'); self.r(x + 3, y + 3, w - 6, h - 6, '120a34'); f = self.fr
        if tip == 'dalga':
            for i in range((w - 10) // 4):
                n = 2 + (i * 7 + f * 5 + i * i) % (h - 14); [self.r(x + 5 + i * 4, y + h - 6 - q, 3, 1, ('3a8af0', '6cc8ff', 'c060f0', 'ff74b4', 'ffd860')[min(4, q * 5 // (h - 12))]) for q in range(0, n, 2)]
        elif tip == 'iz':
            for j in range((h - 8) // 6):
                a = 4 + (j * 13) % 14; [self.r(x + a + i * 17, y + 5 + j * 6, 13 - (i + j) % 3 * 3, 4, ('e83a94', '3a8af0', 'f0a830', '22a89c', '8054cc')[(i + j) % 5]) for i in range((w - a - 6) // 17)]
            self.r(x + 6 + (f * 13) % max(1, w - 14), y + 3, 1, h - 6, 'ffffff')
        self.l((x + 5, y + h - 6, x + h - 6, y + 5), '2b1a66')

    def bitti(self):
        return self.im


def yaz(ad, fn, kare=4, renk=200, **kw):
    fs = [fn(i, **kw) for i in range(kare)]
    fs = [x.im if isinstance(x, Sahne) else x for x in fs]
    o = Image.new('RGBA', (fs[0].width, fs[0].height * kare))
    for i, x in enumerate(fs):
        o.paste(x, (0, i * x.height))
    saydam = np.array(o)[..., 3].min() < 255
    (o.quantize(min(renk, 255), method=Image.Quantize.FASTOCTREE, dither=0) if saydam else o.convert('RGB').quantize(renk, dither=0)).save(OUT / f'{ad}.png', optimize=True)
    return fs[0]


def pano(ims, yol, sut=2, k=2, bg=(20, 14, 40)):
    """Önizleme: kareleri yan yana dizer."""
    w, h = max(i.width for i in ims) + 6, max(i.height for i in ims) + 6
    v = Image.new('RGB', (w * sut, h * (-(-len(ims) // sut))), bg)
    for i, x in enumerate(ims):
        v.paste(x.convert('RGB'), (i % sut * w + 3, i // sut * h + 3), x if x.mode == 'RGBA' else None)
    v.resize((v.width * k, v.height * k), 0).save(yol)

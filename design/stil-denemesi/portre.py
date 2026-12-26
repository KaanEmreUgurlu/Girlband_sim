"""Katmanlı piksel portre çizici (64x64). Stil denemesi; oyun bunu kullanmaz."""
import math
import numpy as np
from PIL import Image, ImageDraw

N = 64
CX = 32


def hx(s):
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def ramp(s):
    return [hx(x) for x in s.split()]


# koyu (kontur) -> açık
SKIN = {
    'acik': ramp('6b2f3a c9785f eba585 fbcfa8 ffe6c9'),
    'bugday': ramp('5a2831 a85f45 d18d62 eab585 f8d3a4'),
    'esmer': ramp('43202b 854632 b06a45 ce8c5c e5ad7a'),
    'koyu': ramp('2c1722 5a2f2c 7d4736 a06346 bd8259'),
}
HAIR = {
    'pembe': ramp('5b1f45 a03a68 d9628a f394a6 ffc9c4'),
    'siyah': ramp('15121f 29243b 3d3852 5a5872 8c90a6'),
    'kizil': ramp('4a1420 8e2a24 c44a2a e87a3c fbb765'),
    'kahve': ramp('24121a 43222a 643434 8a4e3f b57652'),
    'turkuaz': ramp('12304a 1d5a6c 2d8b88 5dbd9f a8e6bd'),
    'sari': ramp('5e3420 a5662f d79a42 f3c866 fdeca6'),
}
CLOTH = {
    'krem': ramp('5a3b3a a8836a d5b48c efd9b0 fdf1d3'),
    'kirmizi': ramp('45121f 8a2230 bd3a3c de6450 f59a78'),
    'yesil': ramp('16302b 2a5945 467f52 74a861 aed180'),
    'mavi': ramp('17213f 2b4270 416da0 6b9cc4 a9cfe0'),
    'mor': ramp('2b1838 52305f 7c4a86 a870a5 d5a2c4'),
    'deri': ramp('120f18 25202c 3a3342 5a5160 867c88'),
    'hardal': ramp('51290f 9a5a1e cc8a2c e9b548 fadb80'),
    'fusya': ramp('4f0f45 a81c74 e83a94 ff74b4 ffc2e0'),
    'lila': ramp('38205e 6a45a4 9a72d6 c6a2f4 efdcff'),
    'gumus': ramp('3a3460 7c7cae b0b4dc dcdff6 ffffff'),
    'neon': ramp('152a66 2450b4 3a8af0 6cc8ff c8f4ff'),
    'siyah': ramp('0e0a1c 1f1838 352a58 5c4a8c b49ce8'),
}
LINE = hx('3a1a28')


def poly(*pts):
    im = Image.new('1', (N, N))
    ImageDraw.Draw(im).polygon(pts, fill=1, outline=1)
    return np.array(im)


def sym(*half):
    """Yarı profil: (yarı genişlik, y) listesi -> simetrik çokgen."""
    r = [(CX + w, y) for w, y in half]
    l = [(CX - 1 - w, y) for w, y in reversed(half)]
    return poly(*r, *l)


def oval(x0, y0, x1, y1):
    im = Image.new('1', (N, N))
    ImageDraw.Draw(im).ellipse((x0, y0, x1, y1), fill=1)
    return np.array(im)


def shift(m, dx, dy):
    o = np.zeros_like(m)
    ys, xs = np.nonzero(m)
    ys, xs = ys + dy, xs + dx
    k = (ys >= 0) & (ys < N) & (xs >= 0) & (xs < N)
    o[ys[k], xs[k]] = True
    return o


def inner_edge(m):
    p = np.pad(m, 1, constant_values=False)
    p[-1, 1:-1] = m[-1]  # alt kenar çizgi almasın (büst kadrajdan taşar)
    full = p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
    return m & ~full


class Canvas:
    def __init__(self):
        self.a = np.zeros((N, N, 4), np.uint8)

    def fill(self, m, c):
        self.a[m] = (*c, 255)

    def tones(self, m, lvl, r, outline=True):
        for t in range(5):
            self.fill(m & (lvl == t), r[t])
        if outline:
            self.fill(inner_edge(m), r[0])

    def px(self, x, y, c):
        if 0 <= x < N and 0 <= y < N:
            self.a[y, x] = (*c, 255)

    def stamp(self, x, y, rows, pal, flip=False):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row[::-1] if flip else row):
                if ch in pal:
                    self.px(x + i, y + j, pal[ch])


Y, X = np.mgrid[0:N, 0:N]


def strands(m, cy=24, seed=0, wave=0.0):
    """Tepeden dökülen tutamlar + tepe parlaması."""
    dx = X - CX + 0.5
    top = Y < cy
    col = np.where(top, np.degrees(np.arctan2(dx, np.maximum(cy + 6 - Y, 1))) / 7,
                   dx / 2.1 + np.sin((Y + seed) / 4.0) * wave)
    k = np.floor(col).astype(int)
    h = ((k * 73856093) ^ (seed * 19349663)) % 7
    lvl = np.full((N, N), 2)
    lvl[h < 2] = 1
    lvl[h == 5] = 3
    d = np.hypot(dx * 0.9, Y - (cy + 4))
    ring = (d > 13 + h % 3) & (d < 17 + h % 2) & (dx < 9) & (Y < cy + 2)
    lvl[ring] = 3
    lvl[ring & (d > 14.5) & (h % 2 == 0) & (dx < 3)] = 4
    lvl[(dx > 12) & (lvl > 1)] -= 1
    return lvl


def curls(balls):
    m = np.zeros((N, N), bool)
    lvl = np.full((N, N), 2)
    for x, y, r in balls:
        d = np.hypot(X - x, Y - y)
        b = d <= r
        m |= b
        s = ((X - x) + (Y - y)) / r
        t = np.select([s < -0.95, s < -0.25, s < 0.7], [4, 3, 2], 1)
        lvl[b] = t[b]
        lvl[b & (d > r - 0.9) & (s > 0.3)] = 0
    return m, lvl


# ---------------------------------------------------------------- saçlar
def hair(style):
    """(arka maske, arka ton, ön maske, ön ton)"""
    head = sym((5, 7), (10, 9), (14, 14), (16, 20), (16, 27))
    if style == 'dalgali':
        back = sym((5, 7), (11, 9), (16, 15), (17, 26), (19, 33), (18, 39), (21, 46), (19, 52), (20, 57), (15, 60), (9, 56))
        front = head & ~poly((21, 29), (22, 25), (27, 22), (34, 18), (39, 22), (43, 26), (44, 40), (20, 40))
        front |= poly((15, 20), (20, 24), (20, 33), (18, 41), (15, 47), (13, 38)) | poly((48, 20), (44, 25), (44, 34), (47, 42), (49, 47), (51, 36))
        return back, strands(back, seed=3, wave=1.4) - 1, front, strands(front, seed=5, wave=.8)
    if style == 'kut':
        back = sym((5, 7), (11, 9), (16, 15), (18, 26), (19, 38), (18, 45), (10, 46))
        front = head & (Y <= 27 - ((X * 5) % 3 == 0))
        front |= poly((14, 20), (19, 24), (19, 40), (17, 45), (13, 44), (13, 30)) | poly((49, 20), (44, 24), (44, 40), (46, 45), (50, 44), (50, 30))
        return back, strands(back, seed=2) - 1, front, strands(front, seed=9)
    if style == 'atkuyrugu':
        tail = poly((44, 9), (51, 7), (57, 12), (60, 22), (59, 34), (61, 45), (56, 54), (52, 46), (52, 32), (50, 22), (44, 16))
        back = tail | sym((5, 7), (11, 9), (15, 15), (16, 26), (14, 33))
        front = head & ~poly((19, 34), (20, 27), (24, 24), (30, 23), (38, 17), (43, 22), (44, 27), (45, 34))
        front |= poly((16, 20), (20, 24), (19, 32), (17, 37), (15, 30)) | poly((47, 20), (44, 24), (45, 31), (47, 35), (48, 28))
        return back, strands(back, seed=4, wave=1.2) - 0, front, strands(front, seed=7)
    if style == 'kivircik':
        rng = np.random.default_rng(4)
        balls = []
        for rad, r, n in ((19, 5, 17), (14, 5, 13)):
            for i in range(n):
                a = math.pi * (0.93 + 1.14 * i / (n - 1))
                balls.append((31.5 + math.cos(a) * rad * 1.02, 27 + math.sin(a) * rad * 1.02 + rng.integers(-1, 2), r))
        side = [(12, 34, 5), (51, 34, 5), (13, 40, 4), (50, 40, 4)]
        bm, bl = curls(side + balls)
        fb = [(20, 21, 4), (25, 18, 4), (31, 17, 4), (37, 18, 4), (43, 21, 4), (17, 26, 3), (46, 26, 3)]
        fm, fl = curls(fb)
        return bm, bl, fm, fl
    if style == 'topuz':
        bun, bl = curls([(13, 10, 8), (50, 10, 8)])
        cap = sym((5, 7), (11, 9), (15, 15), (16, 26), (14, 32))
        lvl = np.where(cap, strands(cap, seed=1), bl)
        front = head & ~poly((20, 30), (21, 25), (26, 24), (31, 18), (32, 18), (37, 24), (42, 25), (43, 30), (44, 38), (19, 38))
        front |= poly((16, 21), (20, 24), (19, 36), (18, 44), (16, 38)) | poly((47, 21), (43, 24), (44, 36), (45, 44), (47, 38))
        return bun | cap, lvl, front, strands(front, seed=6)
    if style == 'kisa':
        back = sym((5, 7), (12, 9), (17, 15), (17, 26), (15, 36), (10, 38))
        front = head | poly((17, 9), (27, 4), (24, 10)) | poly((28, 7), (40, 4), (40, 9)) | poly((42, 9), (50, 11), (47, 17))
        front &= ~poly((19, 36), (20, 30), (22, 27), (26, 28), (30, 23), (34, 27), (40, 20), (44, 26), (45, 36))
        front |= poly((15, 20), (19, 26), (18, 35), (15, 31)) | poly((48, 20), (45, 25), (45, 34), (48, 31))
        return back, strands(back, seed=8) - 1, front, strands(front, seed=11)
    raise ValueError(style)


# ---------------------------------------------------------------- kıyafet
def shrink(m):
    return m & ~inner_edge(m)


def sparkle(cv, x, y, big=False):
    w = hx('ffffff')
    cv.px(x, y, w)
    for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        cv.px(x + a, y + b, w if big else hx('ffd3ee'))
        if big:
            cv.px(x + 2 * a, y + 2 * b, hx('ffd3ee'))


def clothes(cv, kind, r, r2, skin):
    body = poly((0, 63), (2, 57), (8, 53), (20, 50), (26, 48), (37, 48), (43, 50), (55, 53), (61, 57), (63, 63))
    lvl = np.full((N, N), 2)
    lvl[(X + (Y - 50) * 1.6 < 27) & (Y < 57)] = 3
    lvl[X - (Y - 50) * .5 > 49] = 1
    lvl[(np.abs(X - 13) < 1) & (Y > 57)] = 1
    lvl[(np.abs(X - 50) < 1) & (Y > 57)] = 0
    cv.tones(body, lvl, r)
    if kind == 'kapuson':
        hood = poly((15, 53), (19, 47), (26, 47), (31, 56), (37, 47), (44, 47), (48, 53), (40, 60), (31, 63), (23, 60)) & ~poly((25, 46), (38, 46), (34, 54), (29, 54))
        cv.tones(hood, np.where(X < 31, 3, 2), r)
        for x in (27, 36):
            for y in range(57, 63):
                cv.px(x, y, r2[4 if y % 2 else 3])
    elif kind == 'ceket':
        inner = poly((25, 48), (38, 48), (37, 63), (26, 63))
        cv.tones(inner, np.full((N, N), 3), r2, False)
        for s in (0, 1):
            lap = poly((24, 47), (18, 52), (22, 57), (20, 59), (27, 63), (28, 58)) if not s else poly((39, 47), (45, 52), (41, 57), (43, 59), (36, 63), (35, 58))
            cv.tones(lap, np.where(X < 31, 4, 3), r)
        for p in ((12, 57), (12, 60), (51, 57)):
            cv.px(*p, hx('f3e3b0'))
    elif kind == 'kazak':
        col = poly((23, 47), (40, 47), (42, 53), (36, 56), (27, 56), (21, 53))
        cv.tones(col, np.where(X % 3 == 0, 1, 3), r)
        for y in range(58, 63, 2):
            for x in range(6, 58):
                if (x // 2 + y // 2) % 3 == 0 and cv.a[y, x, 3]:
                    cv.px(x, y, r2[3])
    elif kind == 'salopet':
        for x in (17, 41):
            strap = poly((x, 50), (x + 5, 50), (x + 5, 63), (x, 63))
            cv.tones(strap, np.full((N, N), 2), r2)
        bib = poly((19, 58), (44, 58), (44, 63), (19, 63))
        cv.tones(bib, np.where(X < 30, 3, 2), r2)
        for x in (19, 43):
            cv.stamp(x, 56, ['yy', 'yo'], {'y': hx('ffe08a'), 'o': hx('b8772c')})
    elif kind == 'esofman':
        cv.fill(poly((25, 48), (31, 57), (38, 48)), skin[2])
        for s in (-1, 1):
            c = poly((31 + s * 1, 57), (31 + s * 8, 46), (31 + s * 13, 50), (31 + s * 4, 62))
            cv.tones(c, np.full((N, N), 3), r2)
        for i in range(0, 13):
            for w in (0, 1, 3, 4):
                for s in (-1, 1):
                    x, y = 31 + s * (19 + i // 2 + w) + (s > 0), 52 + i
                    if y < N and 0 <= x < N and cv.a[y, x, 3]:
                        cv.px(x, y, r2[3])
        for y in range(58, N):
            cv.px(31, y, hx('f3e3b0'))
    elif kind == 'payet':
        cv.fill(poly((25, 48), (31, 54), (38, 48)), skin[2])
        rng = np.random.default_rng(7)
        t = rng.choice([1, 2, 2, 3, 3, 4], (N, N))
        t[(X > 47) & (t > 2)] = 2
        m = shrink(body)
        m &= cv.a[..., 0] != skin[2][0]
        for i in range(5):
            cv.fill(m & (t == i), r[i])
        cv.fill(m & (rng.random((N, N)) > .965), hx('ffffff'))
        for i in range(8):
            for w in (0, 1):
                cv.px(24 + i + w, 47 + i, r[3 + w]); cv.px(39 - i - w, 47 + i, r[3 + w])
    elif kind == 'gomlek':
        cv.fill(poly((26, 48), (31, 55), (37, 48)), skin[2])
        for s in (-1, 1):
            c = poly((31, 56), (31 + s * 7, 46), (31 + s * 12, 51), (31 + s * 7, 59))
            cv.tones(c, np.full((N, N), 4), r)
        cv.tones(poly((30, 57), (33, 57), (35, 63), (28, 63)), np.where((X + Y) % 5 < 2, 1, 3), r2)
        cv.tones(poly((29, 53), (34, 53), (33, 57), (30, 57)), np.full((N, N), 3), r2)


# ---------------------------------------------------------------- yüz
EYES = {  # sol göz (ekranın solu). L kirpik, D koyu iris, I iris, H parlama, W ak, S göz kapağı
    'acik': ['..LLLLL', '.LLLLLL', 'LLWDHDL', '..WDDDL', '..WIDIW', '..WIIIW', '...LLL.'],
    'mutlu': ['.......', '..LLLL.', '.LLLLLL', 'LL...LL', 'L.....L', '.......', '.......'],
    'yorgun': ['.......', '..SSSSS', '.LLLLLL', 'LLWDHDL', '..WIIIW', '...LLL.', '..SSS..'],
    'kizgin': ['.......', '.LLL...', '.LLLLLL', 'LLWDHDL', '..WIDIW', '..WIIIW', '...LLL.'],
    'uzgun': ['....LL.', '..LLLLL', '.LLDHDL', 'LLWDDDL', '..WIDHW', '..WHIIW', '...LLL.'],
}
BROWS = {
    'acik': [(0, 1), (1, 0), (2, 0), (3, 0), (4, 0), (5, 1)],
    'mutlu': [(0, 0), (1, -1), (2, -1), (3, -1), (4, -1), (5, 0)],
    'yorgun': [(0, 2), (1, 1), (2, 1), (3, 1), (4, 0), (5, 0)],
    'kizgin': [(0, 0), (1, 0), (2, 1), (3, 1), (4, 2), (5, 3)],
    'uzgun': [(0, 2), (1, 2), (2, 1), (3, 0), (4, 0), (5, -1)],
}
MOUTH = {
    'acik': (28, 41, ['L......L', '.LLLLLL.', '...PP...']),
    'mutlu': (27, 40, ['LLLLLLLLLL', '.LWWWWWWL.', '.LRRRRRRL.', '..LPPPPL..', '...LLLL...']),
    'yorgun': (29, 42, ['.LLLL.', 'L....L']),
    'kizgin': (28, 41, ['..LLLL..', '.LWWWWL.', 'LLLLLLLL']),
    'uzgun': (29, 42, ['.LLL..', 'L...LL']),
}


def portrait(p, mood='acik'):
    skin, hr = SKIN[p['ten']], HAIR[p['sac_renk']]
    iris = ramp(p['goz'])
    cv = Canvas()
    bm, bl, fm, fl = hair(p['sac'])
    cv.tones(bm, np.clip(bl, 1, 4), hr)
    # boyun
    neck = poly((26, 40), (37, 40), (37, 49), (39, 51), (31, 56), (24, 51), (26, 49))
    cv.tones(neck, np.where((Y < 49) | (X > 34), 1, 2), skin)
    clothes(cv, p['kiyafet'], CLOTH[p['renk']], CLOTH[p['renk2']], skin)
    # kulak + yüz
    for s in (-1, 1):
        x = 15 if s < 0 else 45
        ear = oval(x, 30, x + 4, 37)
        cv.tones(ear, np.full((N, N), 2), skin)
    face = sym((9, 13), (13, 18), (14, 25), (14, 34), (12, 39), (8, 44), (3, 47))
    lvl = np.full((N, N), 3)
    lvl[(X > 42) | ((X > 39) & (Y > 38)) | ((Y > 44) & (X > 33))] = 2
    lvl[(X < 24) & (Y > 33) & (Y < 38) & (X > 19)] = 4
    lvl[shift(fm, 1, 2) & (Y > 16)] = 2
    cv.tones(face, lvl, skin)
    # allık
    bl_c = tuple(int(skin[3][i] * .55 + hx('e8586a')[i] * .45) for i in range(3))
    for x0 in (20, 39):
        for x in range(x0, x0 + 5):
            cv.px(x, 39, bl_c)
            if x % 2 == 0:
                cv.px(x, 38, bl_c)
                cv.px(x + 1, 40, bl_c)
    if p.get('cil'):
        for q in ((22, 37), (25, 38), (28, 37), (36, 37), (39, 38), (42, 37)):
            cv.px(*q, skin[2])
    # burun
    cv.px(32, 37, skin[2]); cv.px(33, 38, skin[1]); cv.px(32, 38, skin[2]); cv.px(31, 37, skin[4])
    # gözler
    pal = {'L': LINE, 'D': iris[0], 'I': iris[2], 'H': hx('ffffff'), 'W': hx('fff6ea'), 'S': skin[2]}
    cv.stamp(20, 30, EYES[mood], pal)
    cv.stamp(37, 30, EYES[mood], pal, flip=True)
    if mood == 'uzgun':
        for q in ((21, 38), (21, 39)):
            cv.px(*q, hx('a9dcf0'))
    for dx, dy in BROWS[mood]:
        for s in (0, 1):
            x = 21 + dx if not s else 42 - dx
            cv.px(x, 27 + dy, hr[0] if p['sac_renk'] != 'siyah' else hr[1])
    x, y, rows = MOUTH[mood]
    cv.stamp(x, y, rows, {'L': LINE if mood != 'acik' else hx('8a3142'), 'W': hx('fff6ea'), 'R': hx('7c1f35'), 'P': hx('e0697a')})
    # ön saç
    cv.tones(fm, np.clip(fl, 1, 4), hr)
    gold = {'y': hx('ffe08a'), 'o': hx('c98a2e'), 'r': hx('ff5aa8'), 'R': hx('a81c74'), 'w': hx('fff6ea')}
    acc = p.get('aksesuar')
    if acc == 'halka':
        for x in (15, 45):
            cv.stamp(x, 38, ['.yy.', 'y..o', 'y..o', '.oo.'], gold)
    elif acc == 'toka':
        cv.stamp(41, 17, ['yy.yy', 'yoyoy', '.yoy.', 'yoyoy', 'yy.yy'], {**gold})
    elif acc == 'yildiz':
        cv.stamp(40, 14, ['...w...', '..www..', 'wwwwwww', '.wpppw.', '.wwpww.', 'ww...ww'], {'w': hx('fff2a8'), 'p': hx('ff74b4')})
    elif acc == 'bant':
        band = poly((15, 17), (21, 10), (31, 8), (42, 10), (48, 17), (47, 20), (41, 14), (31, 12), (22, 14), (17, 20))
        cv.tones(band, np.where(X < 28, 4, 3), CLOTH['fusya'])
    elif acc == 'kurdele':
        for x in (8, 45):
            cv.stamp(x, 16, ['rr.....rr', 'rRrr.rrRr', 'rrRrrrRrr', 'rRrr.rrRr', 'rr.....rr'], gold)
    elif acc == 'lastik':
        cv.stamp(43, 9, ['yy', 'yo', 'yo', 'yo', 'oo', 'oo'], gold)
    if p.get('tas'):
        for x, y in ((21, 38), (23, 39), (42, 38), (40, 39)):
            cv.px(x, y, hx(p['tas'])); cv.px(x, y - 1, hx('ffffff'))
    if p.get('mikrofon'):
        for x, y in ((46, 33), (46, 34), (46, 35), (45, 36), (45, 37), (44, 38), (43, 39), (42, 40), (41, 41), (40, 41)):
            cv.px(x, y, hx('1f1838'))
        cv.stamp(37, 40, ['.kk', 'kpk', 'kk.'], {'k': hx('1f1838'), 'p': hx('ff74b4')})
    for q in p.get('pirilti', ()):
        sparkle(cv, *q)
    return Image.fromarray(cv.a, 'RGBA')


CAST = [
    dict(ad='İpek', rol='Vokal', ten='acik', sac='dalgali', sac_renk='pembe', goz='4a2050 6a3a7a 9a5ab0', kiyafet='ceket', renk='gumus', renk2='fusya', alt='fusya', aksesuar='yildiz', tas='6cc8ff', pirilti=((13, 56), (50, 59, True))),
    dict(ad='Rüya', rol='Rap', ten='bugday', sac='kut', sac_renk='siyah', goz='3a1c1c 5c3020 8a5030', kiyafet='ceket', renk='siyah', renk2='fusya', alt='siyah', aksesuar='halka', mikrofon=True, pirilti=((15, 55, True),)),
    dict(ad='Defne', rol='Dans', ten='acik', sac='atkuyrugu', sac_renk='kizil', goz='1c4030 2f6a48 58a068', kiyafet='esofman', renk='fusya', renk2='gumus', alt='fusya', aksesuar='lastik', cil=True, pirilti=((12, 58),)),
    dict(ad='Nil', rol='Vokal', ten='koyu', sac='kivircik', sac_renk='kahve', goz='2a1418 4a2820 7a4830', kiyafet='payet', renk='lila', renk2='fusya', alt='lila', aksesuar='bant', tas='ff9ad0', pirilti=((14, 57, True), (46, 60))),
    dict(ad='Lina', rol='Visual', ten='esmer', sac='topuz', sac_renk='turkuaz', goz='14304a 24588a 4a90c8', kiyafet='salopet', renk='gumus', renk2='fusya', alt='fusya', aksesuar='kurdele', tas='fff2a8', pirilti=((52, 58),)),
    dict(ad='Ece', rol='Lider', ten='bugday', sac='kisa', sac_renk='sari', goz='1a2c50 2c5088 5a8cc8', kiyafet='gomlek', renk='neon', renk2='fusya', alt='gumus', mikrofon=True, pirilti=((13, 57, True),)),
]

if __name__ == '__main__':
    import sys
    ims = [portrait(c) for c in CAST] + [portrait(CAST[0], m) for m in ('mutlu', 'yorgun', 'kizgin', 'uzgun')] + [portrait(CAST[3], 'mutlu'), portrait(CAST[1], 'kizgin')]
    o = Image.new('RGB', (4 * 68 + 4, 3 * 68 + 4), hx('d9b27c'))
    for i, im in enumerate(ims):
        o.paste(im, (4 + i % 4 * 68, 4 + i // 4 * 68), im)
    o.resize((o.width * 5, o.height * 5), 0).save(sys.argv[1])

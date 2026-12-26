"""Gardırop katmanları: oyun içinde boyanır (lib/pixel/gorunus.dart).

İşaret pikselleri (R = grup, G = ton, B = 7): 1 saç, 2 ten, 3 kıyafet, 4 ikinci renk, 5 allık.
g_yuz: 60 yüz x 5 ifade · g_sac: saç x (arka, ön) · g_kiyafet · g_aksesuar
g_mini: küçük karakterin beş katmanı, 14 kare (minikler.py).
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import cizim
import minikler
from cizim import CLOTH, HAIR, SKIN, N, Canvas, clothes, hair, portrait
from karakterler import MOODS, cast

OUT = Path(__file__).parents[2] / 'assets/pixel'
SAC = ['dalgali', 'kut', 'atkuyrugu', 'kivircik', 'topuz', 'kisa', 'uzun_duz', 'iki_kuyruk', 'iki_orgu', 'yandan', 'kahkul_uzun', 'puf', 'lob', 'tepe_topuz', 'dik', 'dagin']
KIYAFET = ['ceket', 'esofman', 'payet', 'salopet', 'gomlek', 'tisort', 'firfir', 'bomber', 'kazak', 'kapuson', 'elbise', 'zirh', 'smokin', 'pelerin']
AKS = ['halka', 'inci', 'yildiz', 'kalp', 'gozluk', 'bere', 'bant', 'kurdele', 'mikrofon', 'tas']


def mark(g):
    return [(g, i, 7) for i in range(5)]


HAIR['_'], SKIN['_'], CLOTH['_1'], CLOTH['_2'] = mark(1), mark(2), mark(3), mark(4)


NECK = []


def bare(face, mood):
    """Saçsız, kıyafetsiz yüz: boyun, kulak, yüz, gözler, kaşlar."""
    c = dict(face, ten='_', sac_renk='_', aksesuar=None, tas=None, mikrofon=False, pirilti=())
    keep = cizim.hair, cizim.clothes, cizim.hx
    empty = np.zeros((N, N), bool)
    cizim.hair = lambda st: (empty, np.full((N, N), 2), empty, np.full((N, N), 2))
    # Kıyafetten önce çizilen boyun ayrı katmana gider.
    def cut(cv, *_):
        NECK[:] = [cv.a.copy()]; cv.a[...] = 0
    cizim.clothes = cut
    try:
        a = np.array(portrait(c, mood))
    finally:
        cizim.hair, cizim.clothes, cizim.hx = keep
    # allık işaret ten renginden karıştırılmıştı: (r, g, 7*.55 + mavi*.45)
    bl = tuple(int(mark(2)[3][i] * .55 + cizim.hx('e8586a')[i] * .45) for i in range(3))
    a[(a[..., :3] == bl).all(-1)] = (5, 0, 7, 255)
    return Image.fromarray(a, 'RGBA')


def layer(draw):
    cv = Canvas(); draw(cv)
    return Image.fromarray(cv.a, 'RGBA')


def accessory(k):
    """Aksesuarlı ve aksesuarsız portrenin farkı."""
    base = dict(cast()[6], aksesuar=None, tas=None, mikrofon=False, pirilti=())
    other = dict(base, mikrofon=True) if k == 'mikrofon' else dict(base, tas='6cc8ff') if k == 'tas' else dict(base, aksesuar=k)
    a, b = np.array(portrait(base)), np.array(portrait(other))
    b[(a == b).all(-1)] = 0
    return Image.fromarray(b, 'RGBA')


def mini_satirlari():
    """Küçük karakterin katmanları: arka saç, beden, ön saç, aksesuar, kalkan kol."""
    taban = dict(ten='_', sac='dalgali', sac_renk='_', renk='_1', renk2='_2', kiyafet='gomlek', aksesuar=None)
    kare = lambda i, **kw: [minikler.katmanlar({**taban, **kw}, f)[i] if i < 4 or f in (3, 4, 5, 6) else None for f in range(minikler.KARE)]
    return [kare(0, sac=s) for s in SAC] + [kare(1, kiyafet=k) for k in KIYAFET] + [kare(2, sac=s) for s in SAC] + \
        [kare(3, aksesuar=k) for k in AKS] + [kare(4, kiyafet=k) for k in KIYAFET]


def main():
    cs = cast()
    f = Image.new('RGBA', (320, 64 * 60))
    for i, c in enumerate(cs):
        for k, m in enumerate(MOODS):
            f.paste(bare(c, m), (k * 64, i * 64))
    h = Image.new('RGBA', (128, 64 * len(SAC)))
    for i, st in enumerate(SAC):
        bm, bl, fm, fl = hair(st)
        for k, (m, l) in enumerate(((bm, bl), (fm, fl))):
            h.paste(layer(lambda cv: cv.tones(m, np.clip(l, 1, 4), HAIR['_'])), (k * 64, i * 64))
    o = Image.new('RGBA', (64, 64 * (len(KIYAFET) + 1)))
    o.paste(Image.fromarray(NECK[0], 'RGBA'), (0, 64 * len(KIYAFET)))  # son satır boyun
    for i, k in enumerate(KIYAFET):
        o.paste(layer(lambda cv: clothes(cv, k, CLOTH['_1'], CLOTH['_2'], SKIN['_'])), (0, i * 64))
    a = Image.new('RGBA', (64, 64 * len(AKS)))
    for i, k in enumerate(AKS):
        a.paste(accessory(k), (0, i * 64))
    rows = mini_satirlari()
    w, hh = minikler.FW, minikler.FH
    m = Image.new('RGBA', (w * minikler.KARE, hh * len(rows)))
    for i, r in enumerate(rows):
        for k, x in enumerate(r):
            if x:
                m.paste(x, (k * w, i * hh))
    for n, im in (('yuz', f), ('sac', h), ('kiyafet', o), ('aksesuar', a), ('mini', m)):
        im.save(OUT / f'g_{n}.png', optimize=True)
    # Dart tablosu
    hexes = lambda r: '[' + ', '.join('0x%02X%02X%02X' % tuple(c) for c in r) + ']'
    acc = lambda c: c['aksesuar'] if c['aksesuar'] in AKS else 'mikrofon' if c.get('mikrofon') else 'tas' if c.get('tas') else ''
    pal = lambda d, name: f'const Map<String, List<int>> {name} = {{\n' + ''.join(f"  '{k}': {hexes(v)},\n" for k, v in d.items() if not k.startswith('_')) + '};\n'
    pop = {k: v for k, v in CLOTH.items() if k in ('fusya', 'lila', 'gumus', 'neon', 'siyah', 'mor', 'mavi', 'yesil', 'kirmizi', 'hardal', 'krem')}
    (OUT.parents[1] / 'lib/pixel/gorunus_veri.dart').write_text(
        '// design/pixel/gardirop.py üretir; elle değiştirme.\n\n' +
        ''.join(f'const List<String> {n} = {l!r};\n' for n, l in (('kHairStyles', SAC), ('kOutfitKeys', KIYAFET), ('kAccessoryKeys', AKS))) +
        pal(HAIR, 'kHairInk') + pal(SKIN, 'kSkinInk') + pal(pop, 'kClothInk') +
        '\n/// Her yüzün kendi görünüşü: ten, saç, saç rengi, kıyafet, iki renk, aksesuar.\nconst List<List<String>> kFaceLooks = [\n' +
        ''.join('  ' + repr([c['ten'], c['sac'], c['sac_renk'], c['kiyafet'], c['renk'], c['renk2'], acc(c)]) + ',\n' for c in cs) + '];\n', encoding='utf-8', newline='\n')
    if len(sys.argv) > 1:
        v = Image.new('RGB', (64 * 7, 64 * 2 + 60), (120, 90, 200))
        for i, k in enumerate(KIYAFET):
            p = portrait(dict(cs[(i * 7) % 60], kiyafet=k, renk='fusya' if i % 2 else 'neon', renk2='siyah')); v.paste(p, (i % 7 * 64, i // 7 * 64), p)
        for i, k in enumerate(KIYAFET[-4:]):
            p = minikler.mini(dict(cs[i], kiyafet=k), i); v.paste(p, (i * 60, 128), p)
        v.resize((v.width * 3, v.height * 3), 0).save(sys.argv[1])


if __name__ == '__main__':
    main()

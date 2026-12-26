"""60 karakteri üretir: assets/portraits/1..60.png (5 ifade yan yana, 320x64)."""
import random
import sys
from pathlib import Path

from PIL import Image

from cizim import portrait

MOODS = ('acik', 'mutlu', 'yorgun', 'kizgin', 'uzgun')
STYLES = ['dalgali', 'kut', 'atkuyrugu', 'kivircik', 'topuz', 'kisa', 'uzun_duz', 'iki_kuyruk', 'iki_orgu', 'yandan', 'kahkul_uzun', 'puf', 'lob', 'tepe_topuz']
NATURAL = ['siyah', 'koyukahve', 'kahve', 'bal', 'kizil', 'sari']
DYED = ['pembe', 'turkuaz', 'mavi', 'lila', 'platin', 'bordo']
SKINS = ['acik', 'bugday', 'esmer', 'koyu', 'bugday']
FACE = ['oval', 'yuvarlak', 'kalp', 'koseli']
EYE = ['yuvarlak', 'badem', 'kedi', 'iri', 'dusuk']
IRIS = ['4a2050 6a3a7a 9a5ab0', '3a1c1c 5c3020 8a5030', '1c4030 2f6a48 58a068', '14304a 24588a 4a90c8', '2a1418 4a2820 7a4830', '3a2a10 7a5a20 b89040', '30304a 5a5c80 8c90b8']
OUTFIT = ['ceket', 'esofman', 'payet', 'salopet', 'gomlek', 'tisort', 'firfir', 'bomber', 'kazak', 'kapuson']
COLORS = [('gumus', 'fusya'), ('siyah', 'fusya'), ('fusya', 'gumus'), ('lila', 'fusya'), ('neon', 'fusya'), ('fusya', 'neon'), ('siyah', 'neon'), ('lila', 'gumus'), ('neon', 'lila'), ('gumus', 'neon'), ('siyah', 'lila'), ('fusya', 'lila')]
ACC = {  # saça uyan aksesuarlar
    'topuz': ['kurdele', 'halka', None], 'atkuyrugu': ['lastik'], 'kivircik': ['bant', 'halka', None], 'kisa': ['halka', 'inci', 'gozluk', None],
    'puf': ['halka', 'inci', 'gozluk'], 'tepe_topuz': ['inci', 'halka', 'gozluk'], 'kut': ['halka', 'yildiz', 'bere', None], 'iki_kuyruk': ['yildiz', 'inci', None],
}


def cast():
    r = random.Random(2026)
    out, used = [], set()
    for i in range(60):
        st = STYLES[i % 14]
        while True:
            dyed = r.random() < .4
            col = r.choice(DYED if dyed else NATURAL)
            if (st, col) not in used:
                break
        used.add((st, col))
        ten = SKINS[(i * 3 + i // 5) % 5]
        if st in ('puf', 'kivircik') and r.random() < .5:
            ten = r.choice(['esmer', 'koyu'])
        kiy = OUTFIT[(i * 7 + i // 10) % 10]
        c1, c2 = COLORS[(i * 5 + i // 12) % 12]
        if kiy == 'payet' and c1 == 'siyah':
            c1 = 'lila'
        out.append(dict(
            ten=ten, sac=st, sac_renk=col, yuz=FACE[(i + i // 4) % 4], goz_tipi=EYE[(i * 2 + i // 5) % 5],
            goz=r.choice(IRIS), kiyafet=kiy, renk=c1, renk2=c2, aksesuar=r.choice(ACC.get(st, ['yildiz', 'kalp', 'halka', 'inci', 'bere', None])),
            tas=r.choice(['6cc8ff', 'ff9ad0', 'fff2a8']) if r.random() < .3 else None, mikrofon=r.random() < .15, cil=r.random() < .18, ben=r.random() < .15,
            pirilti=((13, 58, True),) if r.random() < .35 else ()))
    return out


def cevre():
    """Menajer modunda çıkmayan yüzler: ünlüler (61-74) ve anne (75)."""
    def k(ten, sac, renk, yuz, gt, goz, kiy, r1, r2, ak=None, **x):
        return dict(ten=ten, sac=sac, sac_renk=renk, yuz=yuz, goz_tipi=gt, goz=IRIS[goz], kiyafet=kiy, renk=r1, renk2=r2, aksesuar=ak, **x)
    e = dict(allik=False)
    return [
        k('bugday', 'dagin', 'koyukahve', 'koseli', 'badem', 1, 'bomber', 'neon', 'siyah', **e),
        k('acik', 'dik', 'siyah', 'oval', 'dusuk', 3, 'kapuson', 'lila', 'siyah', 'gozluk', **e),
        k('esmer', 'dagin', 'siyah', 'oval', 'badem', 4, 'gomlek', 'neon', 'gumus', **e),
        k('acik', 'lob', 'mavi', 'kalp', 'kedi', 0, 'ceket', 'siyah', 'neon', 'inci'),
        k('bugday', 'dalgali', 'koyukahve', 'oval', 'badem', 2, 'gomlek', 'gumus', 'lila', 'halka'),
        k('koyu', 'dik', 'platin', 'koseli', 'dusuk', 1, 'ceket', 'fusya', 'siyah', **e),
        k('acik', 'yandan', 'pembe', 'kalp', 'iri', 5, 'firfir', 'fusya', 'gumus', 'kalp', tas='ff9ad0'),
        k('bugday', 'dik', 'kizil', 'yuvarlak', 'yuvarlak', 2, 'tisort', 'gumus', 'neon', **e),
        k('esmer', 'kut', 'platin', 'koseli', 'kedi', 0, 'payet', 'gumus', 'siyah', 'halka'),
        k('bugday', 'dik', 'koyukahve', 'koseli', 'badem', 4, 'ceket', 'siyah', 'gumus', mikrofon=True, **e),
        k('esmer', 'uzun_duz', 'sari', 'kalp', 'iri', 3, 'payet', 'fusya', 'lila', 'yildiz', tas='fff2a8', pirilti=((13, 58, True),)),
        k('esmer', 'dik', 'siyah', 'oval', 'badem', 1, 'esofman', 'neon', 'gumus', **e),
        k('acik', 'dagin', 'bal', 'yuvarlak', 'dusuk', 5, 'gomlek', 'lila', 'siyah', 'gozluk', **e),
        k('koyu', 'topuz', 'bordo', 'yuvarlak', 'yuvarlak', 1, 'kazak', 'lila', 'fusya', 'halka'),
        k('bugday', 'lob', 'kahve', 'yuvarlak', 'dusuk', 1, 'kazak', 'lila', 'gumus'),
    ]


if __name__ == '__main__':
    out = Path(__file__).parents[2] / 'assets/portraits'
    out.mkdir(exist_ok=True)
    seen, sheets = {}, []
    for i, c in enumerate(cast() + cevre(), 1):
        im = Image.new('RGBA', (320, 64))
        for k, m in enumerate(MOODS):
            im.paste(portrait(c, m), (64 * k, 0))
        key = im.tobytes()
        assert key not in seen, f'{i} ile {seen[key]} aynı'
        seen[key] = i
        sheets.append(im)
        im.quantize(255, method=Image.Quantize.FASTOCTREE).save(out / f'{i}.png', optimize=True)
    if len(sys.argv) > 1:
        o = Image.new('RGB', (12 * 66, 7 * 66), (120, 90, 200))
        for i, im in enumerate(sheets):
            f = im.crop((0, 0, 64, 64)); o.paste(f, (i % 12 * 66 + 1, i // 12 * 66 + 1), f)
        o.resize((o.width * 2, o.height * 2), 0).save(sys.argv[1])
    print(len(sheets), 'karakter')

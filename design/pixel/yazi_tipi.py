"""harfler.py -> assets/fonts/GirlbandPixel.ttf  (gerekli: pip install fonttools)"""
import glob
import unicodedata
from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

import harfler
from harfler import G

EXTRA = """
( .# #. #. #. #. #. .#
) #. .# .# .# .# .# #.
[ ## #. #. #. #. #. ##
] ## .# .# .# .# .# ##
{ .## .#. .#. #.. .#. .#. .##
} ##. .#. .#. ..# .#. .#. ##.
< ... ..# .#. #.. .#. ..# ...
> ... #.. .#. ..# .#. #.. ...
= .... .... #### .... #### .... ....
_ ..... ..... ..... ..... ..... ..... #####
* ..... #.#.# .###. ##### .###. #.#.# .....
% ##..# ##.#. ...#. ..#.. .#... .#.## #..##
& .##.. #..#. #.#.. .#... #.#.# #..#. .##.#
# .#.#. .#.#. ##### .#.#. ##### .#.#. .#.#.
@ .###. #...# #.### #.#.# #.### #.... .###.
$ ..#.. .#### #.#.. .###. ..#.# ####. ..#..
; .. .. .# .. .. .. .# .# #.
| # # # # # # #
\\ #.... #.... .#... ..#.. ...#. ....# ....#
^ ..#.. .#.#. #...# ..... ..... ..... .....
~ ..... ..... .#... #.#.# ...#. ..... .....
` #. .# .. .. .. .. ..
— ....... ....... ....... ####### ....... ....... .......
– ..... ..... ..... ##### ..... ..... .....
─ ....... ....... ....... ####### ....... ....... .......
− ..... ..... ..... ##### ..... ..... .....
═ ....... ....... ####### ....... ####### ....... .......
• ... ... .#. ### .#. ... ...
… ..... ..... ..... ..... ..... ..... #.#.#
× ..... ..... #...# .#.#. ..#.. .#.#. #...#
± ..... ..#.. ..#.. ##### ..#.. ..#.. #####
≈ ..... .##.# #.##. ..... .##.# #.##. .....
≤ ...#. ..#.. .#... ..#.. ...#. ..... .###.
≥ .#... ..#.. ...#. ..#.. .#... ..... .###.
→ ..... ..#.. ...#. ##### ...#. ..#.. .....
← ..... ..#.. .#... ##### .#... ..#.. .....
↑ ..... ..#.. .###. #.#.# ..#.. ..#.. ..#..
↓ ..... ..#.. ..#.. ..#.. #.#.# .###. ..#..
▲ ..... ..... ..#.. ..#.. .###. .###. #####
▼ ..... ..... ##### .###. .###. ..#.. ..#..
“ #.# #.# ... ... ... ... ...
” #.# #.# ... ... ... ... ...
’ # # . . . . .
‘ # # . . . . .
"""
for line in EXTRA.strip('\n').split('\n'):
    k, *rows = line.split(' ')
    G[k] = (len(rows[0]), {(x, y) for y, r in enumerate(rows) for x, c in enumerate(r) if c == '#'})
for b, n in (('a', 'â'), ('u', 'û')):
    harfler._mark(b, n, {(1, 0), (3, 0), (2, -1)})
harfler._mark('ı', 'î', {(-0, 0)} | {(0, -1)})

U = 100          # bir piksel
ASC, DESC = 10, 3


def contours(cells):
    """Dolu hücreleri tek parça dış/iç kenarlara çevirir (dikiş izi olmaz)."""
    nxt = {}
    for x, y in cells:                      # y aşağı doğru; dolu taraf sağda
        for a, b, n in (((x, y), (x + 1, y), (x, y - 1)), ((x + 1, y), (x + 1, y + 1), (x + 1, y)),
                        ((x + 1, y + 1), (x, y + 1), (x, y + 1)), ((x, y + 1), (x, y), (x - 1, y))):
            if n not in cells:
                nxt.setdefault(a, []).append(b)
    out = []
    while nxt:
        start = cur = next(iter(nxt)); d = None; pts = []
        while True:
            opts = nxt[cur]
            # köşe köşe değen pikseller ayrı kalsın: sağa dönüşü seç
            pick = next((o for o in opts if d and (o[0] - cur[0], o[1] - cur[1]) == (-d[1], d[0])), opts[0])
            opts.remove(pick)
            if not opts:
                del nxt[cur]
            nd = (pick[0] - cur[0], pick[1] - cur[1])
            if nd != d:
                pts.append(cur)
            cur, d = pick, nd
            if cur == start:
                break
        out.append(pts)
    return out


def build(path):
    names, cmap, glyphs, adv = ['.notdef', 'space'], {32: 'space', 0xA0: 'space'}, {}, {}
    pen = TTGlyphPen(None); glyphs['space'] = pen.glyph(); adv['space'] = (4 * U, 0)
    pen = TTGlyphPen(None)
    for r in (((0, 0), (0, 700), (500, 700), (500, 0)), ((100, 100), (400, 100), (400, 600), (100, 600))):
        pen.moveTo(r[0]); [pen.lineTo(q) for q in r[1:]]; pen.closePath()
    glyphs['.notdef'] = pen.glyph(); adv['.notdef'] = (6 * U, 0)
    for ch, (w, cells) in G.items():
        n = f'u{ord(ch):04X}'; names.append(n); cmap[ord(ch)] = n
        pen = TTGlyphPen(None)
        for c in contours(set(cells)):
            q = [(x * U, (7 - y) * U) for x, y in c]
            pen.moveTo(q[0]); [pen.lineTo(p) for p in q[1:]]; pen.closePath()
        glyphs[n] = pen.glyph(); adv[n] = ((w + 1) * U, min((x for x, _ in cells), default=0) * U)
    fb = FontBuilder(10 * U, isTTF=True)
    fb.setupGlyphOrder(names); fb.setupCharacterMap(cmap); fb.setupGlyf(glyphs); fb.setupHorizontalMetrics(adv)
    fb.setupHorizontalHeader(ascent=ASC * U, descent=-DESC * U)
    fb.setupNameTable({'familyName': 'GirlbandPixel', 'styleName': 'Regular'})
    fb.setupOS2(sTypoAscender=ASC * U, sTypoDescender=-DESC * U, usWinAscent=ASC * U, usWinDescent=DESC * U)
    fb.setupPost(); fb.save(path)
    return cmap


if __name__ == '__main__':
    root = Path(__file__).parents[2]
    cmap = build(root / 'assets/fonts/GirlbandPixel.ttf')
    used = set()
    for f in glob.glob(str(root / 'lib/**/*.dart'), recursive=True):
        if not f.endswith('.g.dart'):
            used |= set(open(f, encoding='utf-8').read())
    # emoji/simge (So, Mn, Cf, No) sistem yazı tipinden gelir
    miss = sorted(c for c in used if ord(c) > 32 and ord(c) not in cmap and unicodedata.category(c) not in ('So', 'Mn', 'Cf', 'No', 'Cs', 'Co', 'Sk'))
    assert not miss, f'yazı tipinde eksik: {miss}'
    print(len(cmap), 'karakter')

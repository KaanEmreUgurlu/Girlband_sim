"""Oyunun chiptune müzikleri ve efektleri. Hepsi burada, notadan üretilir.
Çalıştır: python design/pixel/sesler.py  ->  assets/audio/*.wav, lib/audio/concert_chart.dart"""
import re, wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/audio'
SR, OS = 22050, 4
rng = np.random.default_rng(6)
STEP = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)


def midi(n):
    m = re.fullmatch(r'([A-G])([#b]?)(\d)', n)
    return 12 * (int(m[3]) + 1) + STEP[m[1]] + {'#': 1, 'b': -1, '': 0}[m[2]]


def hz(m): return 440 * 2 ** ((m - 69) / 12)


def osc(kind, f, dur, vib=0.0, slide=0.0):
    n = int(dur * SR) * OS
    t = np.arange(n) / (SR * OS)
    fr = f * 2 ** (slide * t / 12) * (1 + vib * np.sin(2 * np.pi * 5.5 * t) * np.clip(t * 4 - .6, 0, 1))
    ph = np.cumsum(fr) / (SR * OS) % 1
    if kind == 'tri':
        w = 4 * np.abs(ph - .5) - 1
    elif kind == 'saw':
        w = 2 * ph - 1
    else:
        w = np.where(ph < kind, 1.0, -1.0) - (2 * kind - 1)
    return w.reshape(-1, OS).mean(1)


def env(n, a=.004, d=.12, s=.55, r=.05):
    t = np.arange(n) / SR
    e = np.minimum(t / a, 1) * (s + (1 - s) * np.exp(-t / d))
    k = min(n, int(r * SR))
    if k: e[-k:] *= np.linspace(1, 0, k)
    return e


def note(kind, m, dur, vol, **e):
    vib = e.pop('vib', 0)
    w = osc(kind, hz(m), dur, vib)
    return w * env(len(w), **e) * vol


def kick(v=.55):
    t = np.arange(int(.16 * SR)) / SR
    return np.sin(2 * np.pi * (45 * t + 110 * .03 * (1 - np.exp(-t / .03)))) * np.exp(-t / .06) * v


def noise(dur, decay, v, hi=True):
    x = rng.uniform(-1, 1, int(dur * SR))
    if hi: x = np.diff(x, prepend=0) * .6
    return x * np.exp(-np.arange(len(x)) / SR / decay) * v


def snare(v=.3):
    x = noise(.16, .05, v)
    t = np.arange(len(x)) / SR
    return x + np.sin(2 * np.pi * 190 * t) * np.exp(-t / .04) * v * .6


class Song:
    def __init__(s, bpm, bars):
        s.beat = 60 / bpm
        s.n = int(round(bars * 4 * s.beat * SR))
        s.buf = np.zeros(s.n)
        s.bars = bars

    def put(s, w, beat):
        i = int(beat * s.beat * SR) % s.n
        while len(w):  # sona taşan kuyruk başa sarar: döngü pürüzsüz
            k = min(len(w), s.n - i)
            s.buf[i:i + k] += w[:k]
            w, i = w[k:], 0

    def melody(s, text, start, kind=.25, vol=.16, vib=.006, echo=True, up=0):
        """'E5:1 -:.5 ...' biçiminde nota:vuruş. Nota başlangıçlarını döndürür."""
        b, out = start, []
        for tok in text.replace('|', ' ').split():
            p, d = tok.split(':'); d = float(d)
            if p != '-':
                m = midi(p) + up
                w = note(kind, m, d * s.beat * .95, vol, d=.18, s=.6, vib=vib)
                s.put(w, b)
                if echo: s.put(w * .28, b + .75)
                out.append((b, m, d))
            b += d
        return out

    def chords(s, prog, style, vol=.05, start=0):
        for i, c in enumerate(prog):
            b = start + i * 4
            notes = CH[c]
            if style == 'arp':
                seq = [0, 1, 2, 3, 2, 1, 2, 3]
                for k in range(16):
                    m = notes[seq[k % 8] % len(notes)] + (12 if seq[k % 8] >= len(notes) else 0)
                    s.put(note(.125, m + 12, .25 * s.beat, vol, d=.06, s=.2), b + k * .25)
            elif style == 'pad':
                for m in notes: s.put(note('tri', m, 4 * s.beat, vol * 1.5, a=.05, d=1, s=.8, r=.12), b)
            else:  # stab
                for k in (0, .75, 1.5, 2.5, 3.25):
                    for m in notes: s.put(note(.5, m, .3 * s.beat, vol * .8, d=.07, s=.25), b + k)

    def bass(s, prog, pat, vol=.24, start=0):
        for i, c in enumerate(prog):
            r = CH[c][0] - 12
            while r > 47: r -= 12
            for off, d, up in pat:
                s.put(note('tri', r + up, d * s.beat * .9, vol, d=.3, s=.7), start + i * 4 + off)

    def drums(s, bars, k, sn, hat, start=0, v=1):
        for i in range(bars):
            b = start + i * 4
            for x in k: s.put(kick(.5 * v), b + x)
            for x in sn: s.put(snare(.26 * v), b + x)
            for x in hat: s.put(noise(.05, .015, .1 * v), b + x)


def ch(*n): return [midi(x) for x in n]


CH = dict(F=ch('F3', 'A3', 'C4', 'E4'), G=ch('G3', 'B3', 'D4', 'F4'), Em=ch('E3', 'G3', 'B3', 'D4'),
          Am=ch('A3', 'C4', 'E4', 'G4'), C=ch('C4', 'E4', 'G4', 'B4'), Dm=ch('D4', 'F4', 'A4', 'C5'),
          E=ch('E3', 'G#3', 'B3', 'D4'))
H8 = [x / 2 for x in range(8)]


def save(name, x, peak=.82):
    x = np.tanh(x * 1.15)
    x = x / max(1e-9, np.abs(x).max()) * peak
    with wave.open(str(OUT / f'{name}.wav'), 'wb') as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((x * 32767).astype('<i2').tobytes())
    print(f'{name}: {len(x) / SR:.1f} sn')


def menu():
    s = Song(104, 16)
    p = ['F', 'G', 'Em', 'Am'] * 3 + ['F', 'G', 'C', 'C']
    s.chords(p, 'arp', .05); s.chords(p, 'pad', .04)
    s.bass(p, [(0, 1.5, 0), (1.5, .5, 12), (2, 1, 0), (3, 1, 7)])
    s.drums(16, [0, 2.5], [1, 3], H8, v=.7)
    a = 'A4:1 C5:.5 E5:1.5 D5:.5 C5:.5 | B4:1 D5:.5 G5:1.5 -:1 | G5:.5 F#5:.5 G5:.5 B4:1.5 D5:1 | C5:2 -:2 '.replace('F#5', 'E5')
    b = 'A4:.5 C5:.5 E5:.5 A5:1 G5:.5 E5:1 | D5:.5 E5:.5 D5:.5 B4:1.5 G4:1 | B4:.5 D5:.5 G5:1 E5:1 D5:1 | E5:1.5 C5:.5 A4:2 '
    c = 'C5:1 A4:.5 C5:.5 E5:1 G5:1 | A5:1 G5:.5 D5:1.5 E5:1 | E5:3 -:1 | G4:.5 C5:.5 E5:.5 G5:.5 C6:1 -:1 '
    s.melody(a + b + a + c, 0, .25, .15)
    save('menu', s.buf)


def building():
    s = Song(92, 16)
    p = ['Am', 'F', 'C', 'G', 'Am', 'F', 'Dm', 'G', 'F', 'G', 'Em', 'Am', 'F', 'G', 'C', 'C']
    s.chords(p, 'pad', .045); s.chords(p, 'stab', .03)
    s.bass(p, [(0, .75, 0), (.75, .75, 12), (2, .5, 0), (2.5, .5, 7), (3.25, .5, 12)], .2)
    s.drums(16, [0, 1.75, 2.5], [1, 3], [.5, 1.5, 2.5, 3.5, 3.75], v=.55)
    m = ('-:1 E5:.5 D5:.5 C5:1 A4:1 | -:1 C5:.5 D5:.5 E5:1.5 -:.5 | G5:1 E5:.5 D5:1 C5:.5 D5:1 | B4:2 -:2 |'
         '-:1 E5:.5 G5:.5 A5:1 G5:1 | E5:1 C5:.5 D5:.5 C5:1 A4:1 | F5:1 E5:.5 D5:1.5 A4:1 | D5:2 -:2 |'
         'C5:.5 -:.5 C5:.5 E5:1 -:.5 A4:1 | D5:.5 -:.5 D5:.5 G5:1 -:.5 B4:1 | B4:.5 -:.5 E5:.5 G5:1 E5:1.5 | C5:2 -:2 |'
         'A4:.5 C5:.5 F5:1 E5:1 C5:1 | B4:.5 D5:.5 G5:1 F5:1 D5:1 | E5:3 -:1 | -:4')
    s.melody(m, 0, 'tri', .22, .004)
    save('bina', s.buf)


def concert():
    s = Song(132, 22)
    p = ['Am', 'F'] + ['Am', 'F', 'C', 'G'] * 2 + ['F', 'G', 'F', 'E'] + ['F', 'G', 'Em', 'Am', 'F', 'G', 'C', 'Am']
    s.chords(p, 'arp', .045)
    s.chords(p[14:], 'stab', .04, 56)
    s.bass(p, [(x / 2, .5, 12 * (x % 2)) for x in range(8)], .22)
    s.drums(2, [0, 2], [], H8, 0)
    s.drums(8, [0, 1.5, 2], [1, 3], H8, 8)
    s.drums(3, [0, 1, 2, 3], [], H8, 40, .8)
    for i in range(16): s.put(snare(.08 + .015 * i), 52 + i / 4)
    s.drums(7, [0, 1, 2, 3], [1, 3], [.5, 1.5, 2.5, 3.5, .25, 2.25], 56, 1.05)
    s.drums(1, [0, 2], [1, 3], H8, 84)
    v = ('A4:.5 C5:.5 E5:1 E5:.5 D5:.5 C5:1 | A4:.5 C5:.5 F5:1 E5:1 C5:1 | G4:.5 C5:.5 E5:1 G5:.5 E5:.5 D5:1 | B4:1 D5:1 G5:1 -:1 |'
         'A4:.5 C5:.5 E5:1 A5:.5 G5:.5 E5:1 | F5:1 E5:.5 C5:.5 A4:1 C5:1 | E5:.5 E5:.5 G5:1 E5:.5 D5:.5 C5:1 | D5:1 B4:1 G4:1 -:1 |')
    br = 'A4:1 C5:1 F5:1 A5:1 | B4:1 D5:1 G5:1 B5:1 | C5:.5 C5:.5 A5:1 C5:.5 C5:.5 A5:1 | B4:1 E5:1 G#5:1 -:1 |'
    c = ('A5:.5 A5:.5 G5:.5 E5:.5 C5:1 E5:1 | G5:.5 G5:.5 D5:.5 E5:.5 G5:1 B5:1 | B5:.5 G5:.5 E5:1 G5:.5 E5:.5 D5:1 | C5:1 E5:1 A5:1 -:1 |'
         'A5:.5 A5:.5 G5:.5 E5:.5 C5:1 E5:1 | G5:.5 A5:.5 B5:1 G5:1 D5:1 | C5:.5 E5:.5 G5:.5 C6:.5 B5:1 G5:1 | A5:2 -:2')
    n = s.melody(v, 8, .25, .16) + s.melody(br, 40, .5, .12) + s.melody(c, 56, .25, .19)
    s.melody(c, 56, 'tri', .1, up=-12, echo=False)
    save('konser', s.buf)
    # Ritim oyununun notaları: ezginin kendisi. Şerit = notanın kalın/orta/ince oluşu.
    out = []
    for b, m, d in n:
        lane = 0 if m <= 72 else 1 if m <= 77 else 2
        # 1: her zorlukta, 2: normal ve zor, 3: yalnızca zor
        level = 1 if b % 2 == 0 else 2 if b % 1 == 0 else 3
        out.append(f'({round(b * s.beat * 1000)}, {lane}, {level})')
    (ROOT / 'lib/audio').mkdir(exist_ok=True)
    (ROOT / 'lib/audio/concert_chart.dart').write_text(
        '// ÜRETİLDİ: design/pixel/sesler.py. Elle düzenleme.\n\n'
        '/// Konser şarkısının notaları: (milisaniye, şerit 0-2, zorluk 1-3).\n'
        f'const int kConcertMs = {round(s.n / SR * 1000)};\n'
        f'const List<(int, int, int)> kConcertNotes = [\n  ' + ',\n  '.join(out) + ',\n];\n', encoding='utf-8')
    print(len(out), 'nota')


def award():
    s = Song(120, 4)
    p = ['F', 'G', 'C', 'C']
    s.chords(p, 'pad', .06); s.chords(p, 'arp', .05)
    s.bass(p, [(0, 2, 0), (2, 2, 7)])
    s.melody('C5:.5 C5:.25 C5:.25 F5:1 A5:1 C6:1 | B5:.5 G5:.5 B5:.5 D6:1.5 -:1 | C6:3 -:1 | -:4', 0, .5, .15, .008)
    for i in range(8): s.put(noise(.5, .12, .1), 8 + i / 2)
    k = int(SR * 1.5); s.buf[-k:] *= np.linspace(1, 0, k)
    save('odul', s.buf)


def effects():
    def seq(notes, step, kind=.25, vol=.4, dur=.09, **e):
        ms = [midi(x) for x in notes.split()]
        out = np.zeros(int((len(ms) * step + dur + .05) * SR))
        for i, m in enumerate(ms):
            w = note(kind, m, dur, vol, **e); k = int(i * step * SR); out[k:k + len(w)] += w
        return out

    def fx(kind, f, dur, slide, vol=.4, d=.08):
        w = osc(kind, f, dur, slide=slide); return w * env(len(w), d=d, s=.1) * vol

    crowd = noise(1.6, 9, .5, False)
    crowd = np.convolve(crowd, np.ones(5) / 5, 'same') * np.sin(np.linspace(0, np.pi, len(crowd))) ** .6
    fxs = dict(
        dokun=(seq('E6', .01, .5, dur=.045, d=.02, s=.1), .3),
        onay=(seq('C6 G6', .06, dur=.1), .45),
        red=(seq('E4 C4', .08, .5, dur=.1), .4),
        para=(seq('B5 E6', .07, dur=.22, d=.12, s=.1), .45),
        kutla=(seq('C5 E5 G5 C6 E6 G6', .07, dur=.2), .55),
        hafta=(seq('G4 C5 E5 G5', .06, 'tri', dur=.14), .6),
        haber=(seq('A5 A5 D6', .1, .125, dur=.09), .45),
        kapi=(fx('tri', 260, .16, 60), .5),
        alkis=(crowd, .6),
        nota0=(seq('C6', .01, .25, dur=.09, d=.04, s=.1), .5),
        nota1=(seq('E6', .01, .25, dur=.09, d=.04, s=.1), .5),
        nota2=(seq('G6', .01, .25, dur=.09, d=.04, s=.1), .5),
        kacti=(fx(.5, 170, .14, -60), .35),
    )
    for k, (w, v) in fxs.items(): save('fx_' + k, w, v)


if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    menu(); building(); concert(); award(); effects()

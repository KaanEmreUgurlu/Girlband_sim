part of '../main.dart';

// Klip çekimi, doğum günü, sınav, düğün ve hayran kulübü.

/// Klip: fikir, bütçe, setteki sürpriz ve çekim.
class _ClipView extends StatefulWidget {
  final SoloGame g;
  final void Function(ClipPlace, ClipConcept, ClipBudget, bool) onShoot;
  final VoidCallback onSkip;
  const _ClipView(this.g, {required this.onShoot, required this.onSkip});
  @override
  State<_ClipView> createState() => _ClipViewState();
}

class _ClipViewState extends State<_ClipView> {
  ClipPlace? _p;
  ClipConcept? _c;
  ClipBudget? _b;

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final g = widget.g, s = g.s, song = s.songs.last;
    final gap = SizedBox(height: 3 * u);
    PixelButton go(String key, String label, VoidCallback? f,
            [List<Color> ramp = Px.lilac]) =>
        PixelButton(
            key: ValueKey('klip_$key'),
            label: label,
            ramp: ramp,
            maxLines: 4,
            onTap: f);
    final budget = g.boss ? _b : g.companyBudget;
    final List<Widget> kids;
    if (_p == null || (g.boss && _c == null)) {
      kids = [
        PixelText(g.boss
            ? _p == null
                ? '"${song.title}" için nerede çekeceksin?'
                : 'Klip nasıl bir şey olsun?'
            : 'Yönetmen "${song.title}" için üç fikir getirdi. Grup birini seçecek, ilk sen konuşuyorsun.'),
        if (g.boss && _p == null)
          for (final p in kClipPlaces) ...[
            _ClipSet(p, s),
            go(p.key, '${p.name}\n${p.text}', () => setState(() => _p = p)),
          ]
        else if (g.boss)
          for (final c in ClipConcept.values)
            go(c.name, '${c.label}\n${c.hint}', () => setState(() => _c = c))
        else
          for (final (p, c) in g.clipIdeas) ...[
            _ClipSet(p, s),
            go(
                p.key,
                '${p.name}: ${c.label}\n${p.text}. ${c.hint}.',
                () => setState(() {
                      _p = p;
                      _c = c;
                    })),
          ],
        go('yok', 'Bu şarkıya klip çekmeyelim', widget.onSkip, Px.grey),
      ];
    } else if (budget == null) {
      kids = [
        const PixelText('Bütçeyi sen ödeyeceksin.'),
        for (final (i, b) in kClipBudgets.indexed)
          go('butce$i', '${b.name} (${fmtMoney(g.priced(b.price))}₺)\n${b.text}',
              s.money >= g.priced(b.price)
                  ? () => setState(() => _b = b)
                  : null),
        // Hiçbirine para yetmiyorsa yolda kalma.
        go('geri', 'Vazgeç, klip çekme', widget.onSkip, Px.grey),
      ];
    } else {
      final m = g.mishap;
      kids = [
        _ClipSet(_p!, s),
        PixelText(m.text),
        go('guvenli', m.safe, () => widget.onShoot(_p!, _c!, budget, false),
            Px.blue),
        go('cesur', '${m.bold} [riskli]',
            () => widget.onShoot(_p!, _c!, budget, true), Px.pink),
        const PixelText('Seçtikten sonra kamera döner ve sıra sende.',
            color: Px.textSoft),
      ];
    }
    return PixelPanel(
      ramp: Px.gold,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const PixelText('Klip çekimi', scale: 2),
        gap,
        for (final k in kids) ...[k, gap],
      ]),
    );
  }
}

/// Setin küçük görüntüsü: mekân ve önünde sen ya da grup.
class _ClipSet extends StatelessWidget {
  final ClipPlace place;
  final SoloState s;
  const _ClipSet(this.place, this.s);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final faces = s.path == SoloPath.solo
        ? [s.portrait]
        : [
            for (final p in s.mates.take(2)) p.portrait,
            s.portrait,
            for (final p in s.mates.skip(2)) p.portrait
          ];
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 228 * u,
        height: _roomH * u,
        child: ClipRect(
          child: Stack(children: [
            _Frame('assets/pixel/oda_klip_${place.key}.png',
                w: 228, h: _roomH, rows: 4),
            for (final (i, p) in faces.indexed)
              Positioned(
                  left: (100 - 13 * (faces.length - 1) + i * 26) * u,
                  top: 46 * u,
                  child: MiniSprite(
                      portrait: p, frame: const [3, 12, 4, 11, 5][i % 5])),
          ]),
        ),
      ),
    );
  }
}

/// Kulübün kuruluşu: ad ve renk.
class _FoundClub extends StatefulWidget {
  final SoloGame g;
  final VoidCallback onDone;
  const _FoundClub(this.g, {required this.onDone});
  @override
  State<_FoundClub> createState() => _FoundClubState();
}

class _FoundClubState extends State<_FoundClub> {
  late final _name = TextEditingController(text: widget.g.clubNames.first);
  int _color = 0;
  String? _msg;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context), g = widget.g;
    final gap = SizedBox(height: 3 * u);
    return PixelPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const PixelText('Bir kulüp istiyorlar', scale: 2),
        gap,
        const PixelText(
            'Hayranların bir araya geldi. Adlarını ve ışık çubuklarının rengini senin seçmeni istiyorlar.'),
        gap,
        _PixelField(_name, key: const ValueKey('kulup_adi'), max: 18),
        for (final n in g.clubNames) ...[
          PixelButton(
              label: n,
              ramp: Px.lilac,
              onTap: () => setState(() => _name.text = n)),
          gap,
        ],
        const PixelText('Işık çubuğu rengi'),
        gap,
        Wrap(spacing: 3 * u, runSpacing: 3 * u, children: [
          for (final (i, c) in kClubColors.indexed)
            Semantics(
              button: true,
              selected: i == _color,
              label: c.$1,
              child: GestureDetector(
                onTap: () => setState(() => _color = i),
                child: Container(
                  width: 32 * u,
                  height: 32 * u,
                  color: i == _color ? Px.ink : Px.paperDark,
                  padding: EdgeInsets.all((i == _color ? 3 : 1) * u),
                  child: ColoredBox(color: Color(c.$2)),
                ),
              ),
            ),
        ]),
        PixelText(kClubColors[_color].$1, color: Px.textSoft),
        gap,
        if (_msg case final m?) ...[PixelText(m, color: Px.red[1]), gap],
        PixelButton(
            key: const ValueKey('kulup_kur'),
            label: 'Kulübü kur',
            glyph: PixelGlyph.heart,
            onTap: () {
              final why = g.clubNameBlocked(_name.text);
              if (why != null) return setState(() => _msg = why);
              FocusScope.of(context).unfocus();
              g.foundClub(_name.text, _color);
              widget.onDone();
            }),
      ]),
    );
  }
}

/// İlişkiler'deki kulüp kartı.
class _ClubCard extends StatelessWidget {
  final SoloGame g;
  final VoidCallback onMeet;
  const _ClubCard(this.g, this.onMeet);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context), s = g.s;
    final why = g.fanMeetBlocked();
    return PixelPanel(
      ramp: Px.pink,
      padding: const EdgeInsets.all(4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
              width: 8 * u,
              height: 26 * u,
              color: Px.ink,
              padding: EdgeInsets.all(u),
              child: ColoredBox(color: Color(kClubColors[s.clubColor].$2))),
          SizedBox(width: 5 * u),
          Expanded(
              child: PixelText(
                  '${s.club}\n${fmtMoney(s.fans * 3 ~/ 100)} üye · ${kClubColors[s.clubColor].$1}')),
        ]),
        SizedBox(height: 3 * u),
        PixelButton(
            key: const ValueKey('fan_bulusma'),
            label: why ?? 'Hayran buluşması yap (1 hak)',
            glyph: PixelGlyph.people,
            maxLines: 3,
            ramp: why == null ? Px.gold : Px.grey,
            onTap: onMeet),
      ]),
    );
  }
}

/// Doğum günü, sınav, düğün ve hayran sırası.
List<Widget> _lifeMoment(SoloGame g, double u, _Done done) {
  final s = g.s;
  PixelButton go(String key, String label, VoidCallback? f,
          [List<Color> ramp = Px.lilac]) =>
      PixelButton(
          key: ValueKey(key), label: label, ramp: ramp, maxLines: 5, onTap: f);
  switch (s.pending.first) {
    case 'dogum':
      return [
        const PixelText('Bugün doğum günün', scale: 2),
        PixelText(
            'Bugün ${g.age + 1} yaşına giriyorsun. Günü nasıl geçireceksin?'),
        for (final b in Birthday.values)
          go(
              'dogum_${b.name}',
              '${b.label}\n${b.hint}',
              g.birthdayBlocked(b) != null
                  ? null
                  : () {
                      final r = g.celebrate(b);
                      GameAudio.play(Sfx.kutla);
                      done('İyi ki doğdun', r.text, r.effects, true);
                    }),
      ];
    case 'sinav':
      return [
        const PixelText('Final haftası', scale: 2),
        PixelText(
            'Yarın sınavın var ve bu gece prova. Geçilen ders: ${g.coursesPassed}/${SoloFamily.courses}.'),
        for (final e in Exam.values)
          go('sinav_${e.name}', '${e.label}\n${e.hint}', () {
            final r = g.takeExam(e);
            done(r.pass ? 'Geçtin!' : 'Kaldın', r.text, r.effects, r.pass);
          }),
      ];
    case 'dugun':
      return [
        const PixelText('Tarih ne zaman?', scale: 2),
        Row(children: [
          if (faceOf(s, s.partner) case final f?)
            PixelPortrait(id: f, size: 52 * u, mood: Mood.happy),
          SizedBox(width: 5 * u),
          Expanded(
              child: PixelText(
                  '${s.partner}: "Yüzüğü alalı aylar oldu. Artık bir tarih seçelim mi?"')),
        ]),
        for (final w in Wedding.values)
          go(
              'dugun_${w.name}',
              '${w.label}${w.price > 0 ? ' (${fmtMoney(w.price)}₺)' : ''}\n${w.hint}',
              g.weddingBlocked(w) != null
                  ? null
                  : () {
                      final r = g.marry(w);
                      if (w != Wedding.ertele) GameAudio.play(Sfx.kutla);
                      done(w == Wedding.ertele ? 'Sonra' : '"Evet"', r.text,
                          r.effects, w != Wedding.ertele);
                    },
              w == Wedding.ertele ? Px.grey : Px.pink),
      ];
    default: // bulusma
      final f = g.fan;
      return [
        const PixelText('Sıradaki lütfen', scale: 2),
        PixelText('${s.club} · sırada ${s.fanLine.length} kişi',
            color: Px.textSoft),
        PixelText(g.fill(f.text)),
        for (final (i, a) in f.answers.indexed)
          go('fan_$i', g.fill(a.label), () {
            final r = g.answerFan(i);
            done('Hayran buluşması', r.text, r.effects, true);
          }, i == 0 ? Px.pink : Px.blue),
      ];
  }
}

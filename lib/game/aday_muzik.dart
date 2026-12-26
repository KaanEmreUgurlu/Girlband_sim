part of '../main.dart';

// Aday modunun müzik ekranları: söz defteri, söz kâğıdı, liste, albüm, konser.

/// Seçili olanı pembe gösteren sekme sırası; çoksa iki sıraya bölünür.
class _SoloTabs extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onTap;
  const _SoloTabs(this.labels, this.index, this.onTap);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final per = labels.length > 3 ? 2 : labels.length;
    return Column(children: [
      for (var a = 0; a < labels.length; a += per)
        Padding(
          padding: EdgeInsets.only(bottom: 3 * u),
          child: Row(children: [
            for (var i = a; i < math.min(a + per, labels.length); i++) ...[
              if (i > a) SizedBox(width: 3 * u),
              Expanded(
                child: Semantics(
                  selected: index == i,
                  child: PixelButton(
                      label: labels[i],
                      maxLines: 1,
                      ramp: index == i ? Px.pink : Px.lilac,
                      onTap: () => onTap(i)),
                ),
              ),
            ],
          ]),
        ),
    ]);
  }
}

/// Sözler ve her bölümü kimin söylediği.
class _LyricSheet extends StatelessWidget {
  final List<LyricLine> lines;
  final String me;
  const _LyricSheet(this.lines, this.me);

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final l in lines)
        Builder(builder: (_) {
          final mine = l.singer.contains(me);
          return Container(
            margin: EdgeInsets.only(bottom: 2 * u),
            padding: EdgeInsets.fromLTRB(5 * u, 2 * u, 3 * u, 2 * u),
            decoration: BoxDecoration(
              color: mine ? Px.pink[4] : Px.lilac[4],
              border: Border(
                  left: BorderSide(
                      color: mine ? Px.pink[2] : Px.lilac[2], width: 2 * u)),
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PixelText(
                      [
                        SongPart.values.byName(l.part).label,
                        if (l.singer.isNotEmpty)
                          mine && l.singer == me ? 'SEN' : l.singer
                      ].join(' · '),
                      color: mine ? Px.pink[1] : Px.textSoft),
                  PixelText(l.text),
                ]),
          );
        }),
    ]);
  }
}

/// Söz defteri: tema, tarz, giriş, nakarat ve isim.
class _WriteSong extends StatefulWidget {
  final SoloGame g;
  final void Function(String vote)? onDone;

  /// Verilirse şarkı sıradaki tekli olmaz, albüm kaydı olarak döner.
  final void Function(SongDraft draft, String vote)? onDraft;
  const _WriteSong(this.g, {this.onDone, this.onDraft});
  @override
  State<_WriteSong> createState() => _WriteSongState();
}

class _WriteSongState extends State<_WriteSong> {
  SongTheme? _theme;
  SongStyle? _style;
  int? _verse, _hook;

  void _undo() => setState(() {
        if (_hook != null) {
          _hook = null;
        } else if (_verse != null) {
          _verse = null;
        } else if (_style != null) {
          _style = null;
        } else {
          _theme = null;
        }
      });

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final g = widget.g, s = g.s;
    final t = _theme;
    final step = t == null
        ? 1
        : _style == null
            ? 2
            : _verse == null
                ? 3
                : _hook == null
                    ? 4
                    : 5;
    String fans(SongTheme x) {
      if (s.path == SoloPath.solo) return '';
      final yes = [
        for (final p in s.mates)
          if (g.taste(p.name, x) > 0) p.name
      ];
      final no = [
        for (final p in s.mates)
          if (g.taste(p.name, x) < 0) p.name
      ];
      return [
        if (yes.isNotEmpty) '\nSever: ${yes.join(', ')}',
        if (no.isNotEmpty) '\nİstemez: ${no.join(', ')}',
      ].join();
    }

    final kids = switch (step) {
      1 => [
          const PixelText('Boş sayfa, yeni kalem. Bu şarkı ne anlatsın?'),
          for (final x in g.themes)
            PixelButton(
                label:
                    '${x.label}${x == g.trend ? ' (gündemde)' : ''}\n${x.hint}${fans(x)}',
                ramp: x == g.trend ? Px.gold : Px.pink,
                maxLines: 6,
                onTap: () => setState(() => _theme = x)),
        ],
      2 => [
          const PixelText('Nasıl bir şarkı olsun?'),
          for (final x in kStyles)
            PixelButton(
                label: '${x.label}\n${x.hint}',
                ramp: x.scandal >= .2 ? Px.red : Px.lilac,
                maxLines: 4,
                onTap: () => setState(() => _style = x)),
        ],
      3 => [
          const PixelText('İlk sözler hangisi?'),
          for (final (i, x) in t!.verse.indexed)
            PixelButton(
                label: x,
                ramp: Px.lilac,
                maxLines: 6,
                onTap: () => setState(() => _verse = i)),
        ],
      4 => [
          PixelText(g.boss
              ? 'Nakarat. Herkesin ezberleyeceği yer burası.'
              : 'Nakarat hepinizin, grup oylayacak. Kabul şansın: ${g.hookOdds(t!) >= .7 ? 'yüksek' : g.hookOdds(t) >= .45 ? 'yarı yarıya' : 'düşük'}.'),
          for (final (i, x) in t!.chorus.indexed)
            PixelButton(
                label: '$x\n[${kHookLabels[i]}: ${const [
                  'daha çok takipçi',
                  'basın sever',
                  'konuşulur, riskli'
                ][i]}]',
                ramp: i == 2 ? Px.red : Px.pink,
                maxLines: 8,
                onTap: () => setState(() => _hook = i)),
        ],
      _ => [
          const PixelText('Son iş: adını koy.'),
          for (final (i, x) in g.titles(t!).indexed)
            PixelButton(
                key: ValueKey('baslik_$i'),
                label: x,
                ramp: Px.gold,
                maxLines: 2,
                onTap: () {
                  if (widget.onDraft case final f?) {
                    final c = g.compose(t, _style!, _verse!, _hook!, x);
                    f(c.draft, c.vote);
                  } else {
                    widget.onDone!(g.writeSong(t, _style!, _verse!, _hook!, x));
                  }
                }),
        ],
    };
    return PixelPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PixelText(
            widget.onDraft == null
                ? 'Söz defteri $step/5'
                : 'Albüm şarkısı $step/5',
            scale: 2),
        SizedBox(height: 4 * u),
        for (final k in kids) ...[k, SizedBox(height: 3 * u)],
        if (step > 1)
          PixelButton(label: 'Geri al', ramp: Px.blue, onTap: _undo),
      ]),
    );
  }
}

/// Albüm kapağı: zemin deseni ve portreler.
class _AlbumCover extends StatelessWidget {
  final int cover;
  final List<int> faces;
  final double size; // sanat pikseli
  const _AlbumCover(this.cover, this.faces, this.size);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    // Sen önde ortada, grup arkanda.
    final me = faces[faces.length ~/ 2];
    final back = [...faces]..remove(me);
    final big = size * (back.isEmpty ? .8 : .56), small = size * .42;
    Widget face(int id, double f, double left, double bottom) => Positioned(
        left: left * u,
        bottom: bottom * u,
        child: PixelPortrait(id: id, size: f * u, mood: Mood.happy));
    return SizedBox.square(
      dimension: size * u,
      child: CustomPaint(
        painter: _CoverPainter(cover, u),
        child: ClipRect(
          child: Stack(children: [
            for (final (i, p) in back.indexed)
              face(
                  p,
                  small,
                  back.length == 1
                      ? (size - small) / 2
                      : 1 + (size - small - 2) * i / (back.length - 1),
                  size * (i == 0 || i == back.length - 1 ? .3 : .5)),
            face(me, big, (size - big) / 2, 1),
          ]),
        ),
      ),
    );
  }
}

class _CoverPainter extends CustomPainter {
  final int cover;
  final double u;
  _CoverPainter(this.cover, this.u);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final w = (size.width / u).round();
    void r(num x, num y, num rw, num rh, Color c) => canvas.drawRect(
        Rect.fromLTWH(x * u, y * u, rw * u, rh * u), p..color = c);
    final ramp = [Px.pink, Px.blue, Px.gold, Px.lilac][cover % 4];
    r(0, 0, w, w, Px.ink);
    r(1, 1, w - 2, w - 2, ramp[1]);
    for (var y = 1; y < w - 1; y += 4) {
      for (var x = 1; x < w - 1; x += 4) {
        final on = switch (cover % 4) {
          0 => (x + y) ~/ 8 % 2 == 0,
          1 => (x * 7 + y * 13) % 11 == 0,
          2 => ((x - w ~/ 2).abs() + y) ~/ 8 % 2 == 0,
          _ => x ~/ 8 % 2 == y ~/ 8 % 2,
        };
        if (on) {
          final e = cover % 4 == 1 ? 2 : 4;
          r(x, y, math.min(e, w - 1 - x), math.min(e, w - 1 - y),
              cover % 4 == 1 ? Colors.white : ramp[2]);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_CoverPainter o) => o.cover != cover || o.u != u;
}

class _MusicView extends StatefulWidget {
  final SoloGame g;
  final int tab;
  final void Function(AlbumRecord, String note) onAlbum;
  final void Function(Gig) onShow;
  final void Function(SongDraft, String vote) onVault;
  const _MusicView(this.g,
      {this.tab = 0,
      required this.onAlbum,
      required this.onShow,
      required this.onVault});
  @override
  State<_MusicView> createState() => _MusicViewState();
}

class _MusicViewState extends State<_MusicView> {
  late int _tab = widget.tab;
  String? _open, _title, _msg;
  final Set<String> _tracks = {};
  bool _writing = false;
  AlbumConcept _concept = AlbumConcept.standart;
  int _cover = 0;

  List<int> get _faces {
    final s = widget.g.s;
    return s.path == SoloPath.solo
        ? [s.portrait]
        : [
            for (final p in s.mates.take(2)) p.portrait,
            s.portrait,
            for (final p in s.mates.skip(2)) p.portrait
          ];
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _SoloTabs(const ['Liste', 'Şarkılar', 'Albüm', 'Konser'], _tab,
          (i) => setState(() => _tab = i)),
      SizedBox(height: 2 * u),
      ...switch (_tab) {
        0 => _chart(u),
        1 => _songs(u),
        2 => _albums(u),
        _ => _shows(u),
      },
    ]);
  }

  List<Widget> _chart(double u) => [
        PixelPanel(
          ramp: Px.gold,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const PixelText('Haftanın listesi', scale: 2),
            PixelText('Gündemdeki tema: ${widget.g.trend.label}',
                color: Px.textSoft),
            SizedBox(height: 3 * u),
            for (final e in widget.g.chart())
              Container(
                color: e.mine ? Px.pink[4] : null,
                padding: EdgeInsets.symmetric(vertical: u, horizontal: 2 * u),
                child: Row(children: [
                  SizedBox(width: 20 * u, child: PixelText('${e.pos}.')),
                  Expanded(
                      child: PixelText('${e.title}\n${e.artist}',
                          color: e.mine ? Px.pink[1] : Px.ink)),
                  if (e.mine) PixelIcon(PixelGlyph.star, color: Px.gold[2]),
                ]),
              ),
            for (final x in widget.g.s.songs.reversed)
              if (widget.g.positionNow(x) case final p? when p > 15)
                Padding(
                  padding: EdgeInsets.only(top: 2 * u, left: 2 * u),
                  child: PixelText('$p. ${x.title} (senin)', color: Px.pink[1]),
                ),
          ]),
        ),
      ];

  List<Widget> _songs(double u) {
    final g = widget.g, s = g.s;
    return [
      if (s.draft case final d?)
        Padding(
          padding: EdgeInsets.only(bottom: 4 * u),
          child: PixelPanel(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PixelText('Hazırlanan: ${d.title}', scale: 2),
                  SizedBox(height: 3 * u),
                  _LyricSheet(d.lines, s.name),
                ]),
          ),
        ),
      if (s.songs.isEmpty && s.draft == null)
        const PixelText('Söz defteri boş. İlk şarkın yolda.',
            color: Colors.white),
      for (final x in s.songs.reversed)
        Padding(
          padding: EdgeInsets.only(bottom: 3 * u),
          child: PixelPanel(
            ramp: x.position == 1 ? Px.gold : Px.lilac,
            padding: const EdgeInsets.all(3),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    PixelIcon(PixelGlyph.disc,
                        color: x.position == 1 ? Px.gold[2] : Px.lilac[2]),
                    SizedBox(width: 4 * u),
                    Expanded(
                        child: PixelText(
                            '${x.title}${x.solo ? ' (solo)' : ''}\nEn iyi ${x.position}. · ${g.positionNow(x) == null ? 'listeden çıktı' : 'şimdi ${g.positionNow(x)}.'} · payın %${x.share}')),
                  ]),
                  if (x.lines.isNotEmpty) ...[
                    SizedBox(height: 3 * u),
                    PixelButton(
                        label: _open == x.title ? 'Sözleri kapat' : 'Sözler',
                        ramp: Px.blue,
                        onTap: () => setState(
                            () => _open = _open == x.title ? null : x.title)),
                    if (_open == x.title) ...[
                      SizedBox(height: 3 * u),
                      _LyricSheet(x.lines, s.name),
                    ],
                  ],
                ]),
          ),
        ),
    ];
  }

  List<Widget> _albums(double u) {
    final g = widget.g, s = g.s;
    if (_writing) {
      return [
        _WriteSong(g, onDraft: widget.onVault),
        SizedBox(height: 3 * u),
        PixelButton(
            label: 'Vazgeç',
            ramp: Px.grey,
            onTap: () => setState(() => _writing = false)),
      ];
    }
    final free = g.albumPool;
    final fresh = free.where(g.unreleased).length;
    final block = g.vaultBlocked();
    _tracks.removeWhere((t) => !free.any((x) => x.title == t));
    final chosen = free.where((x) => _tracks.contains(x.title)).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    final names = g.albumTitles(chosen);
    final title = names.contains(_title) ? _title! : names.first;
    final why = g.albumBlocked(chosen, _concept);
    Widget pick(String label, bool on, VoidCallback f) => Semantics(
        selected: on,
        child: PixelButton(
            label: label,
            maxLines: 4,
            ramp: on ? Px.pink : Px.lilac,
            onTap: () => setState(f)));
    return [
      PixelPanel(
        ramp: Px.gold,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PixelText('Arşiv', scale: 2),
          PixelText(
              'Buradaki kayıtlar albüm çıkana kadar kimseye çalınmaz. Şu an $fresh kayıt var, albüme en az ${SoloMusic.albumNew} tane gerekir.',
              color: Px.textSoft),
          SizedBox(height: 3 * u),
          if (block != null) PixelText(block, color: Px.red[1]),
          PixelButton(
              key: const ValueKey('album_kayit'),
              label: 'Albüme kayıt (1 hak, −${SoloFame.vaultEnergy} enerji)',
              glyph: PixelGlyph.mic,
              maxLines: 3,
              ramp: block == null ? Px.pink : Px.grey,
              onTap: () => block == null
                  ? setState(() => _writing = true)
                  : GameFeedback.blocked()),
        ]),
      ),
      SizedBox(height: 4 * u),
      PixelPanel(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PixelText('Yeni albüm', scale: 2),
          SizedBox(height: 3 * u),
          if (free.length < SoloMusic.albumMin || fresh < SoloMusic.albumNew)
            PixelText(
                'En az ${SoloMusic.albumMin} şarkı gerekir ve ${SoloMusic.albumNew} tanesi hiç çıkmamış olmalı. Şu an ${free.length} şarkın var, $fresh tanesi çıkmamış.')
          else ...[
            const PixelText('Şarkıları seç'),
            SizedBox(height: 2 * u),
            for (final x in free) ...[
              pick(
                  '${x.title} · ${g.unreleased(x) ? (g.leaked(x) ? 'sızdı' : 'çıkmadı') : 'en iyi ${x.position}.'}\n${g.unreleased(x) ? '${g.vaultGrade(x)} · ' : ''}${x.theme.isEmpty ? 'Tema yok' : themeOf(x.theme).label}',
                  _tracks.contains(x.title), () {
                if (!_tracks.remove(x.title)) _tracks.add(x.title);
              }),
              SizedBox(height: 2 * u),
            ],
            SizedBox(height: 3 * u),
            PixelText(g.boss
                ? 'Tarzı'
                : 'Tarzı. Sen önerirsin, son söz menajerin (${_trust(g)}).'),
            SizedBox(height: 2 * u),
            for (final c in AlbumConcept.values) ...[
              pick('${c.label}\n${c.hint}', _concept == c, () => _concept = c),
              SizedBox(height: 2 * u),
            ],
            SizedBox(height: 3 * u),
            const PixelText('Kapağı'),
            SizedBox(height: 3 * u),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (var i = 0; i < 4; i++)
                Semantics(
                  button: true,
                  selected: _cover == i,
                  label: 'Kapak ${i + 1}',
                  child: GestureDetector(
                    onTap: () => setState(() => _cover = i),
                    child: Container(
                      padding: EdgeInsets.all(2 * u),
                      color: _cover == i ? Px.pink[2] : null,
                      child: _AlbumCover(i, _faces, 42),
                    ),
                  ),
                ),
            ]),
            SizedBox(height: 4 * u),
            const PixelText('Adı'),
            SizedBox(height: 2 * u),
            for (final n in names) ...[
              pick(n, n == title, () => _title = n),
              SizedBox(height: 2 * u),
            ],
            SizedBox(height: 3 * u),
            if (why ?? _msg case final m?) PixelText(m, color: Px.red[1]),
            SizedBox(height: 2 * u),
            PixelButton(
                label: g.albumCost(chosen.length) == 0
                    ? 'Albümü çıkar (1 hak)'
                    : 'Albümü çıkar (1 hak, −${fmtMoney(g.albumCost(chosen.length))}₺)',
                ramp: why == null ? Px.gold : Px.grey,
                glyph: PixelGlyph.disc,
                maxLines: 3,
                onTap: () {
                  if (why != null) return GameFeedback.blocked();
                  final c = g.decideConcept(_concept);
                  // Çıkış parçası: varsa bilinen en iyi tekli.
                  final lead =
                      chosen.where((x) => !g.unreleased(x)).firstOrNull ??
                          chosen.first;
                  widget.onAlbum(
                      g.releaseAlbum(chosen, title, c, _cover, lead.title),
                      c == _concept
                          ? ''
                          : 'Menajer "${_concept.label}" fikrini çizdi: "Standart olsun, satsın."');
                }),
          ],
        ]),
      ),
      SizedBox(height: 4 * u),
      for (final a in s.albums.reversed)
        Padding(
          padding: EdgeInsets.only(bottom: 3 * u),
          child: _AlbumCard(a, _faces, s.portrait),
        ),
    ];
  }

  static String _trust(SoloGame g) => g.trust >= .7
      ? 'sana güveniyor'
      : g.trust >= .45
          ? 'yarı yarıya'
          : 'pek dinlemiyor';

  List<Widget> _shows(double u) {
    final g = widget.g, s = g.s;
    final n = s.last['konser_sayisi'] ?? 0;
    final wait = (7 - s.turn % 8) % 8;
    final why = g.showBlocked();
    return [
      PixelText(
          g.boss
              ? 'Artık kendi sahneni kendin kurarsın. 2 hak ve ${SoloBand.gigEnergy} enerji ister.'
              : s.songs.length < 2
                  ? 'Sahneleri şirket ayarlar. İlk teklifler ikinci şarkıdan sonra gelir.'
                  : 'Sahneleri şirket ayarlar. Yeni seçenekler ${wait == 0 ? 'sekiz' : wait} dönem sonra masada; birini seçmek zorundasınız.',
          color: Colors.white),
      SizedBox(height: 3 * u),
      PixelText('Verilen konser: $n · Kapalı gişe: ${s.last['dolu_gece'] ?? 0}',
          color: Px.gold[3]),
      if (g.boss) ...[
        if (why != null) PixelText(why, color: Px.pink[3]),
        for (final x in g.gigs()) ...[
          SizedBox(height: 3 * u),
          _GigCard(g, x, why == null ? () => widget.onShow(x) : null),
        ],
      ],
    ];
  }
}

class _AlbumCard extends StatelessWidget {
  final AlbumRecord a;
  final List<int> group;
  final int me;
  const _AlbumCard(this.a, this.group, this.me);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return PixelPanel(
      ramp: a.medal.isEmpty ? Px.lilac : Px.gold,
      padding: const EdgeInsets.all(4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _AlbumCover(a.cover, a.solo ? [me] : group, 64),
        SizedBox(width: 5 * u),
        Expanded(
          child: PixelText([
            a.title,
            'Liste ${a.position}. · Puan ${a.score}',
            '${fmtMoney(a.sales)} satış',
            if (a.medal.isNotEmpty) '${a.medal} plak!',
            a.tracks.join(', '),
          ].join('\n')),
        ),
      ]),
    );
  }
}

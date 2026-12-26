part of '../main.dart';

// Emeklilik sonrası: jüri koltuğu.

final jurySaveProvider = Provider<JuryState?>(
    (ref) => SoloStore(ref.watch(sharedPrefsProvider)).jury());

Future<void> openJury(BuildContext context, WidgetRef ref) async {
  GameAudio.I.music(Music.bina);
  await Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const JuryScreen()));
  GameAudio.I.music(Music.menu);
  ref.invalidate(jurySaveProvider);
}

class JuryScreen extends ConsumerStatefulWidget {
  const JuryScreen({super.key});
  @override
  ConsumerState<JuryScreen> createState() => _JuryScreenState();
}

class _JuryScreenState extends ConsumerState<JuryScreen> {
  late final SoloStore _store = SoloStore(ref.read(sharedPrefsProvider));
  late final JuryGame? _g = switch (_store.jury()) {
    final s? => JuryGame(s),
    _ => null,
  };
  final _band = TextEditingController(text: 'Yeni Işık');
  final _scroll = ScrollController();
  String? _msg;
  int? _open;
  bool _leave = false;

  @override
  void initState() {
    super.initState();
    final s = _g?.s;
    if (s != null) {
      unawaited(LookStore.I.set(s.portrait, Look.parse(s.look), owner: this));
    }
  }

  @override
  void dispose() {
    _band.dispose();
    _scroll.dispose();
    LookStore.I.clear(this);
    super.dispose();
  }

  void _do(VoidCallback f, {bool top = false}) {
    setState(f);
    unawaited(_store.saveJury(_g!.s));
    if (top && _scroll.hasClients) _scroll.jumpTo(0);
  }

  Widget _go(String key, String label, VoidCallback? f,
          [List<Color> ramp = Px.lilac, PixelGlyph? glyph]) =>
      PixelButton(
          key: ValueKey(key),
          label: label,
          ramp: ramp,
          glyph: glyph,
          maxLines: 5,
          onTap: f);

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context), g = _g;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(4 * u, 3 * u, 4 * u, 2 * u),
            child: PixelPanel(
              ramp: Px.gold,
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
              child: Row(children: [
                _BarButton(
                    glyph: PixelGlyph.back,
                    label: 'Geri',
                    onTap: () => Navigator.of(context).pop()),
                SizedBox(width: 4 * u),
                Expanded(
                    child: PixelText(
                        g == null ? 'Jüri' : 'Jüri · ${g.s.season}. sezon',
                        maxLines: 1)),
                if (g != null) ...[
                  PixelIcon(PixelGlyph.star, color: Px.gold[1]),
                  SizedBox(width: 3 * u),
                  PixelText('${g.s.respect}'),
                  SizedBox(width: 3 * u),
                ],
              ]),
            ),
          ),
          if (g != null) _JuryScene(g),
          Expanded(
            child: SingleChildScrollView(
              controller: _scroll,
              padding: EdgeInsets.all(4 * u),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 260 * u),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: g == null
                          ? const [
                              PixelText('Koltuk boş. Önce bir kariyer bitir.',
                                  color: Colors.white)
                            ]
                          : [
                              for (final w in _body(u, g)) ...[
                                w,
                                SizedBox(height: 3 * u)
                              ]
                            ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  List<Widget> _body(double u, JuryGame g) {
    final s = g.s;
    Widget panel(List<Widget> kids, [List<Color> ramp = Px.lilac]) =>
        PixelPanel(
          ramp: ramp,
          padding: const EdgeInsets.all(5),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final k in kids) ...[k, SizedBox(height: 3 * u)],
          ]),
        );
    final note = _msg == null
        ? null
        : Semantics(
            liveRegion: true, child: PixelText(_msg!, color: Colors.white));
    if (g.event case final e?) {
      return [
        panel([
          Row(children: [
            PixelPortrait(id: g.faceOfEvent, size: 52 * u),
            SizedBox(width: 5 * u),
            Expanded(child: PixelText(e.title, scale: 2)),
          ]),
          PixelText(g.fill(e.text)),
          for (final (i, c) in e.choices.indexed)
            _go(
                'juri_olay_$i',
                g.fill(c.label),
                () => _do(() => _msg = g.choose(i), top: true),
                i == 0 ? Px.pink : Px.blue),
        ]),
      ];
    }
    switch (s.stage) {
      case JuryStage.secme:
        final r = g.now;
        return [
          if (note != null) note,
          panel([
            Row(children: [
              PixelPortrait(id: r.face, size: 64 * u),
              SizedBox(width: 5 * u),
              Expanded(
                  child: PixelText(
                      '${r.name}\n${JuryGame.lineSize - s.line.length + 1}/${JuryGame.lineSize}. aday\nKadron: ${s.team.length}/${JuryGame.teamSize}')),
            ]),
            for (final k in Skill.values)
              PixelText('${k.label}: ${g.read(r, k)}'),
            PixelText('Gelişim: ${g.promiseOf(r)}', color: Px.textSoft),
            if (r.asked) PixelText('"${r.tale}"'),
            if (!r.asked)
              _go('juri_sor', 'Hikâyesini sor (${s.questions} soru kaldı)',
                  s.questions > 0 ? () => _do(() => g.ask()) : null, Px.blue),
            _go('juri_evet', 'BÜYÜK EVET', () {
              GameAudio.play(Sfx.onay);
              _do(() {
                _msg = '${r.name} sevinçten mikrofonu düşürdü.';
                g.judge(true);
              }, top: true);
            }, Px.pink, PixelGlyph.heart),
            _go(
                'juri_hayir',
                g.mustTake
                    ? 'Kadroya ancak yetecek kadar aday kaldı'
                    : 'Büyük Hayır',
                g.mustTake
                    ? null
                    : () {
                        GameAudio.play(Sfx.red);
                        _do(() {
                          _msg =
                              '${r.name} eğilip teşekkür etti. Kapıda bir kez dönüp baktı.';
                          g.judge(false);
                        }, top: true);
                      },
                Px.grey),
          ], Px.gold),
          PixelText(
              'Sen ${s.eye.label.toLowerCase()} kulağısın: orada yanılmazsın. Ötekiler için hikâyesini sorman gerekir.',
              color: Colors.white),
          if (s.bands.isNotEmpty || s.season > 1) _hall(u, g),
          _go('juri_birak',
              _leave ? 'Emin misin? Koltuğu bırak' : 'Koltuğu bırak', () {
            if (!_leave) return setState(() => _leave = true);
            unawaited(_store.closeJury());
            Navigator.of(context).pop();
          }, _leave ? Px.red : Px.grey),
        ];
      case JuryStage.egitim:
        return [
          if (note != null) note,
          PixelText(
              '${s.week}. hafta / ${JuryGame.weeks} · Hakkın: ${s.slots}${g.balanced ? '' : ' · Kadroda bir yetenek eksik'}',
              color: Colors.white),
          for (final (i, r) in s.team.indexed)
            panel([
              GestureDetector(
                key: ValueKey('juri_aday_$i'),
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _open = _open == i ? null : i),
                child: Semantics(
                  button: true,
                  expanded: _open == i,
                  child: Row(children: [
                    PixelPortrait(
                        id: r.face, size: 34 * u, mood: moodOf(r.mood, 0)),
                    SizedBox(width: 5 * u),
                    Expanded(
                        child: PixelText('${r.name}\n${[
                      for (final k in Skill.values) '${k.label} ${r.skills[k]}'
                    ].join(' · ')}\nMoral ${r.mood}')),
                    PixelIcon(_open == i ? PixelGlyph.up : PixelGlyph.down,
                        color: Px.lilac[1]),
                  ]),
                ),
              ),
              if (_open == i) ...[
                for (final k in Skill.values)
                  _go(
                      'ders_${k.name}',
                      '${k.label} çalıştır',
                      s.slots > 0
                          ? () => _do(() => _msg = g.teach(r, k))
                          : null),
                _go(
                    'dertles',
                    'Dertleş',
                    s.slots > 0 ? () => _do(() => _msg = g.talk(r)) : null,
                    Px.blue),
              ],
            ]),
          _go('juri_ilerle',
              s.week == JuryGame.weeks ? 'Final gecesine çık' : 'Haftayı bitir',
              () {
            _do(() {
              _msg = null;
              _open = null;
              g.endWeek();
            }, top: true);
          }, Px.gold, PixelGlyph.forward),
        ];
      case JuryStage.son:
        return [
          panel([
            const PixelText('Final gecesi', scale: 2),
            const PixelText(
                'Beş kişi perdenin arkasında el ele. Bu kez perdeyi sen açacaksın. Adları ne olsun?'),
            _PixelField(_band, key: const ValueKey('juri_grup'), max: 16),
            _go('juri_final', 'Perdeyi aç', () {
              final n = _band.text.trim();
              if (n.isEmpty) return;
              FocusScope.of(context).unfocus();
              _do(() {
                final b = g.debut(n);
                GameAudio.play(b.position <= 20 ? Sfx.kutla : Sfx.red);
                _msg = switch (b.position) {
                  1 =>
                    '$n ilk şarkısıyla 1 numara! Ödülü alırken seni sahneye çağırdılar.',
                  <= 20 =>
                    '$n ${b.position}. sıradan girdi. Kuliste beş kişi aynı anda sana sarıldı.',
                  _ =>
                    '$n ${b.position}. sırada kaldı. "Bir daha" dediler. Senin eski cümlendi.',
                };
              }, top: true);
            }, Px.pink, PixelGlyph.star),
          ], Px.gold),
        ];
    }
  }

  Widget _hall(double u, JuryGame g) => PixelPanel(
        ramp: Px.blue,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PixelText('Yetiştirdiğin gruplar', scale: 2),
          PixelText(g.title, color: Px.textSoft),
          for (final b in g.s.bands.reversed.take(8)) ...[
            SizedBox(height: 3 * u),
            PixelText('${b.name}: ${b.position}. sıra'),
            Wrap(children: [
              for (final f in b.faces) PixelPortrait(id: f, size: 26 * u)
            ]),
          ],
        ]),
      );
}

/// Jüri masası: ortada sen, karşında sıradaki aday ya da kadron.
class _JuryScene extends StatelessWidget {
  final JuryGame g;
  const _JuryScene(this.g);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context), s = g.s;
    final stage = s.stage == JuryStage.secme
        ? [g.now.face]
        : [for (final r in s.team) r.face];
    return SizedBox(
      width: 228 * u,
      height: _roomH * u,
      child: ClipRect(
        child: Stack(children: [
          const _Frame('assets/pixel/oda_juri.png', w: 228, h: _roomH, rows: 4),
          for (final (i, f) in stage.indexed)
            Positioned(
                left: (100 - 13 * (stage.length - 1) + i * 26) * u,
                top: 24 * u,
                child: MiniSprite(
                    portrait: f,
                    frame: s.stage == JuryStage.secme ? 6 : 3 + i % 3)),
          Positioned(
              left: 128 * u,
              top: 44 * u,
              child: MiniSprite(portrait: s.portrait)),
          const _Frame('assets/pixel/juri_masa.png',
              w: 228, h: _roomH, rows: 4),
        ]),
      ),
    );
  }
}

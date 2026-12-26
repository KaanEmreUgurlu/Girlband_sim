part of '../main.dart';

const String _kOffsetKey = 'rhythmOffset';

/// Ritim oyunu. Pop değeri konserde hasılat katkısı (0..0.15, geçilirse 0);
/// [solo] iken performans (0..1, geçilirse -1).
class RhythmScreen extends ConsumerStatefulWidget {
  final List<int?> portraits;
  final bool solo;
  const RhythmScreen({super.key, required this.portraits, this.solo = false});
  @override
  ConsumerState<RhythmScreen> createState() => _RhythmScreenState();
}

enum _Stage { ready, playing, paused, done }

class _RhythmScreenState extends ConsumerState<RhythmScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const int _fallMs = 1700;

  late final Ticker _ticker;
  final Stopwatch _watch = Stopwatch();
  RhythmLevel _level = RhythmLevel.kolay;
  RhythmJudge _judge = RhythmJudge(RhythmLevel.kolay, kConcertNotes);
  _Stage _stage = _Stage.ready;
  int _drift = 0; // saat ile müziğin farkı
  int _offset = 0; // oyuncunun gecikme ayarı
  int _lastSync = 0;
  int _now = 0;
  Verdict? _shown;
  int _shownAt = -9999;
  final List<int> _laneFlash = [-9999, -9999, -9999];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick); // hiç oynanmasa da dispose güvenli
    WidgetsBinding.instance.addObserver(this);
    _offset = ref.read(sharedPrefsProvider).getInt(_kOffsetKey) ?? 0;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _stage == _Stage.playing) {
      _watch.stop();
      _ticker.stop();
      setState(() => _stage = _Stage.paused);
    }
  }

  Future<void> _start() async {
    _judge = RhythmJudge(_level, kConcertNotes);
    _drift = 0;
    _now = 0;
    _lastSync = 0;
    await GameAudio.I.restartConcert();
    if (!mounted) return;
    _watch
      ..reset()
      ..start();
    setState(() => _stage = _Stage.playing);
    _ticker.start();
  }

  // Duraklatınca baştan başlanır: müzikle eşleme bozulmasın.
  void _tick(Duration _) {
    final raw = _watch.elapsedMilliseconds + _drift;
    if (raw - _lastSync > 700) {
      _lastSync = raw;
      unawaited(GameAudio.I.positionMs().then((p) {
        if (p == null || p <= 0 || !mounted) return;
        final d = p - (_watch.elapsedMilliseconds + _drift);
        if (d.abs() > 25) _drift += d.abs() > 250 ? d : d ~/ 3;
      }));
    }
    _now = raw - _offset;
    if (_judge.sweep(_now) > 0) _show(Verdict.miss);
    if (raw > kConcertMs + 400) {
      _finish();
      return;
    }
    setState(() {});
  }

  void _show(Verdict v) {
    _shown = v;
    _shownAt = _now;
  }

  void _finish() {
    _ticker.stop();
    _watch.stop();
    _judge.sweep(1 << 30);
    GameAudio.play(Sfx.alkis);
    setState(() => _stage = _Stage.done);
  }

  void _hit(int lane) {
    if (_stage != _Stage.playing) return;
    _laneFlash[lane] = _now;
    final v = _judge.hit(lane, _now);
    if (v == null) return;
    HapticFeedback.selectionClick();
    // Müzik kapalıysa ezgi dokunuşlardan duyulur
    if (!GameAudio.musicOn) {
      GameAudio.play([Sfx.nota0, Sfx.nota1, Sfx.nota2][lane]);
    }
    _show(v);
  }

  void _leave() {
    GameAudio.I.music(Music.bina);
    final skipped = _stage == _Stage.ready;
    Navigator.of(context).pop(widget.solo
        ? (skipped ? -1.0 : _judge.accuracy * soloWeight(_judge.level))
        : (skipped ? 0.0 : _judge.bonus));
  }

  /// Zor ritim jüriyi daha çok etkiler.
  static double soloWeight(RhythmLevel l) => const [.8, .9, 1.0][l.index];

  void _setOffset(int v) {
    setState(() => _offset = v.clamp(-200, 400));
    ref.read(sharedPrefsProvider).setInt(_kOffsetKey, _offset);
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final beat = _now ~/ 455; // 132 bpm
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            SizedBox(height: 4 * u),
            SizedBox(
              width: 228 * u,
              height: _roomH * u,
              child: Stack(children: [
                _Frame('assets/pixel/oda_sahne.png',
                    w: 228,
                    h: _roomH,
                    row: PixelSettings.calmLights ? 0 : beat % 4,
                    rows: 4),
                for (final (i, p) in widget.portraits.indexed)
                  Positioned(
                    left: ((200 - 25 * (widget.portraits.length - 1)) ~/ 2 +
                            i * 25) *
                        u,
                    top: 34 * u,
                    child: MiniSprite(
                        portrait: p,
                        frame: _stage != _Stage.playing
                            ? 0
                            : const [3, 4, 3, 5][beat % 4]),
                  ),
              ]),
            ),
            Expanded(
              child: switch (_stage) {
                _Stage.ready => _intro(u),
                _Stage.paused => _message(
                    u,
                    widget.solo ? 'Müzik durdu' : 'Konser durdu',
                    'Şarkı baştan başlayacak.',
                    'Baştan başla',
                    _start),
                _Stage.done => _result(u),
                _Stage.playing => _lanes(u),
              },
            ),
          ]),
        ),
      ),
    );
  }

  Widget _lanes(double u) => Column(children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8 * u, vertical: 3 * u),
          child: Row(children: [
            Expanded(
                child: PixelText('Seri ${_judge.combo}', color: Colors.white)),
            Expanded(
                child: _now - _shownAt < 450 && _shown != null
                    ? PixelText(
                        switch (_shown!) {
                          Verdict.perfect => 'Harika!',
                          Verdict.good => 'İyi',
                          Verdict.miss => 'Kaçtı'
                        },
                        align: TextAlign.center,
                        color: switch (_shown!) {
                          Verdict.perfect => Px.gold[3],
                          Verdict.good => Px.blue[3],
                          Verdict.miss => Px.pink[3]
                        })
                    : const SizedBox()),
            Expanded(
                child: PixelText('%${(_judge.accuracy * 100).round()}',
                    align: TextAlign.right, color: Colors.white)),
          ]),
        ),
        Expanded(
          child: Semantics(
            label: 'Üç şerit: yıldız çizgiye gelince şeridine dokun',
            child: LayoutBuilder(
              builder: (_, box) => Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) => _hit(
                    (e.localPosition.dx / box.maxWidth * 3)
                        .floor()
                        .clamp(0, 2)),
                child: CustomPaint(
                  size: Size(box.maxWidth, box.maxHeight),
                  painter: _LanePainter(_judge, _now, _laneFlash, u),
                ),
              ),
            ),
          ),
        ),
      ]);

  Widget _intro(double u) =>
      ListView(padding: EdgeInsets.all(8 * u), children: [
        PixelPanel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const PixelText('Sahne senin!', scale: 2),
            SizedBox(height: 4 * u),
            PixelText(widget.solo
                ? 'Yıldızlar çizgiye gelince şeridine dokun. İyi çalarsan jüri etkilenir. Geçersen yalnızca yeteneğine bakarlar.'
                : 'Yıldızlar çizgiye gelince şeridine dokun. İyi çalarsan konser hasılatı artar. İstersen geçebilirsin; konser aynı geliri getirir.'),
            SizedBox(height: 6 * u),
            Row(children: [
              for (final l in RhythmLevel.values) ...[
                if (l.index > 0) SizedBox(width: 3 * u),
                Expanded(
                  child: Semantics(
                    selected: l == _level,
                    child: PixelButton(
                        label: widget.solo
                            ? '${l.label}\nen çok ${(soloWeight(l) * 100).round()}'
                            : '${l.label}\n+%${(l.maxBonus * 100).round()}',
                        ramp: l == _level ? Px.pink : Px.lilac,
                        maxLines: 2,
                        onTap: () => setState(() => _level = l)),
                  ),
                ),
              ],
            ]),
            SizedBox(height: 6 * u),
            PixelButton(label: 'Başla', glyph: PixelGlyph.play, onTap: _start),
            SizedBox(height: 4 * u),
            PixelButton(label: 'Oynamadan geç', ramp: Px.blue, onTap: _leave),
          ]),
        ),
        SizedBox(height: 5 * u),
        PixelPanel(
          ramp: Px.lilac,
          child: Column(children: [
            Row(children: [
              Expanded(child: PixelText('Ses gecikmesi: $_offset ms')),
              PixelButton(
                  label: '−',
                  expand: false,
                  ramp: Px.lilac,
                  onTap: () => _setOffset(_offset - 20)),
              SizedBox(width: 3 * u),
              PixelButton(
                  label: '+',
                  expand: false,
                  ramp: Px.lilac,
                  onTap: () => _setOffset(_offset + 20)),
            ]),
            const PixelText(
                'Kablosuz kulaklıkta yıldızlar sesten önce geliyorsa artır.',
                color: Px.textSoft),
          ]),
        ),
      ]);

  Widget _message(double u, String title, String text, String button,
          VoidCallback onTap) =>
      ListView(padding: EdgeInsets.all(8 * u), children: [
        PixelPanel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PixelText(title, scale: 2),
            SizedBox(height: 4 * u),
            PixelText(text),
            SizedBox(height: 6 * u),
            PixelButton(label: button, onTap: onTap),
          ]),
        ),
      ]);

  Widget _result(double u) {
    final s = _judge.stars;
    return ListView(padding: EdgeInsets.all(8 * u), children: [
      PixelPanel(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: EdgeInsets.all(3 * u),
                child: PixelIcon(PixelGlyph.star,
                    scale: 2, color: i < s ? Px.gold[2] : Px.paperDark),
              ),
          ]),
          PixelText(
              (widget.solo
                  ? const [
                      'Jüri not alıyor',
                      'Fena değil!',
                      'Jüri gülümsedi!',
                      'Jüri ayağa kalktı!'
                    ]
                  : const [
                      'Seyirci yine de alkışladı',
                      'Güzel konser!',
                      'Salon coştu!',
                      'Efsane bir gece!'
                    ])[s],
              align: TextAlign.center),
          SizedBox(height: 5 * u),
          PixelText(
              'Harika ${_judge.count(Verdict.perfect)} · İyi ${_judge.count(Verdict.good)} · Kaçan ${_judge.count(Verdict.miss)}',
              align: TextAlign.center),
          PixelText('En uzun seri ${_judge.bestCombo}',
              align: TextAlign.center, color: Px.textSoft),
          PixelText(
              widget.solo
                  ? 'Performans puanı: ${(_judge.accuracy * soloWeight(_judge.level) * 100).round()}/100'
                  : 'Hasılata katkı: +%${(_judge.bonus * 100).toStringAsFixed(1).replaceAll('.', ',')}',
              align: TextAlign.center),
          SizedBox(height: 6 * u),
          PixelButton(
              label: widget.solo ? 'Devam' : 'Kulise dön', onTap: _leave),
        ]),
      ),
    ]);
  }
}

class _LanePainter extends CustomPainter {
  final RhythmJudge judge;
  final int now;
  final List<int> flash;
  final double u;
  _LanePainter(this.judge, this.now, this.flash, this.u);

  static const _ramps = [Px.pink, Px.lilac, Px.blue];
  static const _star = [
    '.....#.....', '.....#.....', '....###....', '....###....', //
    '###########', '.#########.', '..#######..', '..#######..', //
    '.####.####.', '.##.....##.', '.#.......#.',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final w = (size.width / u).floor(), h = (size.height / u).floor();
    void r(num x, num y, num rw, num rh, Color c) => canvas.drawRect(
        Rect.fromLTWH(x * u, y * u, rw * u, rh * u), p..color = c);
    final lane = w ~/ 3, line = h - 34;
    for (var i = 0; i < 3; i++) {
      final x = i * lane + 3;
      final lit = now - flash[i] < 120 && now >= flash[i];
      r(x, 0, lane - 6, h, const Color(0xE61B0B33));
      if (lit) r(x, line - 40, lane - 6, 60, _ramps[i][1].withAlpha(140));
      r(x, 0, 1, h, _ramps[i][1]);
      r(x + lane - 7, 0, 1, h, _ramps[i][1]);
      r(x, line - 2, lane - 6, 1, Colors.white);
      r(x, line - 1, lane - 6, 16, _ramps[i][lit ? 3 : 1]);
      r(x + 2, line + 1, lane - 10, 12, lit ? Colors.white : _ramps[i][0]);
    }
    for (final n in judge.notes) {
      if (n.verdict != null) continue;
      final t = (n.ms - now) / _RhythmScreenState._fallMs;
      if (t > 1 || t < -.15) continue;
      final y = ((1 - t) * (line + 6)).round() - 5;
      final x = n.lane * lane + lane ~/ 2 - 17;
      for (final (yy, row) in _star.indexed) {
        for (var xx = 0; xx < 11; xx++) {
          if (row[xx] == '#') {
            r(x + xx * 3, y + yy * 3 - 11, 3, 3,
                yy < 4 ? Colors.white : _ramps[n.lane][3]);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_LanePainter o) => true;
}

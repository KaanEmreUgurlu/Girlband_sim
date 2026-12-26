part of '../main.dart';

// Aday modunun yetenek oyunları. Pop değeri 0..1; geçilirse -1.

class SkillGameScreen extends StatefulWidget {
  final Skill skill;
  final List<int?> portraits;
  final String title;
  final bool flow; // Sahne Akışı
  const SkillGameScreen(
      {super.key,
      required this.skill,
      required this.portraits,
      this.title = 'Sahne senin!',
      this.flow = false});
  @override
  State<SkillGameScreen> createState() => _SkillGameScreenState();
}

class _SkillGameScreenState extends State<SkillGameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  final _rng = math.Random();
  Duration _lastTick = Duration.zero;
  bool _playing = false, _hold = false;
  double? _score;

  VoiceGame? _voice;
  DanceGame? _dance;
  RhymeGame? _rhyme;
  FlowGame? _flow;
  int _demo = -1; // koreografide gösterilen adım; -1 sıra oyuncuda
  int _pose = 0;
  Timer? _timer;
  int _clock = 0; // kafiye süresi
  bool? _flash;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  // Uygulama arkaya geçerse oyun baştan başlar.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _playing) {
      _stop();
      setState(() {
        _voice = null;
        _dance = null;
        _rhyme = null;
        _flow = null;
      });
    }
  }

  void _stop() {
    _playing = false;
    _hold = false;
    _timer?.cancel();
    _ticker.stop();
  }

  void _start() {
    setState(() {
      _playing = true;
      _flash = null;
      _lastTick = Duration.zero;
      if (widget.flow) {
        _flow = FlowGame(_rng);
        return;
      }
      switch (widget.skill) {
        case Skill.vokal:
          _voice = VoiceGame(_rng);
        case Skill.dans:
          _dance = DanceGame(_rng);
        case Skill.rap:
          _rhyme = RhymeGame(_rng);
          _clock = 0;
      }
    });
    if (widget.skill == Skill.dans && !widget.flow) {
      _showSteps();
    } else {
      _ticker.start();
    }
  }

  void _finish(double v) {
    _stop();
    GameAudio.play(v >= .5 ? Sfx.alkis : Sfx.onay);
    setState(() => _score = v);
  }

  void _tick(Duration now) {
    final dt = (now - _lastTick).inMilliseconds.clamp(0, 50);
    _lastTick = now;
    if (_voice case final v?) {
      v.step(dt, _hold);
      if (v.done) return _finish(v.score);
    }
    if (_flow case final f?) {
      f.step(dt);
      if (f.done) return _finish(f.score);
    }
    if (_rhyme != null) {
      _clock += dt;
      if (_clock >= RhymeGame.timeMs) return _pick(null);
    }
    setState(() {});
  }

  void _pick(String? w) {
    final r = _rhyme!;
    final ok = r.pick(w, _clock);
    GameAudio.play(ok ? Sfx.nota2 : Sfx.kacti);
    _clock = 0;
    if (r.done) return _finish(r.score);
    setState(() => _flash = ok);
  }

  void _showSteps() {
    _timer?.cancel();
    final d = _dance!;
    var i = 0, on = false;
    setState(() => _demo = -2); // hazır ol
    _timer = Timer.periodic(const Duration(milliseconds: 330), (t) {
      on = !on;
      if (on && i < d.steps.length) {
        setState(() => _demo = d.steps[i]);
        GameAudio.play([Sfx.nota0, Sfx.nota1, Sfx.nota2, Sfx.nota1][_demo]);
        i++;
      } else if (i >= d.steps.length) {
        t.cancel();
        setState(() => _demo = -1);
      } else {
        setState(() => _demo = -2);
      }
    });
  }

  void _press(int pad) {
    final d = _dance!;
    if (_demo != -1 || d.done) return;
    final round = d.round;
    final ok = d.press(pad);
    GameAudio.play(
        ok ? [Sfx.nota0, Sfx.nota1, Sfx.nota2, Sfx.nota1][pad] : Sfx.kacti);
    setState(() {
      _pose = pad;
      _flash = ok;
    });
    if (d.done) return _finish(d.score);
    if (!ok || d.round != round) {
      setState(() => _demo = -2);
      _timer = Timer(const Duration(milliseconds: 500), _showSteps);
    }
  }

  void _leave() => Navigator.of(context).pop(_score ?? -1.0);

  static const _poses = [3, 0, 4, 5]; // yukarı, aşağı, sol, sağ
  int _frameFor(int i) {
    if (!_playing) return 0;
    if (_dance != null) {
      return _demo >= 0
          ? _poses[_demo]
          : _demo == -1
              ? _poses[_pose]
              : 0;
    }
    if (_voice case final v?) return v.inTune ? 6 : 0;
    if (_flow case final f?) return 3 + (f.ms ~/ 300 + i) % 3;
    return _clock ~/ 400 % 2 == 0 ? 6 : 3;
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final n = widget.portraits.length;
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
                const _Frame('assets/pixel/oda_sahne.png',
                    w: 228, h: _roomH, rows: 4),
                for (final (i, p) in widget.portraits.indexed)
                  Positioned(
                    left: ((200 - 25 * (n - 1)) ~/ 2 + i * 25) * u,
                    top: 34 * u,
                    child: MiniSprite(portrait: p, frame: _frameFor(i)),
                  ),
              ]),
            ),
            Expanded(
              child: _score != null
                  ? _result(u, _score!)
                  : !_playing
                      ? _intro(u)
                      : widget.flow
                          ? _flowView(u, _flow!)
                          : switch (widget.skill) {
                              Skill.vokal => _voiceView(u, _voice!),
                              Skill.dans => _danceView(u, _dance!),
                              Skill.rap => _rhymeView(u, _rhyme!),
                            },
            ),
          ]),
        ),
      ),
    );
  }

  Widget _intro(double u) =>
      ListView(padding: EdgeInsets.all(8 * u), children: [
        PixelPanel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PixelText(widget.title, scale: 2),
            SizedBox(height: 4 * u),
            PixelText(widget.flow
                ? 'Sahne Akışı: Parmağınla kendi ışığını takip et. Işık altın olunca merkezdesin ve iki kat sayılır.'
                : switch (widget.skill) {
                    Skill.vokal =>
                      'Nota Avı: Basılı tut, sesin yükselsin; bırak, insin. Işıklı yoldan çıkma.',
                    Skill.dans =>
                      'Koreografi: Adımları izle, sonra aynı sırayla dokun. İki hata hakkın var.',
                    Skill.rap =>
                      'Kafiye Savaşı: Satırı tamamlayan kafiyeyi süre bitmeden seç.',
                  }),
            SizedBox(height: 6 * u),
            PixelButton(label: 'Başla', glyph: PixelGlyph.play, onTap: _start),
            SizedBox(height: 4 * u),
            PixelButton(label: 'Oynamadan geç', ramp: Px.blue, onTap: _leave),
            SizedBox(height: 3 * u),
            const PixelText('Geçersen yalnızca yeteneğin konuşur.',
                color: Px.textSoft),
          ]),
        ),
      ]);

  Widget _result(double u, double v) {
    final stars = v >= .85
        ? 3
        : v >= .6
            ? 2
            : v >= .3
                ? 1
                : 0;
    return ListView(padding: EdgeInsets.all(8 * u), children: [
      PixelPanel(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: EdgeInsets.all(3 * u),
                child: PixelIcon(PixelGlyph.star,
                    scale: 2, color: i < stars ? Px.gold[2] : Px.paperDark),
              ),
          ]),
          PixelText(
              const [
                'Bu sefer olmadı ama vazgeçmedin',
                'Fena değil!',
                'Herkes sana baktı!',
                'Kusursuz!'
              ][stars],
              align: TextAlign.center),
          SizedBox(height: 4 * u),
          PixelText('Performans puanı: ${(v * 100).round()}/100',
              align: TextAlign.center),
          SizedBox(height: 6 * u),
          PixelButton(label: 'Devam', onTap: _leave),
        ]),
      ),
    ]);
  }

  // ── Nota Avı ──

  Widget _voiceView(double u, VoiceGame v) => Semantics(
        label: 'Basılı tutunca ses yükselir',
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => _hold = true,
          onPointerUp: (_) => _hold = false,
          onPointerCancel: (_) => _hold = false,
          child: Column(children: [
            Padding(
              padding: EdgeInsets.all(5 * u),
              child: Row(children: [
                Expanded(
                    child: PixelText(
                        v.inTune ? 'Tam tonunda!' : 'Işığı takip et',
                        color: v.inTune ? Px.gold[3] : Colors.white)),
                PixelText('%${(v.score * 100).round()}', color: Colors.white),
              ]),
            ),
            Expanded(
                child: CustomPaint(
                    size: Size.infinite, painter: _VoicePainter(v, u))),
            Padding(
              padding: EdgeInsets.all(6 * u),
              child: PixelText('Basılı tut: tizleş · Bırak: pesleş',
                  align: TextAlign.center, color: Px.lilac[3]),
            ),
          ]),
        ),
      );

  // ── Sahne Akışı ──

  Widget _flowView(double u, FlowGame f) => Column(children: [
        Padding(
          padding: EdgeInsets.all(5 * u),
          child: Row(children: [
            Expanded(
                child: PixelText(
                    f.centre
                        ? 'Merkez senin!'
                        : f.inLight
                            ? 'Tam yerindesin'
                            : 'Işığına koş!',
                    color: f.centre
                        ? Px.gold[3]
                        : f.inLight
                            ? Px.pink[3]
                            : Colors.white)),
            PixelText('%${(f.score * 100).round()}', color: Colors.white),
          ]),
        ),
        Expanded(
          child: LayoutBuilder(builder: (_, box) {
            // Kare sahne: ışık her telefonda yuvarlak kalır.
            final w = math.min(box.maxWidth, box.maxHeight), h = w;
            void aim(PointerEvent e) =>
                f.aim(e.localPosition.dx / w, e.localPosition.dy / h);
            final others = [...widget.portraits]..remove(_me);
            // Öndeki arkadakini kapatır.
            final cast = <(double, double, int?, bool)>[
              for (var i = 1; i < 5; i++)
                if (i <= others.length)
                  (
                    f.spot(i, f.ms).$1,
                    f.spot(i, f.ms).$2,
                    others[i - 1],
                    false
                  ),
              (f.x, f.y, _me, true),
            ]..sort((a, b) => a.$2.compareTo(b.$2));
            return Center(
                child: SizedBox(
                    width: w,
                    height: h,
                    child: Semantics(
                      label: 'Işığı parmağınla takip et',
                      child: Listener(
                        key: const ValueKey('akis_sahne'),
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: aim,
                        onPointerMove: aim,
                        child: CustomPaint(
                          painter: _FlowPainter(f, u),
                          child: Stack(clipBehavior: Clip.hardEdge, children: [
                            const SizedBox.expand(),
                            for (final (x, y, p, me) in cast)
                              Positioned(
                                left: ((x * w / u).round() - 14) * u,
                                top: ((y * h / u).round() - 26) * u,
                                child: Transform.scale(
                                    scale: 2,
                                    alignment: Alignment.bottomCenter,
                                    filterQuality: FilterQuality.none,
                                    child: MiniSprite(
                                        portrait: p,
                                        frame: me && !f.inLight
                                            ? 1 + f.ms ~/ 140 % 2
                                            : 3 +
                                                (f.ms ~/ 300 + (p ?? 0)) % 3)),
                              ),
                          ]),
                        ),
                      ),
                    )));
          }),
        ),
        Padding(
          padding: EdgeInsets.all(4 * u),
          child: PixelText('Parmağını sahnede sürükle',
              align: TextAlign.center, color: Px.lilac[3]),
        ),
      ]);

  int? get _me => widget.portraits[widget.portraits.length ~/ 2];

  // ── Koreografi ──

  Widget _danceView(double u, DanceGame d) {
    Widget pad(int i) => Expanded(
          child: Padding(
            padding: EdgeInsets.all(3 * u),
            child: Semantics(
              button: true,
              label: const ['Yukarı', 'Aşağı', 'Sol', 'Sağ'][i],
              child: GestureDetector(
                key: ValueKey('adim_$i'),
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) => _press(i),
                child: CustomPaint(
                  painter: _PadPainter(
                      const [Px.pink, Px.blue, Px.gold, Px.lilac][i],
                      u,
                      _demo == i),
                  child: Center(
                    child: Transform.flip(
                        flipX: i == 3,
                        child: PixelIcon(
                            const [
                              PixelGlyph.up,
                              PixelGlyph.down,
                              PixelGlyph.back,
                              PixelGlyph.back
                            ][i],
                            scale: 3,
                            color: Colors.white)),
                  ),
                ),
              ),
            ),
          ),
        );
    return Padding(
      padding: EdgeInsets.all(5 * u),
      child: Column(children: [
        Row(children: [
          Expanded(
              child: PixelText(
                  _demo != -1
                      ? 'İzle...'
                      : 'Sıra sende: ${d.entered}/${d.steps.length}',
                  color: _demo != -1 ? Px.gold[3] : Colors.white)),
          for (var i = 0; i < 2; i++)
            PixelIcon(PixelGlyph.heart,
                color: i < d.lives ? Px.pink[3] : Px.grey[0]),
          SizedBox(width: 6 * u),
          PixelText('Tur ${d.round + 1}/${DanceGame.rounds}',
              color: Colors.white),
        ]),
        SizedBox(height: 4 * u),
        Expanded(
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [pad(0), pad(1)])),
        Expanded(
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [pad(2), pad(3)])),
      ]),
    );
  }

  // ── Kafiye Savaşı ──

  Widget _rhymeView(double u, RhymeGame r) {
    final q = r.deck[r.index];
    final left = 1 - _clock / RhymeGame.timeMs;
    return ListView(padding: EdgeInsets.all(8 * u), children: [
      PixelPanel(
        ramp: left < .3 ? Px.red : Px.lilac,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
                child: PixelText('Satır ${r.index + 1}/${RhymeGame.rounds}',
                    color: Px.textSoft)),
            if (_flash != null)
              PixelText(_flash! ? 'Kafiye tuttu!' : 'Tutmadı',
                  color: _flash! ? Px.pink[1] : Px.red[1]),
          ]),
          SizedBox(height: 3 * u),
          _Bar(left.clamp(0.0, 1.0), left < .3 ? Px.red[2] : Px.gold[2]),
          SizedBox(height: 6 * u),
          PixelText(q.line),
          SizedBox(height: 6 * u),
          for (final w in q.words) ...[
            PixelButton(
                key: ValueKey('kafiye_$w'),
                label: w,
                ramp: Px.pink,
                onTap: () => _pick(w)),
            SizedBox(height: 3 * u),
          ],
        ]),
      ),
    ]);
  }
}

/// Düz piksel çubuk.
class _Bar extends StatelessWidget {
  final double value;
  final Color color;
  const _Bar(this.value, this.color);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return Container(
      height: 6 * u,
      color: Px.ink,
      padding: EdgeInsets.all(u),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
            widthFactor: value,
            heightFactor: 1,
            child: ColoredBox(color: color)),
      ),
    );
  }
}

class _PadPainter extends CustomPainter {
  final List<Color> ramp;
  final double u;
  final bool lit;
  _PadPainter(this.ramp, this.u, this.lit);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final w = (size.width / u).floor(), h = (size.height / u).floor();
    void r(num x, num y, num rw, num rh, Color c) => canvas.drawRect(
        Rect.fromLTWH(x * u, y * u, rw * u, rh * u), p..color = c);
    r(1, 0, w - 2, h, Px.ink);
    r(0, 1, w, h - 2, Px.ink);
    r(1, 1, w - 2, h - 2, ramp[lit ? 3 : 1]);
    r(3, 3, w - 6, h - 6, ramp[lit ? 4 : 2]);
    if (lit) r(6, 6, w - 12, h - 12, ramp[3]);
  }

  @override
  bool shouldRepaint(_PadPainter o) => o.lit != lit || o.u != u;
}

class _VoicePainter extends CustomPainter {
  final VoiceGame g;
  final double u;
  _VoicePainter(this.g, this.u);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final w = (size.width / u).floor(), h = (size.height / u).floor();
    void r(num x, num y, num rw, num rh, Color c) => canvas.drawRect(
        Rect.fromLTWH(x * u, y * u, rw * u, rh * u), p..color = c);
    r(0, 0, w, h, const Color(0xE61B0B33));
    for (var y = 8; y < h; y += 16) {
      r(0, y, w, 1, const Color(0xFF38205E));
    }
    final me = w ~/ 4;
    final half = (VoiceGame.band * (h - 16)).round();
    for (var x = 0; x < w; x += 3) {
      final at = g.ms + (x - me) * 22;
      if (at < 0) continue;
      final y = (8 + (1 - g.target(at)) * (h - 16)).round();
      final past = x < me;
      r(x, y - half, 3, half * 2, past ? Px.lilac[0] : Px.lilac[1]);
      r(x, y - half, 3, 2, past ? Px.lilac[1] : Px.pink[3]);
      r(x, y + half - 2, 3, 2, past ? Px.lilac[1] : Px.pink[3]);
    }
    final y = (8 + (1 - g.pitch) * (h - 16)).round();
    final on = g.inTune;
    r(me - 6, y - 6, 13, 13, Px.ink);
    r(me - 5, y - 5, 11, 11, on ? Px.gold[2] : Px.blue[2]);
    r(me - 3, y - 4, 4, 3, Colors.white);
    if (on) {
      for (final (dx, dy) in const [(-12, -8), (10, -10), (-10, 9), (12, 6)]) {
        r(me + dx, y + dy, 3, 3, Px.gold[4]);
      }
    }
  }

  @override
  bool shouldRepaint(_VoicePainter o) => true;
}

class _FlowPainter extends CustomPainter {
  final FlowGame g;
  final double u;
  _FlowPainter(this.g, this.u);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final w = (size.width / u).floor(), h = (size.height / u).floor();
    void r(num x, num y, num rw, num rh, Color c) => canvas.drawRect(
        Rect.fromLTWH(x * u, y * u, rw * u, rh * u), p..color = c);
    r(0, 0, w, h, const Color(0xFF1B0B33));
    // Işıklı pist
    for (var y = 0; y * 20 < h; y++) {
      for (var x = 0; x * 20 < w; x++) {
        if ((x + y) % 2 == 0) {
          final on = (x * 3 + y * 5 + g.ms ~/ 600) % 7 == 0;
          r(x * 20, y * 20, 20, 20,
              on ? const Color(0xFF4A2A7C) : const Color(0xFF2A1450));
        }
      }
    }
    // Yer işaretleri
    for (final (i, (sx, sy)) in FlowGame.slots.indexed) {
      final x = (sx * w).round(), y = (sy * h).round();
      final c = i == 0 ? Px.gold[1] : Px.lilac[1];
      r(x - 4, y, 9, 1, c);
      r(x, y - 2, 1, 5, c);
    }
    // Spot: ekran oranı ne olursa olsun kuralla aynı sınır
    final (tx, ty) = g.spot(0, g.ms);
    final cx = tx * w, cy = ty * h;
    final ramp = g.centre ? Px.gold : Px.pink;
    final ry = FlowGame.radius * h, rx = FlowGame.radius * w;
    for (var y = -ry.floor(); y <= ry; y += 2) {
      final half = rx * math.sqrt(math.max(0, 1 - y * y / (ry * ry)));
      r((cx - half).round(), (cy + y).round(), (half * 2).round(), 2,
          g.inLight ? ramp[3] : ramp[1]);
      final in2 = half - 4;
      if (in2 > 0 && y.abs() < ry - 3) {
        r((cx - in2).round(), (cy + y).round(), (in2 * 2).round(), 2,
            g.inLight ? ramp[2] : ramp[0]);
      }
    }
  }

  @override
  bool shouldRepaint(_FlowPainter o) => true;
}

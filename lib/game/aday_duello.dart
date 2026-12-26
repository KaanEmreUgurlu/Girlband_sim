part of '../main.dart';

// Dans Düellosu ekranı. Pop değeri 0..1 (.5 üstü kazandın); geçilirse -1.

class DuelScreen extends StatefulWidget {
  final int? me, foe;
  final String foeName;
  final double power; // rakibin gücü
  const DuelScreen(
      {super.key,
      required this.me,
      required this.foe,
      required this.foeName,
      required this.power});
  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

class _DuelScreenState extends State<DuelScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _dirs = ['Yukarı', 'Aşağı', 'Sol', 'Sağ'];
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  DuelGame? _g;
  double? _score;
  bool? _flash;
  Offset? _down;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }

  // Uygulama arkaya geçerse düello baştan başlar.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _ticker.isActive) {
      _ticker.stop();
      setState(() => _g = null);
    }
  }

  void _start() {
    _lastTick = Duration.zero;
    setState(() => _g = DuelGame(math.Random(), rival: widget.power));
    _ticker.start();
  }

  void _tick(Duration now) {
    final g = _g!;
    g.step((now - _lastTick).inMilliseconds.clamp(0, 50));
    _lastTick = now;
    if (g.done) {
      _ticker.stop();
      _score = g.score;
      GameAudio.play(g.score > .5 ? Sfx.alkis : Sfx.red);
    }
    setState(() {});
  }

  void _swipe(int dir) {
    final g = _g;
    if (g == null || g.arrow == null) return;
    final ok = g.swipe(dir);
    GameAudio.play(ok ? Sfx.nota2 : Sfx.kacti);
    setState(() => _flash = ok);
  }

  // Parmak yeterince kayınca yön okunur.
  void _padMove(Offset at) {
    final from = _down;
    if (from == null) return;
    final d = at - from;
    if (d.distance < 24) return;
    _down = null;
    _swipe(_dirOf(d));
  }

  static int _dirOf(Offset d) => d.dx.abs() > d.dy.abs()
      ? (d.dx < 0 ? 2 : 3)
      : (d.dy < 0 ? 0 : 1);

  void _leave() => Navigator.of(context).pop(_score ?? -1.0);

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          child: _score != null
              ? _result(u, _score!)
              : _g == null
                  ? _intro(u)
                  : _play(u, _g!),
        ),
      ),
    );
  }

  Widget _intro(double u) =>
      ListView(padding: EdgeInsets.all(8 * u), children: [
        PixelPanel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const PixelText('Dans Düellosu', scale: 2),
            SizedBox(height: 4 * u),
            PixelText(
                'Sırayla dans edersiniz, ilk sıra ${widget.foeName}\'de. Sıra sendeyken sahnede kendi ışığına yetiş; ok çıkınca alttaki alanda o yöne kaydır ya da oka dokun.'),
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

  Widget _result(double u, double v) =>
      ListView(padding: EdgeInsets.all(8 * u), children: [
        PixelPanel(
          ramp: v > .5 ? Px.gold : Px.lilac,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PixelText(v > .5 ? 'Salon senin!' : 'Salon ${widget.foeName} dedi',
                scale: 2, align: TextAlign.center),
            SizedBox(height: 4 * u),
            _meter(u, v),
            SizedBox(height: 4 * u),
            PixelText('Tutan hamle: ${_g!.hits}', align: TextAlign.center),
            SizedBox(height: 6 * u),
            PixelButton(label: 'Devam', onTap: _leave),
          ]),
        ),
      ]);

  // Seyirci ibresi: pembe sen, mavi rakip.
  Widget _meter(double u, double v) => Container(
        height: 8 * u,
        color: Px.ink,
        padding: EdgeInsets.all(u),
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
              flex: ((1 - v) * 1000).round() + 1,
              child: ColoredBox(color: Px.blue[2])),
          Container(width: 2 * u, color: Colors.white),
          Expanded(
              flex: (v * 1000).round() + 1,
              child: ColoredBox(color: Px.pink[2])),
        ]),
      );

  Widget _play(double u, DuelGame g) {
    return Column(children: [
      Padding(
        padding: EdgeInsets.all(4 * u),
        child: Column(children: [
          Row(children: [
            Expanded(child: PixelText(widget.foeName, color: Px.blue[3])),
            PixelText('Sen', color: Px.pink[3]),
          ]),
          SizedBox(height: 2 * u),
          _meter(u, g.score),
          SizedBox(height: 2 * u),
          PixelText(
              !g.myTurn
                  ? 'Sıra ${widget.foeName}\'de, izle...'
                  : g.arrow != null
                      ? 'Kaydır!'
                      : _flash == false
                          ? 'Kaçtı! Işığına dön'
                          : 'Sıra sende: ışığına yetiş',
              color: g.arrow != null ? Px.gold[3] : Colors.white),
        ]),
      ),
      Expanded(
        child: LayoutBuilder(builder: (_, box) {
          final w = math.min(box.maxWidth, box.maxHeight);
          void aim(PointerEvent e) =>
              g.aim(e.localPosition.dx / w, e.localPosition.dy / w);
          Widget dancer(double x, double y, int? p, int frame) => Positioned(
                left: ((x * w / u).round() - 14) * u,
                top: ((y * w / u).round() - 26) * u,
                child: Transform.scale(
                    scale: 2,
                    alignment: Alignment.bottomCenter,
                    filterQuality: FilterQuality.none,
                    child: MiniSprite(portrait: p, frame: frame)),
              );
          final beat = 3 + g.ms ~/ 250 % 3;
          return Center(
            child: SizedBox(
              width: w,
              height: w,
              child: Listener(
                key: const ValueKey('duello_sahne'),
                behavior: HitTestBehavior.opaque,
                onPointerDown: aim,
                onPointerMove: aim,
                child: CustomPaint(
                  painter: _DuelPainter(g, u),
                  child: Stack(clipBehavior: Clip.hardEdge, children: [
                    const SizedBox.expand(),
                    g.myTurn
                        ? dancer(.9, .2, widget.foe, 0)
                        : dancer(.5, .55, widget.foe, beat),
                    g.myTurn
                        ? dancer(g.x, g.y, widget.me,
                            g.inLight ? beat : 1 + g.ms ~/ 140 % 2)
                        : dancer(.12, .9, widget.me, 0),
                  ]),
                ),
              ),
            ),
          );
        }),
      ),
      Padding(
        padding: EdgeInsets.all(4 * u),
        child: Listener(
          key: const ValueKey('duello_kaydir'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _down = e.position,
          onPointerMove: (e) => _padMove(e.position),
          child: Row(children: [
            for (final i in const [2, 0, 1, 3])
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: u),
                  child: Semantics(
                    button: true,
                    label: _dirs[i],
                    child: GestureDetector(
                      key: ValueKey('duello_ok_$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _swipe(i),
                      child: SizedBox(
                        height: 40 * u,
                        child: CustomPaint(
                          painter: _PadPainter(
                              const [Px.pink, Px.blue, Px.gold, Px.lilac][i],
                              u,
                              g.arrow == i),
                          child: Center(child: _arrow(i, 2)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    ]);
  }

  static Widget _arrow(int i, int scale) => Transform.flip(
      flipX: i == 3,
      child: PixelIcon(
          const [
            PixelGlyph.up,
            PixelGlyph.down,
            PixelGlyph.back,
            PixelGlyph.back
          ][i],
          scale: scale,
          color: Colors.white));
}

class _DuelPainter extends CustomPainter {
  final DuelGame g;
  final double u;
  _DuelPainter(this.g, this.u);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final w = (size.width / u).floor(), h = (size.height / u).floor();
    void r(num x, num y, num rw, num rh, Color c) => canvas.drawRect(
        Rect.fromLTWH(x * u, y * u, rw * u, rh * u), p..color = c);
    r(0, 0, w, h, const Color(0xFF1B0B33));
    for (var y = 0; y * 20 < h; y++) {
      for (var x = 0; x * 20 < w; x++) {
        if ((x + y) % 2 == 0) {
          final on = (x * 3 + y * 5 + g.ms ~/ 400) % 6 == 0;
          r(x * 20, y * 20, 20, 20,
              on ? const Color(0xFF4A2A7C) : const Color(0xFF2A1450));
        }
      }
    }
    // Sıra kimdeyse ışık onun renginde.
    final (tx, ty) = g.myTurn ? g.spot(g.ms) : (.5, .55);
    final ramp = g.myTurn ? Px.pink : Px.blue;
    final cx = tx * w, cy = ty * h;
    final rx = DuelGame.radius * w, ry = DuelGame.radius * h;
    for (var y = -ry.floor(); y <= ry; y += 2) {
      final half = rx * math.sqrt(math.max(0, 1 - y * y / (ry * ry)));
      r((cx - half).round(), (cy + y).round(), (half * 2).round(), 2,
          g.myTurn && !g.inLight ? ramp[1] : ramp[3]);
      final in2 = half - 4;
      if (in2 > 0 && y.abs() < ry - 3) {
        r((cx - in2).round(), (cy + y).round(), (in2 * 2).round(), 2,
            g.myTurn && !g.inLight ? ramp[0] : ramp[2]);
      }
    }
  }

  @override
  bool shouldRepaint(_DuelPainter o) => true;
}

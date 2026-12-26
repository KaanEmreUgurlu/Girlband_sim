part of '../main.dart';

// Aday modunun sahnesi: odalar, sokakta yürüyüş ve kısa ara filmler.

/// Ev, içindeki eşyalarla birlikte.
class _HomeArt extends StatelessWidget {
  final int home, frame;
  final Set<String> items;
  final bool photo; // annenin fotoğrafı
  const _HomeArt(this.home, this.items, {this.frame = 0, this.photo = false});
  @override
  Widget build(BuildContext context) => Stack(children: [
        _Frame('assets/pixel/oda_ev$home.png',
            w: 228, h: _roomH, row: frame % 4, rows: 4),
        for (final i in kHomeItems)
          if (items.contains(i.key))
            _Frame('assets/pixel/esya_${i.key}.png',
                w: 228, h: _roomH, row: frame % 4, rows: 4),
        if (photo)
          _Frame('assets/pixel/esya_foto.png',
              w: 228, h: _roomH, row: frame % 4, rows: 4),
      ]);
}

/// Sağdan sola akan sokak; üç kat ayrı hızda kayar. [shift] sanat pikseli.
class _Street extends StatelessWidget {
  final int shift;
  final String kind;
  final Widget? front; // sokağa oturan bina
  final double frontAt; // binanın sol kenarı
  const _Street(this.shift,
      {this.kind = 'sehir', this.front, this.frontAt = 0});
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    List<Widget> layer(String name, double speed) {
      final x = (shift * speed).round() % 228;
      return [
        for (final k in [0, 228])
          Positioned(
              left: (k - x) * u,
              child: _Frame('assets/pixel/$name.png', w: 228, h: _roomH)),
      ];
    }

    return SizedBox(
      width: 228 * u,
      height: _roomH * u,
      child: Stack(children: [
        ...layer('gok_$kind', .25),
        ...layer('sokak_$kind', 1),
        if (front != null)
          Positioned(left: frontAt.round() * u, top: -11 * u, child: front!),
      ]),
    );
  }
}

/// Varılan yerin dış cephesi.
class _Facade extends StatelessWidget {
  final String name;
  final int frame;
  const _Facade(this.name, this.frame);
  @override
  Widget build(BuildContext context) => _Frame('assets/pixel/bina_$name.png',
      w: 114, h: 75, row: frame % 2, rows: 2);
}

/// Aynı evde iki oda yan yana.
class _HouseRooms extends StatelessWidget {
  final String left, right;
  final int level, frame;
  const _HouseRooms(this.left, this.right, this.level, this.frame);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (final (i, r) in [left, right].indexed) ...[
        if (i == 1) SizedBox(width: 6 * u),
        _Frame('assets/pixel/oda_grup_$r$level.png',
            w: 111, h: _roomH, row: frame % 4, rows: 4),
      ]
    ]);
  }
}

/// Yolda gördüğün hâlin: yürüyerek, motorla, arabayla ya da minibüsle.
class _RideArt extends StatelessWidget {
  final Ride ride;
  final int portrait, frame;
  const _RideArt(this.ride, this.portrait, this.frame);

  static int widthOf(Ride r) => switch (r) {
        Ride.yuru => 28,
        Ride.motor => 52,
        Ride.araba => 84,
        Ride.minibus => 104,
      };
  static const int height = 48;

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final (h, seat) = switch (ride) {
      Ride.yuru => (0, 0),
      Ride.motor => (30, 10),
      Ride.araba => (32, 27),
      Ride.minibus => (48, -1),
    };
    final bump = ride == Ride.yuru ? 0 : frame % 2;
    return SizedBox(
      width: widthOf(ride) * u,
      height: height * u,
      child: Stack(clipBehavior: Clip.none, children: [
        if (seat >= 0)
          Positioned(
              left: seat * u,
              bottom: (ride == Ride.yuru ? 0 : 12 - bump) * u,
              child: MiniSprite(
                  portrait: portrait,
                  frame: ride == Ride.yuru ? walkFrame(frame) : 13)),
        if (h > 0)
          Positioned(
              left: 0,
              bottom: 0,
              child: _Frame('assets/pixel/${ride.name}.png',
                  w: widthOf(ride), h: h, row: frame % 2, rows: 2)),
      ]),
    );
  }
}

/// Bulunduğun yer. Dar odalar yanındakiyle birlikte gösterilir; yer
/// değişince önce kısa bir sokak yürüyüşü oynar (dokunuşları engellemez).
class _SoloScene extends StatefulWidget {
  final SoloGame g;
  final String place;
  const _SoloScene(this.g, {required this.place});
  SoloState get s => g.s;
  Ride get ride => g.ride;

  /// Yer değişti mi? Aynı türden başka mekân da yolculuk ister.
  String get spot => place == 'yol' ? 'yol' : g.venue(place).front;
  @override
  State<_SoloScene> createState() => _SoloSceneState();
}

class _SoloSceneState extends State<_SoloScene>
    with SingleTickerProviderStateMixin {
  int _f = 0;
  Timer? _timer;
  bool _still = false;
  String _spot = '';
  late final AnimationController _walk;

  @override
  void initState() {
    super.initState();
    _spot = widget.spot; // geç okunursa ilk yolculuk kaçar
    _walk = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200), value: 1);
  }

  // İlk yolculukta sokak ve araç boş kare bırakmadan gelsin.
  void _loadRide() {
    for (final n in [
      for (final k in const ['sehir', 'mahalle', 'sahil']) ...[
        'gok_$k',
        'sokak_$k'
      ],
      if (widget.ride != Ride.yuru) widget.ride.name,
    ]) {
      precacheImage(AssetImage('assets/pixel/$n.png'), context);
    }
  }

  @override
  void didUpdateWidget(_SoloScene old) {
    super.didUpdateWidget(old);
    // Ajans binasının içinde sokağa çıkılmaz.
    const inside = {'prova', 'studyo', 'yatakhane', 'sahne', 'ofis'};
    if (old.ride != widget.ride) _loadRide();
    final was = _spot, now = _spot = widget.spot;
    if (was != now &&
        was != 'yol' &&
        now != 'yol' &&
        !(old.place == 'ev' && widget.place == 'ev') &&
        !_still &&
        !(widget.s.agency != null &&
            inside.contains(old.place) &&
            inside.contains(widget.place))) {
      _walk.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadRide();
    _timer?.cancel();
    _timer = null;
    _still =
        PixelSettings.calmLights || MediaQuery.disableAnimationsOf(context);
    if (_still || !TickerMode.valuesOf(context).enabled) return;
    _timer = Timer.periodic(
        const Duration(milliseconds: 280), (_) => setState(() => _f++));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _walk.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return SizedBox(
      width: 228 * u,
      height: _roomH * u,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _walk,
          builder: (context, room) => _walk.isAnimating
              ? Stack(children: [
                  // Hızlı araçta sokak da hızlı akar; sonunda bina belirir.
                  _travel(),
                  Positioned(
                      left: ((228 - _RideArt.widthOf(widget.ride)) / 2)
                              .roundToDouble() *
                          u,
                      top: (widget.ride == Ride.yuru ? 25 : 34) * u,
                      child: _RideArt(widget.ride, widget.s.portrait,
                          _walk.value < .82 ? (_walk.value * 16).floor() : 0)),
                ])
              : room!,
          child: _room(u),
        ),
      ),
    );
  }

  // Son bölümde yavaşlar ve gideceğin bina tam arkanda durur.
  Widget _travel() {
    final v = widget.g.venue(widget.place);
    final t = Curves.easeOutQuad.transform(_walk.value);
    final way = const [190, 420, 520, 470][widget.ride.index];
    return _Street((t * way).round(),
        kind: v.street,
        front: _Facade(v.front, _walk.value > .5 ? 1 : 0),
        // Araç binanın önünü kapatmasın
        frontAt: (widget.ride == Ride.yuru ? 57 : 112) + (1 - t) * way);
  }

  Widget _room(double u) {
    final s = widget.s;
    final place = widget.place;
    if (place == 'yol') {
      // Turne otobüsü karar verene dek yolda.
      return Stack(children: [
        _Street(_f * 8),
        Positioned(
            left: 66 * u,
            top: (36 + _f % 2) * u,
            child: const _Frame('assets/pixel/otobus.png', w: 96, h: 46)),
      ]);
    }
    // Mobilyaya göre durduğun yer.
    final x = switch (widget.g.venue(place).room) {
      'studyo_ev' => 124,
      'studyo_neon' || 'studyo_kule' => 84,
      'kafe_neon' => 88,
      'kafe_kitap' => 76,
      _ => 100,
    };

    final me = switch (place) {
      'prova' || 'sahne' => danceFrame(_f),
      'studyo' => _f % 6 < 4 ? 6 : 0,
      _ => idleFrame(_f),
    };
    // Yanındakiler: provada ve sahnede grup, kafede arkadaş
    final crew = s.phase == SoloPhase.kariyer
        ? (s.path == SoloPath.solo ? const <Peer>[] : s.mates)
        : s.peers.where((p) => !p.out).toList();
    final group = place == 'prova' || place == 'sahne' && s.mates.isNotEmpty;
    final others = <(int, int)>[
      if (place == 'kafe')
        (
          s.pending.any((p) => p == 'teklif' || p == 'yeni_kisi')
              ? contactOf(s.star!)!.portrait
              : faceOf(s, s.partner) ??
                  (crew.isEmpty ? s.friendPortrait : crew.first.portrait),
          x + 26
        ),
      if (place == 'ev' && widget.g.inHouse)
        for (final (i, p) in s.mates.take(3).indexed)
          (p.portrait, const [16, 136, 176][i]),
      if (group)
        for (final (i, p) in crew.take(4).indexed)
          (p.portrait, const [40, 70, 130, 160][i]),
    ];
    final y = place == 'sahne' ? 34 : 50;
    return Stack(clipBehavior: Clip.hardEdge, children: [
      const Positioned.fill(child: ColoredBox(color: Px.ink)),
      if (place == 'ev' && widget.g.inHouse)
        _HouseRooms('salon', 'mutfak', widget.g.houseLevel, _f)
      else if (place == 'ev')
        _HomeArt(s.home, s.items,
            frame: _f, photo: s.flags.contains('anne_yok'))
      else
        _Frame('assets/pixel/oda_${widget.g.venue(place).room}.png',
            w: 228, h: _roomH, row: _f % 4, rows: 4),
      for (final (p, px) in others)
        Positioned(
            left: px * u,
            top: y * u,
            child: MiniSprite(
                portrait: p,
                frame: group ? danceFrame(_f + px ~/ 30) : idleFrame(_f + px))),
      Positioned(
          left: (place == 'ev' ? (widget.g.inHouse ? 60 : 92) : x) * u,
          top: y * u,
          child: MiniSprite(portrait: s.portrait, frame: me)),
      // Hayran kulübünün ışık çubukları
      if (place == 'sahne' && s.club != null)
        for (var i = 0; i < 28; i++)
          Positioned(
              left: (3 + i * 8) * u,
              top: (74 + (i * 5 + _f) % 3) * u,
              child: SizedBox(
                  width: 2 * u,
                  height: 7 * u,
                  child:
                      ColoredBox(color: Color(kClubColors[s.clubColor].$2)))),
    ]);
  }
}

// ── Ara filmler ──

enum CutKind { goodbye, bus, arrive, course, meet, stage, memory, ride }

class CutScene {
  final CutKind kind;
  final SoloState s;
  final String caption;
  final int ms;
  final bool cheer;
  const CutScene._(this.kind, this.s, this.caption, this.ms,
      {this.cheer = false});
}

List<CutScene> introScenes(SoloState s) => [
      CutScene._(
          CutKind.goodbye,
          s,
          'Annen kapıda sana sarıldı: "Yemeğini unutma. Ben hep buradayım."',
          4200),
      CutScene._(
          CutKind.bus, s, 'Şehir camdan akıyor. Artık geri dönüş yok.', 3000),
      CutScene._(
          CutKind.arrive,
          s,
          s.home == 0
              ? 'Paran bir bodrum katına yetti. Ama anahtar senin.'
              : 'Küçük bir oda, büyük bir ayna. Anahtar senin.',
          3000),
      CutScene._(CutKind.course, s,
          'İlk ders günü. Adres cebinde: ${SoloGame(s).courseName}.', 3200),
      CutScene._(CutKind.meet, s, 'İçeride biri sana doğru geliyor.', 2800),
    ];

List<CutScene> movingScenes(SoloState s) => [
      CutScene._(
          CutKind.bus, s, 'Kutular, saksılar ve bir sürü anı yolda.', 2400),
      CutScene._(
          CutKind.arrive,
          s,
          SoloGame(s).inHouse
              ? '${SoloGame(s).houseName}: Kapıda beş isim yazıyor, biri senin.'
              : 'Yeni evin: ${kHomes[s.home].name}.',
          2600),
    ];

/// Yeni aracın ilk turu; [cheer] burada kullanılmaz.
List<CutScene> rideScenes(SoloState s, Ride r) => [
      CutScene._(
          CutKind.ride,
          s,
          switch (r) {
            Ride.motor =>
              'Rüzgâra karşı kendi şarkını söyledin. Kimse duymadı, en güzel konserindi.',
            Ride.araba => 'Üstünü açtın, radyoyu açtın. Radyoda sen vardın.',
            _ =>
              'Şoför kapıyı açtı: "Nereye gidiyoruz?" İlk kez cevabı bilmiyordun.',
          },
          4600),
    ];

List<CutScene> tourScenes(SoloState s, TourRoute r) => [
      CutScene._(
          CutKind.bus,
          s,
          'Kontak döndü. İlk durak ${r.cities.first}, son durak ${r.cities.last}.',
          3200),
    ];

List<CutScene> memoryScenes(SoloState s) => [
      CutScene._(
          CutKind.memory, s, '"Yemeğini unutma. Ben hep buradayım."', 5200),
    ];

List<CutScene> debutScenes(SoloState s) => [
      CutScene._(CutKind.stage, s, 'Işıklar sönüyor. ${s.mates.length + 1} kişi el ele.', 2600),
      CutScene._(CutKind.stage, s, 'Ve bütün salon adını bağırıyor!', 3200,
          cheer: true),
    ];

List<CutScene> awardScenes(SoloState s, List<String> won) => [
      CutScene._(CutKind.stage, s, 'Yılın ödül gecesi. Zarf açılıyor...', 2600),
      CutScene._(
          CutKind.stage,
          s,
          won.isEmpty
              ? 'Başka bir isim okundu. Alkışladın.'
              : 'Adın okundu: ${won.first}!',
          2800,
          cheer: won.isNotEmpty),
    ];

/// Tam ekran kısa film. Dokununca sıradaki sahneye geçer, sonda kapanır.
class SoloCutscene extends StatefulWidget {
  final List<CutScene> scenes;
  const SoloCutscene(this.scenes, {super.key});
  @override
  State<SoloCutscene> createState() => _SoloCutsceneState();
}

class _SoloCutsceneState extends State<SoloCutscene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  int _i = 0;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this)
      ..addStatusListener((st) {
        if (st == AnimationStatus.completed) _next();
      });
    _run();
  }

  void _run() {
    _c
      ..duration = Duration(milliseconds: widget.scenes[_i].ms)
      ..forward(from: 0);
  }

  void _next() {
    if (_closed || !mounted) return;
    if (_i + 1 >= widget.scenes.length) {
      _closed = true;
      Navigator.of(context).pop();
      return;
    }
    setState(() => _i++);
    _run();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final scene = widget.scenes[_i];
    final still =
        PixelSettings.calmLights || MediaQuery.disableAnimationsOf(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _next();
      },
      child: Scaffold(
        backgroundColor: Px.ink,
        body: Semantics(
          button: true,
          label: 'Ara sahne. Geçmek için dokun.',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _next,
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(
                      width: 228 * u,
                      height: _roomH * u,
                      child: ClipRect(
                        child: AnimatedBuilder(
                            animation: _c,
                            builder: (_, __) =>
                                _paint(scene, still ? .5 : _c.value, u)),
                      ),
                    ),
                    SizedBox(height: 10 * u),
                    SizedBox(
                      width: 210 * u,
                      child: PixelText(scene.caption,
                          align: TextAlign.center, color: Colors.white),
                    ),
                    SizedBox(height: 14 * u),
                    const PixelText('Geçmek için dokun',
                        align: TextAlign.center, color: Color(0xFFB49CF4)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _paint(CutScene c, double t, double u) {
    final f = (t * c.ms / 280).floor();
    Widget at(num x, num y, Widget w) =>
        Positioned(left: x.round() * u, top: y.round() * u, child: w);
    Widget mini(int frame) => MiniSprite(portrait: c.s.portrait, frame: frame);
    Widget mum(int frame) => _Frame('assets/pixel/anne.png',
        w: 28, h: 30, col: frame, cols: kMiniFrames);
    switch (c.kind) {
      case CutKind.goodbye:
        // yaklaş, sarıl, kapıya yürü
        final walkIn = (t / .25).clamp(0.0, 1.0);
        final out = ((t - .68) / .32).clamp(0.0, 1.0);
        final x = t < .68 ? 130 - 42 * walkIn : 88 - 76 * out;
        return Stack(children: [
          _Frame('assets/pixel/oda_aile.png',
              w: 228, h: _roomH, row: f % 4, rows: 4),
          at(74 + (t < .68 ? 0 : 22 * out), 50, mum(t > .7 ? 4 + f % 2 : 0)),
          at(x, 50, mini(walkIn < 1 || out > 0 ? walkFrame(f) : 0)),
          if (t > .28 && t < .72)
            for (var i = 0; i < 3; i++)
              if ((t - .28) * 9 > i)
                at(82 + i * 9, 42 - ((t - .28) * 60 + i * 5) % 26,
                    PixelIcon(PixelGlyph.heart, color: Px.pink[2 + i % 2])),
        ]);
      case CutKind.memory:
        // Oda kararır, annesi yavaşça silinir, bir kalp kalır.
        final fade = ((t - .25) / .5).clamp(0.0, 1.0);
        return Stack(children: [
          _Frame('assets/pixel/oda_aile.png',
              w: 228, h: _roomH, row: f % 4, rows: 4),
          at(74, 50,
              Opacity(opacity: 1 - (fade * 5).round() / 5, child: mum(0))),
          Positioned.fill(
              child: ColoredBox(
                  color: Px.ink.withValues(alpha: (fade * 5).round() / 10))),
          at(100, 50, mini(0)),
          if (t > .7)
            at(80, 46 - (t - .7) * 40,
                PixelIcon(PixelGlyph.heart, color: Px.gold[3])),
        ]);
      case CutKind.bus:
        return Stack(children: [
          _Street((t * c.ms / 9).round()),
          at(66, 36 + f % 2,
              const _Frame('assets/pixel/otobus.png', w: 96, h: 46)),
        ]);
      case CutKind.ride:
        final r = SoloGame(c.s).ride;
        final w = _RideArt.widthOf(r);
        // Soldan gelir, ortada süzülür, sağdan çıkar.
        final x = t < .2
            ? -w + (114 + w / 2) * (t / .2)
            : t < .8
                ? 114 - w / 2
                : 114 - w / 2 + (114 + w / 2) * ((t - .8) / .2);
        return Stack(children: [
          _Street((t * c.ms / 5).round()),
          at(x, 34, _RideArt(r, c.s.portrait, f)),
          for (var i = 0; i < 3; i++)
            if (t > .2 && t < .8)
              at(x - 6 - (f * 5 + i * 9) % 26, 30 - (f * 3 + i * 7) % 18,
                  PixelIcon(PixelGlyph.heart, color: Px.pink[2 + i % 2])),
        ]);
      case CutKind.arrive:
        final w = ((t - .4) / .35).clamp(0.0, 1.0);
        // Önce binanın önünden geçersin, sonra içeri.
        final home = SoloGame(c.s).venue('ev');
        if (t < .4) {
          final k = Curves.easeOut.transform(t / .4);
          return Stack(children: [
            _Street((k * 90).round(),
                kind: home.street,
                front: _Facade(home.front, f),
                frontAt: 57 + (1 - k) * 90),
            at(100, 43, mini(k < .95 ? walkFrame(f) : 0)),
          ]);
        }
        return Stack(children: [
          if (SoloGame(c.s).inHouse)
            _HouseRooms('salon', 'mutfak', SoloGame(c.s).houseLevel, f)
          else
            _HomeArt(c.s.home, c.s.items,
                frame: f, photo: c.s.flags.contains('anne_yok')),
          at(200 - 108 * w, 50, mini(w < 1 ? walkFrame(f) : danceFrame(f))),
        ]);
      case CutKind.course:
        // Sokaktan yürürsün, kursun tabelası yaklaşır.
        final k = Curves.easeOut.transform((t / .8).clamp(0.0, 1.0));
        return Stack(children: [
          _Street((k * 130).round(),
              kind: 'mahalle',
              front: _Facade(SoloGame(c.s).venue('prova').front, f),
              frontAt: 57 + (1 - k) * 130),
          at(100, 43, mini(k < .97 ? walkFrame(f) : 0)),
        ]);
      case CutKind.meet:
        final k = (t / .55).clamp(0.0, 1.0);
        return Stack(children: [
          _Frame('assets/pixel/oda_${SoloGame(c.s).venue('prova').room}.png',
              w: 228, h: _roomH, row: f % 4, rows: 4),
          at(78, 50, mini(idleFrame(f))),
          at(
              220 - 108 * k,
              50,
              MiniSprite(
                  portrait: c.s.friendPortrait,
                  frame: k < 1 ? walkFrame(f) : idleFrame(f))),
          if (t > .65)
            at(100, 36, PixelIcon(PixelGlyph.star, color: Px.gold[3])),
        ]);
      case CutKind.stage:
        final faces = c.s.path == SoloPath.solo
            ? [c.s.portrait]
            : [
                for (final p in c.s.mates.take(2)) p.portrait,
                c.s.portrait,
                for (final p in c.s.mates.skip(2)) p.portrait
              ];
        final left = 100 - 15 * (faces.length - 1);
        return Stack(children: [
          _Frame('assets/pixel/oda_sahne.png',
              w: 228, h: _roomH, row: f % 4, rows: 4),
          for (final (i, p) in faces.indexed)
            at(
                left + i * 30,
                34,
                MiniSprite(
                    portrait: p,
                    frame: c.cheer ? danceFrame(f + i) : idleFrame(f + i))),
          if (c.cheer)
            for (var i = 0; i < 26; i++)
              at(
                  (i * 53) % 226,
                  ((i * 31) % 84 + t * 90) % 84,
                  SizedBox(
                      width: 3 * u,
                      height: 3 * u,
                      child: ColoredBox(
                          color: [
                        Px.pink[3],
                        Px.gold[3],
                        Px.blue[3],
                        Colors.white
                      ][i % 4]))),
        ]);
    }
  }
}

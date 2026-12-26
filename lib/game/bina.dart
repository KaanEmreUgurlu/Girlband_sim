part of '../main.dart';

// Ana ekran: ajans binası. Bir odaya dokununca o odanın işleri açılır.

enum Room {
  sahne('Sahne', PixelGlyph.stadium, wide: true),
  studyo('Stüdyo', PixelGlyph.note),
  ofis('Ofis', PixelGlyph.coin),
  prova('Prova Odası', PixelGlyph.dance, wide: true),
  yatakhane('Yatakhane', PixelGlyph.bed),
  kafe('Kafe', PixelGlyph.phone);

  const Room(this.label, this.glyph, {this.wide = false});
  final String label;
  final PixelGlyph glyph;
  final bool wide;
  int get artWidth => wide ? 228 : 111;
}

const int _roomH = 84;

void openRoom(BuildContext context, Room room) => Navigator.of(context)
    .push(MaterialPageRoute(builder: (_) => RoomScreen(room)));

/// Alt panelde seçili üye (PlayerIdol.id).
final selectedIdolProvider = StateProvider<int?>((ref) => null);

typedef _Mini = ({int idolId, int? portrait, int frame, bool sleeping});

class _GameScaffold extends ConsumerWidget {
  final PlayerCareer career;
  const _GameScaffold({required this.career});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companyCount = ref.watch(myInventoryProvider).value?.length ?? 0;
    final elimThisMonth = ref.watch(usageProvider)[UsageKind.elimination] ?? 0;
    final hiredCoaches =
        ref.watch(coachPoolProvider).value?.where((c) => c.isHired).length ?? 0;
    final isFreshCareer = career.phase == 'recruiting' &&
        companyCount == 0 &&
        career.currentWeek == 1 &&
        career.currentMonth == 1 &&
        career.currentYear == 1;
    if (isFreshCareer && !ref.read(onboardingShownProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || ref.read(onboardingShownProvider)) return;
        ref.read(onboardingShownProvider.notifier).state = true;
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const HowToPlayScreen()));
      });
    }

    String? advanceBlock;
    if (career.phase == 'recruiting' && companyCount < kRecruitTarget) {
      advanceBlock =
          'Önce Sahne\'deki seçmelerden $kRecruitTarget kişi seç (şu an $companyCount).';
    } else if (career.phase == 'elimination' &&
        companyCount > kElimTarget &&
        career.currentWeek == 4 &&
        elimThisMonth < kElimPerMonth) {
      advanceBlock =
          'Ay sonu: önce Prova Odası\'nda $kElimPerMonth kişi elemelisin.';
    } else if (career.phase == 'elimination' && hiredCoaches == 0) {
      advanceBlock =
          'Önce Prova Odası\'nda en az 1 koç tut, yoksa kimse gelişmez.';
    }

    // "Geri" oyunu kapatmaz, ana menüye döner.
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (did, _) {
          if (!did) ref.read(inGameProvider.notifier).state = false;
        },
        child: Scaffold(
          body: SafeArea(
            child: Column(children: [
              _TopBar(career: career, companyCount: companyCount),
              Expanded(child: _Building(career: career)),
              _BottomPanel(career: career, advanceBlock: advanceBlock),
            ]),
          ),
        ));
  }
}

// ── Üst şerit ──
class _TopBar extends ConsumerWidget {
  final PlayerCareer career;
  final int companyCount;
  const _TopBar({required this.career, required this.companyCount});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = pixelUnit(context);
    final wallet = ref.watch(walletProvider).value ?? 0;
    final pending = ref.watch(pendingEventsProvider).value?.length ?? 0;
    return Padding(
      padding: EdgeInsets.fromLTRB(4 * u, 3 * u, 4 * u, 0),
      child: PixelPanel(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
        child: Row(children: [
          _BarButton(
              glyph: PixelGlyph.home,
              label: 'Ana menü',
              onTap: () => ref.read(inGameProvider.notifier).state = false),
          SizedBox(width: 3 * u),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                PixelText(
                    '${career.currentYear}. Yıl · ${career.currentMonth}. Ay · ${career.currentWeek}. Hafta',
                    maxLines: 1),
                PixelText(
                    career.phase == 'debuted'
                        ? stripEmoji(
                            seasonLabel(seasonForMonth(career.currentMonth)))
                        : _phaseLabel(career.phase, companyCount),
                    color: Px.textSoft,
                    maxLines: 1),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Para hareketleri',
            child: InkWell(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const FinanceHistoryScreen())),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: EdgeInsets.symmetric(horizontal: 3 * u),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  PixelIcon(PixelGlyph.coin, color: Px.gold[1]),
                  SizedBox(width: 3 * u),
                  PixelText('${fmtMoney(wallet)}₺'),
                ]),
              ),
            ),
          ),
          Stack(clipBehavior: Clip.none, children: [
            _BarButton(
                glyph: PixelGlyph.bell,
                label: pending > 0 ? '$pending karar bekliyor' : 'Kararlar',
                onTap: () => openRoom(context, Room.ofis)),
            if (pending > 0)
              Positioned(
                right: 0,
                top: 4 * u,
                child: IgnorePointer(
                  child: Container(
                    color: Px.red[2],
                    padding: EdgeInsets.symmetric(horizontal: 3 * u),
                    child: PixelText('$pending', color: Colors.white),
                  ),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  final PixelGlyph glyph;
  final String label;
  final VoidCallback onTap;
  const _BarButton(
      {required this.glyph, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: () {
            GameFeedback.tap();
            onTap();
          },
          child: SizedBox(
              width: 48,
              height: 48,
              child: Center(child: PixelIcon(glyph, color: Px.pink[2]))),
        ),
      );
}

String fmtMoney(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

// ── Bina ──
class _Building extends ConsumerStatefulWidget {
  final PlayerCareer career;
  const _Building({required this.career});
  @override
  ConsumerState<_Building> createState() => _BuildingState();
}

class _BuildingState extends ConsumerState<_Building> {
  Timer? _timer;
  int _f = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    if (PixelSettings.calmLights ||
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      return;
    }
    _timer = Timer.periodic(
        const Duration(milliseconds: 280), (_) => setState(() => _f++));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Map<Room, List<_Mini>> _people() {
    final out = {for (final r in Room.values) r: <_Mini>[]};
    void put(Room r, int idolId, String? image, int i, {bool sleep = false}) {
      final f = _f + i;
      final frame = sleep
          ? 7
          : switch (r) {
              Room.prova => danceFrame(f),
              Room.studyo => f % 6 < 4 ? 6 : 0,
              Room.sahne => f % 8 < 2 ? 4 : 0,
              Room.kafe => f % 6 < 2 ? 5 : idleFrame(f),
              Room.ofis => f % 6 < 3 ? 6 : 0,
              Room.yatakhane => 7,
            };
      out[r]!.add((
        idolId: idolId,
        portrait: portraitId(image),
        frame: frame,
        sleeping: r == Room.yatakhane
      ));
    }

    final dash = ref.watch(groupDashboardProvider).value;
    if (dash != null) {
      final plan = ref.watch(programProvider).value ?? const {};
      for (final (i, m) in dash.members.indexed) {
        final a = plan[m.idol.id] ?? Activity.practice;
        put(Room.values.byName(a.key), m.idol.id, m.char.imagePath, i);
      }
      return out;
    }
    final mine = ref.watch(myInventoryProvider).value ?? const [];
    for (final (i, m) in mine.indexed) {
      final idol = m['idol'] as PlayerIdol;
      final tired = idol.fatigue >= 60;
      final r = tired ? Room.yatakhane : Room.prova;
      if (out[r]!.length < (tired ? 4 : 8)) {
        put(r, idol.id, (m['character'] as GeneratedCharacter).imagePath, i);
      }
    }
    if (widget.career.phase == 'recruiting') {
      final camp = ref.watch(traineeCampProvider).value ?? const [];
      for (final (i, c) in camp.take(4).indexed) {
        put(Room.sahne, -c.id, c.imagePath, i * 2);
      }
    }
    return out;
  }

  /// Odada bekleyen iş varsa kısa açıklaması.
  String? _alert(Room r) {
    final c = widget.career;
    final dash = ref.watch(groupDashboardProvider).value;
    final count = ref.watch(myInventoryProvider).value?.length ?? 0;
    final coaches =
        ref.watch(coachPoolProvider).value?.where((x) => x.isHired).length ?? 0;
    switch (r) {
      case Room.sahne:
        if (c.phase == 'recruiting') return 'Seçmeler sürüyor';
        if (c.phase == 'elimination' && count <= kElimTarget && count > 0) {
          return 'Grubu kur';
        }
        final e = ref.watch(concertEligibilityProvider).value;
        if (dash != null &&
            (e?.unlocked ?? false) &&
            dash.group.lastConcertMonth != absMonthOf(c)) {
          return 'Konser verebilirsin';
        }
        return null;
      case Room.prova:
        if (c.phase != 'recruiting' && coaches == 0) return 'Koç gerekli';
        if (c.phase == 'elimination' &&
            count > kElimTarget &&
            (ref.watch(usageProvider)[UsageKind.elimination] ?? 0) <
                kElimPerMonth) {
          return 'Eleme zamanı';
        }
        return null;
      case Room.studyo:
        return dash != null && dash.group.lastReleaseMonth != absMonthOf(c)
            ? 'Yeni şarkı çıkarabilirsin'
            : null;
      case Room.ofis:
        return (ref.watch(pendingEventsProvider).value ?? const []).isNotEmpty
            ? 'Karar bekliyor'
            : null;
      case Room.yatakhane || Room.kafe:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final people = _people();
    final debuted = ref.watch(groupDashboardProvider).value != null;
    Widget room(Room r) => _RoomTile(
        room: r,
        frame: _f % 4,
        people: people[r]!,
        locked: !debuted && (r == Room.studyo || r == Room.kafe),
        alert: _alert(r));
    Widget floor(List<Widget> rooms) =>
        Row(mainAxisSize: MainAxisSize.min, children: rooms);
    final slab = _Slab(frame: _f);
    return Stack(fit: StackFit.expand, children: [
      IgnorePointer(
        child: CustomPaint(
            painter: _SeasonPainter(
                seasonForMonth(widget.career.currentMonth), _f, u)),
      ),
      LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              SizedBox(height: 4 * u),
              _RoofSign(name: widget.career.agencyName, frame: _f),
              Container(
                width: 240 * u,
                color: Px.ink,
                padding: EdgeInsets.fromLTRB(6 * u, 0, 6 * u, 0),
                child: Column(children: [
                  slab,
                  room(Room.sahne),
                  slab,
                  floor([
                    room(Room.studyo),
                    SizedBox(width: 6 * u),
                    room(Room.ofis)
                  ]),
                  slab,
                  room(Room.prova),
                  slab,
                  floor([
                    room(Room.yatakhane),
                    SizedBox(width: 6 * u),
                    room(Room.kafe)
                  ]),
                  slab,
                ]),
              ),
            ]),
          ),
        ),
      ),
    ]);
  }
}

/// Neon ajans tabelası.
class _RoofSign extends StatelessWidget {
  final String name;
  final int frame;
  const _RoofSign({required this.name, required this.frame});
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final long = name.length > 14;
    return Column(children: [
      CustomPaint(
        painter: _SignPainter(frame, u),
        child: Container(
          constraints: BoxConstraints(maxWidth: 220 * u, minWidth: 110 * u),
          padding: EdgeInsets.symmetric(horizontal: 10 * u, vertical: 6 * u),
          child: PixelText(name.replaceAll('i', 'İ').toUpperCase(),
              scale: long ? 1 : 2,
              color: const Color(0xFFFFE0F2),
              shadow: const Color(0xFFB81F86),
              align: TextAlign.center,
              maxLines: 1),
        ),
      ),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < 2; i++) ...[
          if (i > 0) SizedBox(width: 70 * u),
          Container(width: 4 * u, height: 5 * u, color: Px.lilac[1]),
        ]
      ]),
    ]);
  }
}

class _SignPainter extends CustomPainter {
  final int f;
  final double u;
  _SignPainter(this.f, this.u);
  @override
  void paint(Canvas canvas, Size size) {
    final w = (size.width / u).round(), h = (size.height / u).round();
    final p = Paint()..isAntiAlias = false;
    void r(num x, num y, num rw, num rh, Color c) => canvas.drawRect(
        Rect.fromLTWH(x * u, y * u, rw * u, rh * u), p..color = c);
    r(0, 0, w, h, Px.ink);
    r(2, 2, w - 4, h - 4, const Color(0xFF2C1250));
    for (var x = 2; x < w - 3; x += 6) {
      final on = (x ~/ 6 + f) % 2 == 0;
      for (final y in [1, h - 2]) {
        r(x, y, 2, 1, on ? Colors.white : Px.pink[2]);
      }
    }
  }

  @override
  bool shouldRepaint(_SignPainter o) => o.f != f || o.u != u;
}

/// Kat arası ışıklı şerit.
class _Slab extends StatelessWidget {
  final int frame;
  const _Slab({required this.frame});
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return CustomPaint(
        size: Size(228 * u, 6 * u), painter: _SlabPainter(frame, u));
  }
}

class _SlabPainter extends CustomPainter {
  final int f;
  final double u;
  _SlabPainter(this.f, this.u);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    void r(num x, num y, num w, num h, Color c) => canvas.drawRect(
        Rect.fromLTWH(x * u, y * u, w * u, h * u), p..color = c);
    r(0, 1, 228, 4, const Color(0xFF4A2482));
    r(0, 1, 228, 1, Px.lilac[3]);
    for (var i = 0; i < 228; i += 8) {
      r(i + 2, 3, 3, 1, (i ~/ 8 + f) % 3 == 0 ? Colors.white : Px.pink[2]);
    }
  }

  @override
  bool shouldRepaint(_SlabPainter o) => o.f != f || o.u != u;
}

class _RoomTile extends ConsumerWidget {
  final Room room;
  final int frame;
  final List<_Mini> people;
  final bool locked;
  final String? alert;
  const _RoomTile(
      {required this.room,
      required this.frame,
      required this.people,
      required this.locked,
      this.alert});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = pixelUnit(context);
    final w = room.artWidth;
    final selected = ref.watch(selectedIdolProvider);
    // Kişiler odaya eşit aralıkla dizilir
    final n = people.length;
    final left = room.wide ? 34 : 4, span = room.wide ? 160 : 103;
    final step = n == 0 ? 0 : math.min(32, (span - 28) ~/ math.max(1, n - 1));
    final start = left + (span - (28 + step * math.max(0, n - 1))) ~/ 2;
    final y = room == Room.sahne ? 34 : 50;
    return Semantics(
      button: true,
      label: '${room.label}${locked ? ', kapalı' : ''}'
          '${alert == null ? '' : ', $alert'}',
      child: GestureDetector(
        key: ValueKey('oda_${room.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (locked) {
            GameFeedback.blocked();
            ScaffoldMessenger.of(context)
              ..clearSnackBars()
              ..showSnackBar(SnackBar(
                  content: Text('${room.label} debütten sonra açılır.')));
            return;
          }
          GameAudio.play(Sfx.kapi);
          openRoom(context, room);
        },
        child: SizedBox(
          width: w * u,
          height: _roomH * u,
          child: Stack(clipBehavior: Clip.hardEdge, children: [
            _Frame('assets/pixel/oda_${room.name}.png',
                w: w, h: _roomH, row: frame, rows: 4),
            for (final (i, m) in people.indexed)
              Positioned(
                left: (start + step * i) * u,
                top: y * u,
                child: GestureDetector(
                  onTap: m.idolId < 0
                      ? null
                      : () {
                          GameFeedback.tap();
                          ref.read(selectedIdolProvider.notifier).state =
                              m.idolId;
                        },
                  child: MiniSprite(portrait: m.portrait, frame: m.frame),
                ),
              ),
            for (final (i, m) in people.indexed)
              if (m.idolId == selected && selected != null)
                Positioned(
                  left: (start + step * i + 11) * u,
                  top: (y - 3 - frame % 2) * u,
                  child: CustomPaint(
                      size: Size(7 * u, 4 * u), painter: _ArrowPainter(u)),
                ),
            if (people.isNotEmpty && room == Room.yatakhane)
              Positioned(
                  left: (start + 22) * u,
                  top: (38 - frame) * u,
                  child: const PixelIcon(PixelGlyph.zzz, color: Colors.white)),
            if (locked)
              Positioned.fill(
                  child: ColoredBox(
                      color: Px.ink.withAlpha(190),
                      child: const Center(
                          child: PixelIcon(PixelGlyph.lock,
                              color: Color(0xFFC6A2F4), scale: 2)))),
            Positioned(
              left: 3 * u,
              top: 5 * u,
              child: Container(
                color: Px.ink,
                padding:
                    EdgeInsets.symmetric(horizontal: 4 * u, vertical: 1 * u),
                child: PixelText(room.label, color: Colors.white, maxLines: 1),
              ),
            ),
            if (alert != null && !locked)
              Positioned(
                right: 4 * u,
                top: (4 + (frame == 0 ? 1 : 0)) * u,
                child: Container(
                  color: Px.ink,
                  padding: EdgeInsets.all(u),
                  child: Container(
                      color: Colors.white,
                      width: 12 * u,
                      height: 14 * u,
                      alignment: Alignment.center,
                      child: PixelText('!', color: Px.red[2])),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  final double u;
  _ArrowPainter(this.u);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..isAntiAlias = false
      ..color = Px.gold[3];
    for (var i = 0; i < 4; i++) {
      canvas.drawRect(Rect.fromLTWH(i * u, i * u, (7 - 2 * i) * u, u), p);
    }
  }

  @override
  bool shouldRepaint(_ArrowPainter o) => o.u != u;
}

/// Kareleri alt alta/yan yana dizili görselden tek kare gösterir.
class _Frame extends StatelessWidget {
  final String asset;
  final int w, h, row, rows, col, cols;
  final ui.Image? image; // verilirse asset yerine çizilir
  const _Frame(this.asset,
      {this.image,
      required this.w,
      required this.h,
      this.row = 0,
      this.rows = 1,
      this.col = 0,
      this.cols = 1});
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    // Çizimler iki kat ince: tek sayılı ölçekte yumuşatmak gerekir.
    final odd = (u * MediaQuery.devicePixelRatioOf(context)).round().isOdd;
    final quality = odd ? FilterQuality.medium : FilterQuality.none;
    return SizedBox(
      width: w * u,
      height: h * u,
      child: ClipRect(
        child: Stack(children: [
          Positioned(
            left: -col * w * u,
            top: -row * h * u,
            width: w * cols * u,
            height: h * rows * u,
            child: image != null
                ? RawImage(
                    image: image, fit: BoxFit.fill, filterQuality: quality)
                : Image.asset(asset,
                    fit: BoxFit.fill,
                    filterQuality: quality,
                    gaplessPlayback: true,
                    excludeFromSemantics: true),
          ),
        ]),
      ),
    );
  }
}

const int kMiniFrames = 14;

/// Kare dizileri: yumuşak adım, dans ve arada göz kırpan duruş.
int walkFrame(int i) => const [1, 9, 2, 10][i % 4];
int danceFrame(int i) => const [3, 11, 4, 12, 5, 11, 3, 12][i % 8];
int idleFrame(int i) => i % 11 == 10 ? 8 : 0;

/// Karakterin küçük hali. [frame]: 0 duruş, 1-2 ve 9-10 yürüme, 3-5, 11 ve 12
/// dans, 6 şarkı, 7 uyku, 8 göz kırpma, 13 oturma.
class MiniSprite extends StatelessWidget {
  final int? portrait;
  final int frame;
  const MiniSprite({super.key, required this.portrait, this.frame = 0});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: LookStore.I,
      builder: (_, __) => switch (LookStore.I.of(portrait)?.mini) {
            final img? => _Frame('',
                image: img, w: 28, h: 30, col: frame, cols: kMiniFrames),
            _ => _Frame('assets/pixel/mini.png',
                w: 28,
                h: 30,
                row: (portrait ?? 1) - 1,
                rows: faceCount,
                col: frame,
                cols: kMiniFrames),
          });
}

/// Mevsim: kar, taç yaprağı, yaz ışıltısı, sonbahar yaprağı.
class _SeasonPainter extends CustomPainter {
  final Season season;
  final int f;
  final double u;
  _SeasonPainter(this.season, this.f, this.u);

  static final _seeds = () {
    final r = math.Random(7);
    return List.generate(
        26, (_) => (r.nextDouble(), r.nextDouble(), 1 + r.nextInt(2)));
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final colors = switch (season) {
      Season.kis => [Colors.white, const Color(0xFFC8F4FF)],
      Season.ilkbahar => [Px.pink[3], Px.pink[4]],
      Season.yaz => [Px.gold[3], Px.gold[4]],
      Season.sonbahar => [const Color(0xFFFF9A3C), Px.red[3]],
    };
    final h = (size.height / u).floor(), w = (size.width / u).floor();
    for (final (i, s) in _seeds.indexed) {
      final summer = season == Season.yaz;
      final y = ((s.$2 * h) + (summer ? 0 : f * s.$3 * 1.5)) % h;
      final x = (s.$1 * w + (summer ? 0 : math.sin((f + i * 5) / 6) * 4)) % w;
      if (summer && (f + i) % 7 > 2) continue;
      p.color = colors[i % 2];
      final wide = season == Season.kis ? 2 : 3;
      canvas.drawRect(
          Rect.fromLTWH(x.floor() * u, y.floor() * u, wide * u, 2 * u), p);
    }
  }

  @override
  bool shouldRepaint(_SeasonPainter o) =>
      o.f != f || o.season != season || o.u != u;
}

// ── Alt panel ──
class _BottomPanel extends ConsumerWidget {
  final PlayerCareer career;
  final String? advanceBlock;
  const _BottomPanel({required this.career, required this.advanceBlock});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = pixelUnit(context);
    final dash = ref.watch(groupDashboardProvider).value;
    final pending = ref.watch(pendingEventsProvider).value?.length ?? 0;
    final blocked = advanceBlock != null || pending > 0;
    return PixelPanel(
      padding: const EdgeInsets.all(3),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (dash != null && dash.members.isNotEmpty)
          _MemberStrip(dash: dash)
        else
          _Guide(career: career),
        SizedBox(height: 3 * u),
        Row(children: [
          if (dash != null) ...[
            Expanded(
              flex: 2,
              child: PixelButton(
                  label: 'Program',
                  glyph: PixelGlyph.calendar,
                  ramp: Px.lilac,
                  maxLines: 1,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const ProgramScreen()))),
            ),
            SizedBox(width: 4 * u),
          ],
          Expanded(
            flex: 3,
            child: PixelButton(
              label: 'Haftayı bitir',
              glyph: PixelGlyph.forward,
              ramp: blocked ? Px.grey : Px.pink,
              maxLines: 1,
              onTap: () => _finishWeek(context, ref, career, advanceBlock),
            ),
          ),
        ]),
      ]),
    );
  }
}

/// Debüt öncesi: sıradaki adımı söyler.
class _Guide extends ConsumerWidget {
  final PlayerCareer career;
  const _Guide({required this.career});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = pixelUnit(context);
    final count = ref.watch(myInventoryProvider).value?.length ?? 0;
    final coaches =
        ref.watch(coachPoolProvider).value?.where((x) => x.isHired).length ?? 0;
    final (text, room, label) = career.phase == 'recruiting'
        ? (
            'Yıldızlarını bul: $count/$kRecruitTarget stajyer seçildi.',
            Room.sahne,
            'Seçmelere git'
          )
        : count <= kElimTarget
            ? ('Kadro hazır. Debüt zamanı!', Room.sahne, 'Grubu kur')
            : coaches == 0
                ? ('Stajyerlerin çalışmak istiyor.', Room.prova, 'Koç tut')
                : (
                    'Eleme: $count kişiden $kElimTarget kişi kalacak.',
                    Room.prova,
                    'Prova Odası'
                  );
    return Row(children: [
      Expanded(child: PixelText(text)),
      SizedBox(width: 4 * u),
      PixelButton(
          label: label,
          ramp: Px.blue,
          expand: false,
          maxLines: 1,
          onTap: () => openRoom(context, room)),
    ]);
  }
}

class _MemberStrip extends ConsumerWidget {
  final GroupDashboard dash;
  const _MemberStrip({required this.dash});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = pixelUnit(context);
    final sel = ref.watch(selectedIdolProvider);
    final found = dash.members.indexWhere((m) => m.idol.id == sel);
    final i = found < 0 ? 0 : found;
    final m = dash.members[i];
    final plan = ref.watch(programProvider).value ?? const {};
    void go(int d) => ref.read(selectedIdolProvider.notifier).state = dash
        .members[(i + d + dash.members.length) % dash.members.length].idol.id;
    Widget arrow(int d) => Semantics(
          button: true,
          label: d < 0 ? 'Önceki üye' : 'Sonraki üye',
          child: InkWell(
            onTap: () => go(d),
            child: SizedBox(
                width: 36,
                height: 56,
                child: Center(
                    child: RotatedBox(
                        quarterTurns: d < 0 ? 2 : 0,
                        child: PixelIcon(PixelGlyph.play, color: Px.pink[2])))),
          ),
        );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        arrow(-1),
        Semantics(
          button: true,
          label: '${m.char.name} ayrıntısı',
          child: InkWell(
            onTap: () => _showIdolDetailSheet(context, ref, m.idol.id, m.char),
            child: CharacterAvatar(
                imagePath: m.char.imagePath,
                initial: m.char.name,
                ringWidth: u,
                size: 44 * u,
                mood: moodOf(m.idol.mood, m.idol.fatigue)),
          ),
        ),
        SizedBox(width: 5 * u),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            PixelText('${m.char.name} · ${positionTr(m.position)}',
                maxLines: 1),
            SizedBox(height: 2 * u),
            _MiniBar('Moral', m.idol.mood, Px.pink[2]),
            SizedBox(height: 2 * u),
            _MiniBar('Enerji', 100 - m.idol.fatigue, Px.blue[2]),
          ]),
        ),
        arrow(1),
      ]),
      SizedBox(height: 3 * u),
      ActivityPicker(
          idolIds: [m.idol.id], current: plan[m.idol.id] ?? Activity.practice),
    ]);
  }
}

class _MiniBar extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _MiniBar(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return Row(children: [
      SizedBox(width: 34 * u, child: PixelText(label, maxLines: 1)),
      Expanded(child: GameBar(value: value / 100, color: color, height: 8 * u)),
    ]);
  }
}

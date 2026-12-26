part of '../main.dart';

// Aday modunda grup evi ve yakınlarının sırları.

/// Grup evinin kesiti: altı oda, içinde yaşayanlar. Bir odaya dokununca
/// o dönemin küçük anı yaşanır.
class _HouseView extends StatefulWidget {
  final SoloGame g;
  final void Function(HouseRoom, String text, String effects) onMoment;
  final VoidCallback onShop;
  const _HouseView(this.g, {required this.onMoment, required this.onShop});
  @override
  State<_HouseView> createState() => _HouseViewState();
}

class _HouseViewState extends State<_HouseView> {
  int _f = 0;
  Timer? _timer;
  String? _msg;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    _timer = null;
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

  void _enter(HouseRoom r) {
    final g = widget.g, why = g.houseBlocked();
    if (why != null) {
      GameFeedback.blocked();
      return setState(() => _msg = why);
    }
    GameAudio.play(Sfx.kapi);
    final m = g.houseMoment(r)!;
    widget.onMoment(r, m.text, m.effects);
  }

  // Odada kimin ne yaptığı: gezinen, dans eden, uyuyan.
  Widget _person(double u, HouseRoom r, int portrait, int i, int n) {
    final f = _f + i * 5 + r.index * 3;
    final base = n == 1 ? 42 : 12 + i * (62 ~/ math.max(1, n - 1));
    final (frame, dx) = switch (r) {
      HouseRoom.prova => (danceFrame(f), 0),
      HouseRoom.hazirlik => (f % 9 < 2 ? 12 : idleFrame(f), 0),
      HouseRoom.mutfak => (f % 8 < 3 ? 4 : idleFrame(f), 0),
      HouseRoom.yatak => (idleFrame(f), 0),
      _ => () {
          // Sağa sola kısa yürüyüş, arada duraklama
          final k = f % 48;
          final x = k < 8
              ? k
              : k < 24
                  ? 8
                  : k < 32
                      ? 32 - k
                      : 0;
          return (k < 8 || k >= 24 && k < 32 ? walkFrame(f) : idleFrame(f), x);
        }(),
    };
    return Positioned(
        left: (base + dx) * u,
        top: 50 * u,
        child: MiniSprite(portrait: portrait, frame: frame));
  }

  Widget _room(double u, HouseRoom r) {
    final g = widget.g, open = g.houseBlocked() == null;
    final here = [
      for (final p in g.peopleIn(r)) p.portrait,
      if (r == HouseRoom.salon) g.s.portrait
    ];
    return Semantics(
      button: true,
      label: '${r.label}, ${here.length} kişi',
      child: GestureDetector(
        key: ValueKey('evoda_${r.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _enter(r),
        child: SizedBox(
          width: 111 * u,
          height: _roomH * u,
          child: ClipRect(
            child: Stack(children: [
              _Frame('assets/pixel/oda_grup_${r.name}${g.houseLevel}.png',
                  w: 111, h: _roomH, row: _f % 4, rows: 4),
              for (final (i, p) in here.indexed)
                _person(u, r, p, i, here.length),
              Positioned(
                left: 3 * u,
                top: 5 * u,
                child: Container(
                  color: Px.ink,
                  padding: EdgeInsets.symmetric(horizontal: 3 * u, vertical: u),
                  child: PixelText(r.label, color: Colors.white, maxLines: 1),
                ),
              ),
              if (open && here.isNotEmpty)
                Positioned(
                    right: 4 * u,
                    top: (5 + _f ~/ 2 % 2) * u,
                    child: PixelIcon(PixelGlyph.heart, color: Px.pink[3])),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context), g = widget.g;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: EdgeInsets.all(3 * u),
        child: Semantics(
          liveRegion: true,
          child: PixelText(
              _msg ??
                  (g.houseBlocked() == null
                      ? '${g.houseName}. Bir odaya gir, evdekilerle küçük bir an yaşa. Hak harcamaz.'
                      : '${g.houseName}. Bu dönem evde vakit geçirdin.'),
              color: Colors.white),
        ),
      ),
      Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            color: Px.ink,
            padding: EdgeInsets.all(3 * u),
            child: Column(children: [
              for (var i = 0; i < HouseRoom.values.length; i += 2) ...[
                if (i > 0)
                  SizedBox(
                      width: 226 * u,
                      height: 4 * u,
                      child: ColoredBox(color: Px.pink[2])),
                Row(children: [
                  _room(u, HouseRoom.values[i]),
                  SizedBox(
                      width: 4 * u,
                      height: _roomH * u,
                      child: ColoredBox(color: Px.lilac[1])),
                  _room(u, HouseRoom.values[i + 1]),
                ]),
              ],
            ]),
          ),
        ),
      ),
      SizedBox(height: 4 * u),
      PixelText(
          g.houseLevel == 2
              ? 'Kira ajanstan. Konfor ${g.comfort}.'
              : 'Kira ajanstan. Konfor ${g.comfort}. Yıldız ${g.houseLevel == 0 ? 3 : 5} olunca daha büyüğüne taşınırsınız.',
          color: Colors.white),
      SizedBox(height: 3 * u),
      PixelButton(
          key: const ValueKey('ev_alisveris'),
          label: 'Alışveriş, araç ve taşınma',
          glyph: PixelGlyph.wallet,
          ramp: Px.gold,
          onTap: widget.onShop),
    ]);
  }
}

/// Süren sır: ipuçları ve yüzleşme.
class _SecretCard extends StatefulWidget {
  final SoloGame g;
  final void Function(String title, String text, String effects, bool good)
      onTold;
  const _SecretCard(this.g, this.onTold);
  @override
  State<_SecretCard> createState() => _SecretCardState();
}

class _SecretCardState extends State<_SecretCard> {
  bool _ask = false;
  String? _msg;

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context), g = widget.g, x = g.secret;
    final done = g.solvedSecrets;
    if (x == null && done.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: 3 * u),
      child: PixelPanel(
        ramp: Px.lilac,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (x != null) ...[
            Row(children: [
              PixelPortrait(id: g.secretFace(x) ?? 1, size: 40 * u),
              SizedBox(width: 5 * u),
              Expanded(child: PixelText('${x.who} bir şey saklıyor', scale: 2)),
            ]),
            for (final c in g.cluesOf(x)) ...[
              SizedBox(height: 3 * u),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                PixelIcon(PixelGlyph.eye, color: Px.pink[2]),
                SizedBox(width: 4 * u),
                Expanded(child: PixelText(c)),
              ]),
            ],
            SizedBox(height: 4 * u),
            if (_msg != null)
              PixelText(_msg!, color: Px.red[1])
            else if (_ask)
              const PixelText('Sence sakladığı ne? İki hakkın var.')
            else
              PixelText(
                  x.clues < 2
                      ? 'Henüz tek ipucun var. Acele etme.'
                      : x.clues < 3
                          ? 'Şimdi sorabilir ya da bir ipucu daha bekleyebilirsin.'
                          : 'Bütün ipuçları elinde. Beklersen kendiliğinden ortaya çıkar.',
                  color: Px.textSoft),
            SizedBox(height: 3 * u),
            if (!_ask)
              PixelButton(
                  key: const ValueKey('yuzles'),
                  label: 'Yüzleş',
                  glyph: PixelGlyph.chat,
                  ramp: g.confrontBlocked(x) == null ? Px.pink : Px.grey,
                  onTap: () => setState(() {
                        _msg = g.confrontBlocked(x);
                        _ask = _msg == null;
                      }))
            else ...[
              for (final k in g.theories(x)) ...[
                PixelButton(
                    key: ValueKey('tahmin_${k.key}'),
                    label: k.guess,
                    ramp: Px.blue,
                    maxLines: 2,
                    onTap: () {
                      final r = g.confront(x, k.key);
                      if (r == null) return;
                      widget.onTold(r.right ? k.badge : 'Yanlış tahmin', r.text,
                          r.effects, r.right);
                    }),
                SizedBox(height: 3 * u),
              ],
              PixelButton(
                  label: 'Şimdi değil',
                  ramp: Px.grey,
                  onTap: () => setState(() => _ask = false)),
            ],
          ],
          if (done.isNotEmpty) ...[
            if (x != null) SizedBox(height: 4 * u),
            PixelText('Çözdüğün sırlar: ${done.length}/${kSecretKinds.length}'),
            for (final d in done)
              PixelText('${secretKind(d.kind).badge}: ${d.who}',
                  color: Px.textSoft),
          ],
        ]),
      ),
    );
  }
}

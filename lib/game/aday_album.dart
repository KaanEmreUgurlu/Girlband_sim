part of '../main.dart';

// Kariyer albümü, paylaşılan özet kartı ve kayıt yerleri.

/// Bir anın piksel fotoğrafı.
class _Photo extends StatelessWidget {
  final Moment m;
  final int portrait;
  final int index;
  const _Photo(this.m, this.portrait, this.index);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context), n = m.faces.length;
    final pair = m.room.startsWith('grup_salon');
    final stage = m.room.startsWith('sahne');
    final home = m.room.startsWith('ev') ? int.tryParse(m.room[2]) : null;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        color: Colors.white,
        padding: EdgeInsets.all(4 * u),
        child: SizedBox(
          width: 228 * u,
          height: _roomH * u,
          child: ClipRect(
            child: Stack(children: [
              if (pair)
                _HouseRooms('salon', 'mutfak',
                    int.tryParse(m.room.substring(10)) ?? 0, index)
              else if (home != null)
                _HomeArt(home, const {}, frame: index)
              else
                _Frame('assets/pixel/oda_${m.room}.png',
                    w: 228, h: _roomH, row: index % 4, rows: 4),
              for (final (i, f) in m.faces.indexed)
                Positioned(
                    left: (100 - 14 * (n - 1) + i * 28) * u,
                    top: (stage ? 34 : 50) * u,
                    child: MiniSprite(
                        portrait: f == 0 ? portrait : f,
                        frame: stage
                            ? const [3, 12, 4, 11, 5][(i + index) % 5]
                            : const [0, 12, 3][(i + index) % 3])),
            ]),
          ),
        ),
      ),
    );
  }
}

class _MemoryView extends StatelessWidget {
  final List<Moment> album;
  final int portrait;
  const _MemoryView(this.album, this.portrait);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: EdgeInsets.all(3 * u),
        child: PixelText(
            album.isEmpty
                ? 'Albümün boş. Bir ajansa kabul edilince ilk fotoğraf buraya gelir.'
                : 'Büyük anlar kendiliğinden buraya eklenir. ${album.length} fotoğraf.',
            color: Colors.white),
      ),
      for (final (i, m) in album.indexed.toList().reversed) ...[
        _Photo(m, portrait, i),
        SizedBox(height: 2 * u),
        PixelText(m.title, align: TextAlign.center, color: Colors.white),
        PixelText(m.date, align: TextAlign.center, color: Px.lilac[3]),
        SizedBox(height: 7 * u),
      ],
    ]);
  }
}

/// Biten kariyerin tek sayfalık özeti; resim olarak paylaşılabilir.
class _CardArt extends StatelessWidget {
  final CareerCard c;
  const _CardArt(this.c);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    Widget stat(String n, String v) => Expanded(
          child: Column(children: [
            PixelText(v, scale: 2, align: TextAlign.center, maxLines: 1),
            PixelText(n,
                align: TextAlign.center, color: Px.textSoft, maxLines: 1),
          ]),
        );
    // Kapakta kariyerin en büyük anı durur.
    const order = ['dugun', 'tur_dunya', 'odul', 'bir', 'gise', 'debut'];
    Moment? cover;
    for (final k in order) {
      cover ??= c.album.where((m) => m.key.startsWith(k)).lastOrNull;
    }
    cover ??= c.album.lastOrNull;
    return SizedBox(
      width: 232 * u,
      child: PixelPanel(
        ramp: Px.gold,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            c.look == null
                ? PixelPortrait(id: c.portrait, size: 56 * u, mood: Mood.happy)
                : _LookPreview(c.portrait,
                    Look.parse(c.look) ?? Look.ofFace(c.portrait), 56 * u),
            SizedBox(width: 6 * u),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PixelText(c.name, scale: 2),
                    if (c.group.isNotEmpty) PixelText(c.group),
                    PixelText(c.ending, color: Px.pink[1]),
                    if (c.star > 0)
                      Row(children: [
                        for (var i = 0; i < 5; i++)
                          PixelIcon(PixelGlyph.star,
                              color: i < c.star ? Px.gold[2] : Px.paperDark),
                      ]),
                  ]),
            ),
          ]),
          if (cover != null) ...[
            SizedBox(height: 5 * u),
            _Photo(cover, c.portrait, 1),
            SizedBox(height: 2 * u),
            PixelText(cover.title, align: TextAlign.center, color: Px.textSoft),
          ],
          SizedBox(height: 5 * u),
          Row(children: [
            stat('şarkı', '${c.songs}'),
            stat('1 numara', '${c.ones}'),
            stat('ödül', '${c.awards}'),
          ]),
          SizedBox(height: 4 * u),
          PixelText(
              '${fmtMoney(c.fans)} takipçi · ${(c.turns / 24).ceil()}. yıl',
              align: TextAlign.center),
          if (c.best.isNotEmpty)
            PixelText('En iyisi: ${c.best}', align: TextAlign.center),
          if (c.motto.isNotEmpty) ...[
            SizedBox(height: 3 * u),
            PixelText('"${c.motto}"',
                align: TextAlign.center, color: Px.textSoft),
          ],
          SizedBox(height: 4 * u),
          const PixelText('GIRLBAND SIMULATOR',
              align: TextAlign.center, color: Px.textSoft),
        ]),
      ),
    );
  }
}

class _CardView extends StatefulWidget {
  final CareerCard card;
  const _CardView(this.card);
  @override
  State<_CardView> createState() => _CardViewState();
}

class _CardViewState extends State<_CardView> {
  final _shot = GlobalKey();
  bool _busy = false;
  String? _msg;

  Future<void> _share() async {
    if (_busy) return;
    _busy = true;
    try {
      final box =
          _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img =
          await box.toImage(pixelRatio: MediaQuery.devicePixelRatioOf(context));
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      await SharePlus.instance.share(ShareParams(files: [
        XFile.fromData(png!.buffer.asUint8List(), mimeType: 'image/png')
      ], fileNameOverrides: const [
        'kariyerim.png'
      ], text: '${widget.card.name}: ${widget.card.ending}'));
    } catch (_) {
      if (mounted) setState(() => _msg = 'Kart paylaşılamadı.');
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FittedBox(
          fit: BoxFit.scaleDown,
          child: RepaintBoundary(key: _shot, child: _CardArt(widget.card))),
      SizedBox(height: 3 * u),
      PixelButton(
          key: const ValueKey('kart_paylas'),
          label: _msg ?? 'Kartını paylaş',
          glyph: PixelGlyph.camera,
          onTap: _share),
    ]);
  }
}

/// Üç kayıt yeri ve biten kariyerler.
class SoloSlotsScreen extends ConsumerStatefulWidget {
  const SoloSlotsScreen({super.key});
  @override
  ConsumerState<SoloSlotsScreen> createState() => _SoloSlotsScreenState();
}

class _SoloSlotsScreenState extends ConsumerState<SoloSlotsScreen> {
  int? _sure; // silmek için ikinci dokunuş
  int? _card;
  bool _photos = false;

  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  Future<void> _go(int i) async {
    await SoloStore(_prefs, i).select();
    if (!mounted) return;
    await openSolo(context, ref, slot: i);
    if (mounted) setState(() => _sure = null);
  }

  Future<void> _delete(int i) async {
    if (_sure != i) return setState(() => _sure = i);
    await SoloStore(_prefs, i).remove();
    ref.invalidate(soloSaveProvider);
    if (mounted) setState(() => _sure = null);
  }

  void _back() {
    if (_card == null) return Navigator.of(context).pop();
    setState(() {
      _card = null;
      _photos = false;
    });
  }

  Widget _slot(double u, int i) {
    final s = SoloStore(_prefs, i).load();
    return PixelPanel(
      ramp: s == null ? Px.lilac : Px.pink,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          if (s != null) ...[
            s.look == null
                ? PixelPortrait(id: s.portrait, size: 40 * u)
                : _LookPreview(s.portrait,
                    Look.parse(s.look) ?? Look.ofFace(s.portrait), 40 * u),
            SizedBox(width: 5 * u),
          ],
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PixelText(s?.name ?? '${i + 1}. yer boş', scale: 2),
                  PixelText(
                      s == null
                          ? 'Yeni bir hikâye başlat.'
                          : '${switch (s.phase) {
                              SoloPhase.hazirlik => 'Hazırlık',
                              SoloPhase.stajyer => 'Stajyer',
                              _ => s.path == SoloPath.solo
                                  ? 'Solo sanatçı'
                                  : s.group,
                            }} · ${SoloGame(s).dateLabel}\n${fmtMoney(s.fans)} takipçi · ${s.level.label}',
                      color: Px.textSoft),
                ]),
          ),
        ]),
        SizedBox(height: 4 * u),
        Row(children: [
          Expanded(
              child: PixelButton(
                  key: ValueKey('yer_$i'),
                  label: s == null ? 'Başlat' : 'Devam et',
                  glyph: PixelGlyph.play,
                  ramp: s == null ? Px.gold : Px.pink,
                  onTap: () => _go(i))),
          if (s != null) ...[
            SizedBox(width: 3 * u),
            Expanded(
                child: PixelButton(
                    key: ValueKey('sil_$i'),
                    label: _sure == i ? 'Emin misin? Sil' : 'Sil',
                    glyph: PixelGlyph.trash,
                    ramp: _sure == i ? Px.red : Px.grey,
                    onTap: () => _delete(i))),
          ],
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final cards = SoloStore(_prefs).cards();
    final open = _card == null ? null : cards[_card!];
    return PopScope(
      canPop: _card == null,
      onPopInvokedWithResult: (did, _) {
        if (!did) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: EdgeInsets.fromLTRB(4 * u, 3 * u, 4 * u, 2 * u),
              child: PixelPanel(
                ramp: Px.gold,
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                child: Row(children: [
                  _BarButton(
                      glyph: PixelGlyph.back, label: 'Geri', onTap: _back),
                  SizedBox(width: 4 * u),
                  Expanded(
                      child: PixelText(open?.name ?? 'Kayıtlar ve kartlar',
                          maxLines: 1)),
                ]),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                key: ValueKey('$_card$_photos'),
                padding: EdgeInsets.all(4 * u),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 260 * u),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: open != null
                            ? [
                                if (_photos)
                                  _MemoryView(open.album, open.portrait)
                                else
                                  _CardView(open),
                                SizedBox(height: 3 * u),
                                PixelButton(
                                    key: const ValueKey('kart_album'),
                                    label: _photos
                                        ? 'Karta dön'
                                        : 'Fotoğraflar (${open.album.length})',
                                    ramp: Px.lilac,
                                    onTap: () =>
                                        setState(() => _photos = !_photos)),
                              ]
                            : [
                                if (ref.watch(jurySaveProvider) case final jury?) ...[
                  PixelButton(
                      label: 'Jüri: ${jury.name}, ${jury.season}. sezon',
                      glyph: PixelGlyph.star,
                      ramp: Px.lilac,
                      onTap: () => openJury(context, ref)),
                  SizedBox(height: 4 * u),
                ],
                for (var i = 0; i < SoloStore.slots; i++) ...[
                                  _slot(u, i),
                                  SizedBox(height: 4 * u),
                                ],
                                if (cards.isNotEmpty)
                                  Padding(
                                    padding: EdgeInsets.all(3 * u),
                                    child: PixelText('Biten kariyerler',
                                        scale: 2, color: Px.pink[3]),
                                  ),
                                for (final (i, c) in cards.indexed) ...[
                                  PixelButton(
                                      key: ValueKey('kart_$i'),
                                      label:
                                          '${c.name}: ${c.ending}\n${c.awards} ödül · ${fmtMoney(c.fans)} takipçi',
                                      glyph: PixelGlyph.trophy,
                                      ramp: Px.gold,
                                      maxLines: 3,
                                      onTap: () => setState(() => _card = i)),
                                  SizedBox(height: 3 * u),
                                ],
                              ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

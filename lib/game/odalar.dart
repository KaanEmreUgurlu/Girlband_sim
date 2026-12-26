part of '../main.dart';

// Odaların iç ekranları.

/// Başlık çubuğu + içerik; bütün oda ekranlarının çerçevesi.
class _RoomFrame extends ConsumerWidget {
  final String title;
  final PixelGlyph glyph;
  final Widget child;
  const _RoomFrame(
      {required this.title, required this.glyph, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = pixelUnit(context);
    final wallet = ref.watch(walletProvider).value ?? 0;
    // Kariyer içerideyken biterse (grup dağıldı) ana ekrana dön.
    ref.listen(activeCareerProvider, (_, next) {
      if (next.hasValue && next.value == null) {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    });
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(4 * u, 3 * u, 4 * u, 0),
            child: PixelPanel(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
              child: Row(children: [
                _BarButton(
                    glyph: PixelGlyph.back,
                    label: 'Geri',
                    onTap: () => Navigator.of(context).pop()),
                SizedBox(width: 3 * u),
                PixelIcon(glyph, color: Px.lilac[1]),
                SizedBox(width: 5 * u),
                Expanded(child: PixelText(title, maxLines: 1)),
                PixelIcon(PixelGlyph.coin, color: Px.gold[1]),
                SizedBox(width: 3 * u),
                PixelText('${fmtMoney(wallet)}₺'),
                SizedBox(width: 3 * u),
              ]),
            ),
          ),
          Expanded(child: child),
        ]),
      ),
    );
  }
}

/// Oda içi bölümler.
class _PixelTabs extends StatefulWidget {
  final List<(String, Widget)> tabs;
  final int initial;
  const _PixelTabs({required this.tabs}) : initial = 0;
  @override
  State<_PixelTabs> createState() => _PixelTabsState();
}

class _PixelTabsState extends State<_PixelTabs> {
  late int _i = widget.initial;
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final i = math.min(_i, widget.tabs.length - 1);
    return Column(children: [
      Padding(
        padding: EdgeInsets.fromLTRB(4 * u, 4 * u, 4 * u, 2 * u),
        child: Row(children: [
          for (final (k, t) in widget.tabs.indexed) ...[
            if (k > 0) SizedBox(width: 3 * u),
            Expanded(
              child: Semantics(
                button: true,
                selected: k == i,
                child: InkWell(
                  onTap: () {
                    GameFeedback.tap();
                    setState(() => _i = k);
                  },
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    padding: EdgeInsets.symmetric(horizontal: 2 * u),
                    decoration: ShapeDecoration(
                        color: k == i ? Px.pink[2] : AppColors.surface,
                        shape: PixelBorder(
                            bevel: k == i,
                            side: BorderSide(
                                color: k == i ? Px.ink : AppColors.border))),
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: PixelText(t.$1, color: Colors.white)),
                  ),
                ),
              ),
            ),
          ],
        ]),
      ),
      Expanded(child: KeyedSubtree(key: ValueKey(i), child: widget.tabs[i].$2)),
    ]);
  }
}

class RoomScreen extends ConsumerWidget {
  final Room room;
  const RoomScreen(this.room, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phase = ref.watch(activeCareerProvider).value?.phase;
    final dashAsync = ref.watch(groupDashboardProvider);
    final group = dashAsync.value?.group;
    final Widget body;
    if (phase == null || !dashAsync.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final count = ref.watch(myInventoryProvider).value?.length ?? 0;
      body = switch (room) {
        Room.sahne => phase == 'recruiting'
            ? const _RecruitView()
            : group != null
                ? const _StageView()
                : count > kElimTarget
                    ? _lockedByGroup(
                        'Elemeler Prova Odası\'nda sürüyor.\n$kElimTarget kişi kalınca grubu burada kuracaksın.')
                    : const _FormationView(),
        Room.prova => phase == 'elimination' && group == null
            ? const _PixelTabs(tabs: [
                ('Eleme', _EliminationView()),
                ('Koçlar', _CoachesTab())
              ])
            : const _CoachesTab(),
        Room.studyo => const _SongsTab(),
        Room.yatakhane =>
          group == null ? const _CompanyTab() : const _GroupTab(),
        Room.kafe => group == null
            ? _lockedByGroup('Kafe, grup debüt yapınca açılır.')
            : _CafeView(group: group),
        Room.ofis => _OfficeView(group: group),
      };
    }
    return _RoomFrame(title: room.label, glyph: room.glyph, child: body);
  }
}

/// Debüt sonrası sahne: konser, tur ve ödüller.
class _StageView extends ConsumerWidget {
  const _StageView();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members =
        ref.watch(groupDashboardProvider).value?.members ?? const [];
    final u = pixelUnit(context);
    return ListView(padding: EdgeInsets.all(6 * u), children: [
      Center(
        child: SizedBox(
          width: 228 * u,
          height: _roomH * u,
          child: Stack(children: [
            const _Frame('assets/pixel/oda_sahne.png',
                w: 228, h: _roomH, rows: 4),
            for (final (i, m) in members.take(6).indexed)
              Positioned(
                  left: (38 + i * 25) * u,
                  top: 34 * u,
                  child: MiniSprite(
                      portrait: portraitId(m.char.imagePath),
                      frame: i.isEven ? 6 : 3)),
          ]),
        ),
      ),
      SizedBox(height: 5 * u),
      const _ConcertCard(),
      SizedBox(height: 5 * u),
      PixelButton(
          label: 'Başarımlar ve ödüller',
          glyph: PixelGlyph.trophy,
          ramp: Px.gold,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => const AchievementsAwardsScreen()))),
    ]);
  }
}

class _OfficeView extends ConsumerWidget {
  final Group? group;
  const _OfficeView({required this.group});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = group;
    final money = ListView(padding: const EdgeInsets.all(12), children: [
      const _SalaryPanel(),
      const SizedBox(height: 8),
      PixelButton(
          label: 'Tüm para hareketleri',
          glyph: PixelGlyph.wallet,
          ramp: Px.blue,
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FinanceHistoryScreen()))),
    ]);
    if (g == null) {
      return _PixelTabs(tabs: [
        ('Para', money),
        ('Rakipler', const _RivalsView(group: null))
      ]);
    }
    return _PixelTabs(tabs: [
      ('Kararlar', const _DecisionsView()),
      ('İşler', _DealsView(group: g)),
      ('Para', money),
      ('Rakipler', _RivalsView(group: g)),
    ]);
  }
}

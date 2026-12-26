part of '../main.dart';

// Tek "Kariyer" menüsü: mod seçimi ve menajer kayıt yerleri.

const _lastModeKey = 'lastMode';

/// Menajer kariyerindeki her şeyi yeniden okutur (kariyer değişince).
Future<void> _reloadCareer(WidgetRef ref) async {
  ref.invalidate(activeCareerProvider);
  await ref.read(activeCareerProvider.future);
  ref.invalidate(traineeCampProvider);
  ref.invalidate(myInventoryProvider);
  ref.invalidate(walletProvider);
  ref.invalidate(coachPoolProvider);
  ref.invalidate(groupDashboardProvider);
  ref.invalidate(hasActiveGroupProvider);
  ref.invalidate(careerHistoryProvider);
  ref.read(lastTipAbsWeekProvider.notifier).state = -99;
}

void enterManager(WidgetRef ref) {
  ref.read(sharedPrefsProvider).setString(_lastModeKey, 'menajer');
  ref.read(inGameProvider.notifier).state = true;
}

class CareerModeScreen extends StatelessWidget {
  const CareerModeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    void open(Widget screen) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    Widget mode(String key, String title, String text, PixelGlyph glyph,
            List<Color> ramp, Widget screen) =>
        Padding(
          padding: EdgeInsets.only(bottom: 6 * u),
          child: PixelPanel(
            ramp: ramp,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PixelText(text, color: Px.textSoft),
                  SizedBox(height: 4 * u),
                  PixelButton(
                      key: ValueKey(key),
                      label: title,
                      glyph: glyph,
                      ramp: ramp,
                      onTap: () => open(screen)),
                ]),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Kariyer')),
      body: SafeArea(
        child: ListView(padding: EdgeInsets.all(8 * u), children: [
          mode(
              'mod_menajer',
              'Menajer Kariyeri',
              'Ajansını kur, grubunu yönet.',
              PixelGlyph.star,
              Px.blue,
              const ManagerSlotsScreen()),
          mode(
              'mod_idol',
              'İdol Kariyeri',
              'Sahneye sen çık: seçmelerden yıldızlığa.',
              PixelGlyph.mic,
              Px.gold,
              const SoloSlotsScreen()),
        ]),
      ),
    );
  }
}

class ManagerSlotsScreen extends ConsumerStatefulWidget {
  const ManagerSlotsScreen({super.key});
  @override
  ConsumerState<ManagerSlotsScreen> createState() => _ManagerSlotsState();
}

class _ManagerSlotsState extends ConsumerState<ManagerSlotsScreen> {
  List<PlayerCareer?>? _slots;
  int? _sure; // silmek için ikinci dokunuş
  bool _busy = false;

  CareerSlots get _store => CareerSlots(
      ref.read(databaseProvider), ref.read(sharedPrefsProvider));

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final s = await _store.load();
    if (mounted) setState(() => _slots = s);
  }

  // Çift dokunuş iki kariyer açmasın.
  Future<void> _once(Future<void> Function() f) async {
    if (_busy) return;
    _busy = true;
    try {
      await f();
    } finally {
      _busy = false;
    }
  }

  Future<void> _go(int i) => _once(() async {
        final nav = Navigator.of(context);
        if (_slots![i] == null) {
          if (!await newCareerFlow(context, ref, slot: i)) return;
        } else {
          await _store.select(i);
          await _reloadCareer(ref);
          enterManager(ref);
        }
        nav.popUntil((r) => r.isFirst);
      });

  Future<void> _delete(int i) async {
    if (_sure != i) return setState(() => _sure = i);
    await _once(() async {
      await _store.remove(i);
      await _reloadCareer(ref);
      _sure = null;
      await _refresh();
    });
  }

  Widget _slot(double u, int i) {
    final c = _slots![i];
    return PixelPanel(
      ramp: c == null ? Px.lilac : Px.pink,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PixelText(c?.agencyName ?? '${i + 1}. yer boş', scale: 2),
        PixelText(
            c == null
                ? 'Yeni bir ajans kur.'
                : '${c.currentYear}. yıl ${c.currentMonth}. ay',
            color: Px.textSoft),
        SizedBox(height: 4 * u),
        Row(children: [
          Expanded(
              child: PixelButton(
                  key: ValueKey('ajans_$i'),
                  label: c == null ? 'Başlat' : 'Devam et',
                  glyph: PixelGlyph.play,
                  ramp: c == null ? Px.gold : Px.pink,
                  onTap: () => _go(i))),
          if (c != null) ...[
            SizedBox(width: 3 * u),
            Expanded(
                child: PixelButton(
                    key: ValueKey('ajans_sil_$i'),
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
    return Scaffold(
      appBar: AppBar(title: const Text('Menajer Kariyeri')),
      body: SafeArea(
        child: _slots == null
            ? const SizedBox()
            : ListView(padding: EdgeInsets.all(8 * u), children: [
                for (var i = 0; i < CareerSlots.count; i++) ...[
                  _slot(u, i),
                  SizedBox(height: 4 * u),
                ],
                const PixelText(
                    'Silinen kariyer Kariyer Geçmişi\'ne kaydedilir.',
                    color: Colors.white),
              ]),
      ),
    );
  }
}

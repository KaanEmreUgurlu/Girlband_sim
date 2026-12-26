part of '../main.dart';

// Haftalık program: üyeleri odalara gönderme.

final programProvider =
    FutureProvider.autoDispose<Map<int, Activity>>((ref) async {
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return const {};
  return ProgramManager(ref.watch(databaseProvider)).plan(career.id);
});

final studioPointsProvider = FutureProvider.autoDispose<int>((ref) async {
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return 0;
  return ProgramManager(ref.watch(databaseProvider)).studioPoints(career.id);
});

final perksProvider =
    FutureProvider.autoDispose<Map<int, Set<Perk>>>((ref) async {
  final dash = ref.watch(groupDashboardProvider).value;
  if (dash == null) return const {};
  return PerkBook(ref.watch(databaseProvider))
      .forIdols(dash.members.map((m) => m.idol.id));
});

const Map<Activity, (PixelGlyph, List<Color>)> kActivityLook = {
  Activity.practice: (PixelGlyph.dance, Px.pink),
  Activity.studio: (PixelGlyph.note, Px.lilac),
  Activity.rest: (PixelGlyph.bed, Px.blue),
  Activity.fan: (PixelGlyph.heart, Px.pink),
  Activity.tv: (PixelGlyph.tv, Px.gold),
};

/// Beş etkinlik düğmesi; seçili olan renkli.
class ActivityPicker extends ConsumerWidget {
  final List<int> idolIds;
  final Activity? current;
  const ActivityPicker({super.key, required this.idolIds, this.current});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = pixelUnit(context);
    return Row(children: [
      for (final a in Activity.values) ...[
        if (a.index > 0) SizedBox(width: 3 * u),
        Expanded(
          child: Semantics(
            button: true,
            selected: a == current,
            label: a.label,
            excludeSemantics: true,
            child: InkWell(
              onTap: () async {
                GameFeedback.tap();
                final career = ref.read(activeCareerProvider).value;
                if (career == null) return;
                await ProgramManager(ref.read(databaseProvider))
                    .assign(career.id, idolIds, a);
                ref.invalidate(programProvider);
              },
              child: Container(
                height: math.max(48, 30 * u),
                decoration: ShapeDecoration(
                    color: a == current ? kActivityLook[a]!.$2[2] : Px.paperDim,
                    shape: PixelBorder(
                        side: BorderSide(
                            color: a == current ? Px.ink : Px.paperDark))),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PixelIcon(kActivityLook[a]!.$1,
                          color: a == current ? Colors.white : Px.lilac[1]),
                      FittedBox(
                          fit: BoxFit.scaleDown,
                          child: PixelText(_short(a),
                              maxLines: 1,
                              color: a == current ? Colors.white : Px.ink)),
                    ]),
              ),
            ),
          ),
        ),
      ],
    ]);
  }

  static String _short(Activity a) => switch (a) {
        Activity.practice => 'Prova',
        Activity.studio => 'Stüdyo',
        Activity.rest => 'Dinlen',
        Activity.fan => 'Fanlar',
        Activity.tv => 'TV',
      };
}

class ProgramScreen extends ConsumerWidget {
  const ProgramScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = pixelUnit(context);
    final dash = ref.watch(groupDashboardProvider).value;
    final plan = ref.watch(programProvider).value ?? const {};
    final points = ref.watch(studioPointsProvider).value ?? 0;
    final career = ref.watch(activeCareerProvider).value;
    Future<void> run(Future<void> Function(ProgramManager) f) async {
      await f(ProgramManager(ref.read(databaseProvider)));
      ref.invalidate(programProvider);
    }

    return _RoomFrame(
      title: 'Haftalık Program',
      glyph: PixelGlyph.calendar,
      child: dash == null || career == null
          ? _lockedByGroup('Program, grup debüt yapınca açılır.')
          : ListView(padding: EdgeInsets.all(6 * u), children: [
              Row(children: [
                Expanded(
                    child: PixelButton(
                        label: 'Hepsi provaya',
                        glyph: PixelGlyph.dance,
                        onTap: () => run((p) => p.assign(
                            career.id,
                            dash.members.map((m) => m.idol.id),
                            Activity.practice)))),
                SizedBox(width: 4 * u),
                Expanded(
                    child: PixelButton(
                        label: 'Yorgunlar dinlensin',
                        glyph: PixelGlyph.bed,
                        ramp: Px.blue,
                        onTap: () => run((p) async {
                              final n = await p.restTired(career.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context)
                                  ..clearSnackBars()
                                  ..showSnackBar(SnackBar(
                                      content: Text(n == 0
                                          ? 'Çok yorgun üye yok.'
                                          : '$n üye dinlenecek.')));
                              }
                            }))),
              ]),
              SizedBox(height: 5 * u),
              for (final m in dash.members) ...[
                PixelPanel(
                  padding: const EdgeInsets.all(3),
                  child: Column(children: [
                    Row(children: [
                      CharacterAvatar(
                          imagePath: m.char.imagePath,
                          initial: m.char.name,
                          ringWidth: u,
                          size: 34 * u,
                          mood: moodOf(m.idol.mood, m.idol.fatigue)),
                      SizedBox(width: 5 * u),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              PixelText(
                                  '${m.char.name} · ${positionTr(m.position)}',
                                  maxLines: 1),
                              SizedBox(height: 2 * u),
                              _MiniBar(
                                  'Enerji', 100 - m.idol.fatigue, Px.blue[2]),
                            ]),
                      ),
                    ]),
                    SizedBox(height: 3 * u),
                    ActivityPicker(
                        idolIds: [m.idol.id],
                        current: plan[m.idol.id] ?? Activity.practice),
                  ]),
                ),
                SizedBox(height: 4 * u),
              ],
              PixelPanel(
                ramp: Px.lilac,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final a in Activity.values)
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 2 * u),
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                PixelIcon(kActivityLook[a]!.$1,
                                    color: Px.pink[2]),
                                SizedBox(width: 5 * u),
                                Expanded(
                                    child: PixelText('${a.label}: ${a.hint}')),
                              ]),
                        ),
                      SizedBox(height: 3 * u),
                      PixelText(
                          'Sıradaki şarkı için stüdyo puanı: $points/${ProgramManager.maxStudioPoints}',
                          color: Px.textSoft),
                    ]),
              ),
            ]),
    );
  }
}

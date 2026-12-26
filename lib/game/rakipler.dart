part of '../main.dart';

typedef RivalRow = ({RivalGroup group, RivalDef def, int pop, RivalSong? song});

final rivalsProvider = FutureProvider.autoDispose<List<RivalRow>>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return const [];
  final rm = RivalManager(db);
  await rm.ensure(career.id, absWeekOf(career));
  return [
    for (final g in await rm.all(career.id))
      (
        group: g,
        def: RivalManager.defOf(g.rivalKey),
        pop: await rm.popularityOf(g.rivalKey, absMonthOf(career)),
        song: await rm.latest(career.id, g.rivalKey)
      )
  ];
});

const Map<String, List<Color>> _rivalRamps = {
  'manifesto': Px.red,
  'neon_kugu': Px.blue,
  'gece_sefasi': Px.lilac,
  'kozmik': Px.gold,
};

/// Ofis > Rakipler: erişim sırası, son şarkı ve aranızdaki gerginlik.
class _RivalsView extends ConsumerWidget {
  final Group? group;
  const _RivalsView({required this.group});

  static String mood(int heat) => heat >= 60
      ? 'Düşmanca'
      : heat >= 30
          ? 'Gergin'
          : heat > 0
              ? 'Mesafeli'
              : 'Dostça';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = pixelUnit(context);
    final rows = [...ref.watch(rivalsProvider).value ?? const <RivalRow>[]]
      ..sort((a, b) => b.pop.compareTo(a.pop));
    final ours = group?.totalPopularity ?? 0;
    final top = math.max(ours, rows.isEmpty ? 1 : rows.first.pop);
    final rank = 1 + rows.where((r) => r.pop > ours).length;
    return ListView(padding: EdgeInsets.all(6 * u), children: [
      if (group != null)
        PixelPanel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            PixelText('${group!.groupName}: $rank. sıradasın'),
            SizedBox(height: 3 * u),
            GameBar(value: ours / top, color: Px.pink[2], height: 9 * u),
            PixelText('Erişim ${fmtCount(ours)}', color: Px.textSoft),
          ]),
        ),
      for (final r in rows) ...[
        SizedBox(height: 4 * u),
        PixelPanel(
          ramp: _rivalRamps[r.def.key] ?? Px.lilac,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              PixelIcon(PixelGlyph.sword, color: _rivalRamps[r.def.key]![1]),
              SizedBox(width: 4 * u),
              Expanded(child: PixelText(r.def.name, maxLines: 1)),
              PixelText(r.def.style, color: Px.textSoft),
            ]),
            SizedBox(height: 3 * u),
            GameBar(
                value: r.pop / top,
                color: _rivalRamps[r.def.key]![2],
                height: 9 * u),
            PixelText('Erişim ${fmtCount(r.pop)}', color: Px.textSoft),
            if (r.song != null)
              PixelText(r.song!.position == null
                  ? 'Son şarkı: ${r.song!.title} (listeden düştü)'
                  : 'Son şarkı: ${r.song!.title}, #${r.song!.position}'),
            SizedBox(height: 3 * u),
            Row(children: [
              Expanded(
                  child: PixelText('Aranız: ${mood(r.group.heat)}',
                      color: r.group.heat >= 30 ? Px.red[2] : Px.textSoft)),
              PixelButton(
                label: 'Çiçek ${RivalManager.flowerCost}₺',
                glyph: PixelGlyph.flower,
                ramp: Px.lilac,
                expand: false,
                maxLines: 1,
                onTap: r.group.heat == 0
                    ? null
                    : () async {
                        final res =
                            await RivalManager(ref.read(databaseProvider))
                                .sendFlowers(r.group.careerId, r.def.key);
                        ref.invalidate(rivalsProvider);
                        ref.invalidate(walletProvider);
                        ref.invalidate(transactionsProvider);
                        if (context.mounted) {
                          showActionResult(context, res.message,
                              success: res.ok);
                        }
                      },
              ),
            ]),
          ]),
        ),
      ],
      SizedBox(height: 4 * u),
      const Text(
          'Gergin rakipler sadakati düşük üyelerine teklif götürür. Aynı ay şarkı çıkarırsanız ikiniz de listede sıra kaybedersiniz.',
          style: TextStyle(color: AppColors.onBgSoft)),
    ]);
  }
}

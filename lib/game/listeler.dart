part of '../main.dart';

// ── Diskografi listesi ────────────────────────────────────────────────────────
class _DiscoView extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songsAsync = ref.watch(songsProvider);
    return songsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Hata: $e')),
      data: (songs) {
        if (songs.isEmpty) {
          return const Center(
              child: Text('Henüz şarkı çıkarılmadı.',
                  style: TextStyle(color: AppColors.onBgSoft)));
        }
        return ListView.builder(
          itemCount: songs.length,
          itemBuilder: (context, i) {
            final s = songs[i];
            final pos = s.currentChartPosition;
            final offChart = pos == null;
            final quality = s.qualityScore ?? 0;
            final streams = s.totalStreams;
            // Şarkıya özel "albüm kapağı" gradyanı (id'den deterministik)
            const coverGrads = [
              [Color(0xFFE5447F), Color(0xFF7E2A9C)],
              [Color(0xFF6D5BD0), Color(0xFF21B5C4)],
              [Color(0xFFF2B544), Color(0xFFE5447F)],
              [Color(0xFF7C1F46), Color(0xFF6D5BD0)],
              [Color(0xFF21B5C4), Color(0xFF7E2A9C)],
              [Color(0xFF8C2470), Color(0xFFF2B544)],
            ];
            final cg = coverGrads[s.id % coverGrads.length];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: ListTile(
                leading: SizedBox(
                  width: 48,
                  height: 48,
                  child: Stack(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: offChart
                                  ? [AppColors.surfaceHigh, AppColors.border]
                                  : cg),
                          borderRadius: BorderRadius.circular(AppColors.radius),
                          boxShadow: [
                            BoxShadow(
                                color:
                                    (offChart ? AppColors.textTertiary : cg[0])
                                        .withAlpha(70),
                                blurRadius: 0,
                                offset: const Offset(0, 3)),
                          ],
                        ),
                        child: Icon(Icons.music_note,
                            color: offChart
                                ? AppColors.textTertiary
                                : Colors.white,
                            size: 24),
                      ),
                      if (!offChart)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              gradient: AppColors.goldGradient,
                              borderRadius:
                                  BorderRadius.circular(AppColors.radius),
                              border:
                                  Border.all(color: Colors.white, width: 1.5),
                            ),
                            child: Text('#$pos',
                                style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.inkAlways)),
                          ),
                        ),
                    ],
                  ),
                ),
                title: Text(s.title,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  '${s.genre ?? "—"}  •  Kalite: $quality'
                  '  •  ${_fmtStreams(streams)} stream'
                  '${offChart ? "  •  Grafik dışı" : ""}',
                ),
                trailing: Text(monthYearLabel(s.releaseMonth),
                    style: const TextStyle(
                        color: AppColors.textTertiary, fontSize: 12)),
              ),
            );
          },
        );
      },
    );
  }

  String _fmtStreams(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}K';
    return '$n';
  }
}

// ── Haftalık grafik listesi ───────────────────────────────────────────────────
class _ChartView extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chartAsync = ref.watch(chartProvider);
    return chartAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Hata: $e')),
      data: (entries) {
        if (entries.isEmpty) {
          return const Center(
              child: Text('Grafik verisi yok.',
                  style: TextStyle(color: AppColors.onBgSoft)));
        }
        return Column(
          children: [
            // Renk açıklaması
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              child: Row(
                children: [
                  _legend(AppColors.secondary, 'Senin grubun'),
                  const SizedBox(width: 12),
                  _legend(AppColors.accentBlue, 'Manifesto'),
                  const SizedBox(width: 12),
                  _legend(AppColors.surfaceHigh, 'Diğer'),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: entries.length,
                itemBuilder: (context, i) {
                  final e = entries[i];
                  Color bg;
                  Color rankColor;
                  if (e.isOurs) {
                    bg = AppColors.secondary.withAlpha(60);
                    rankColor = AppColors.secondary;
                  } else if (e.isRival) {
                    bg = AppColors.accentBlue.withAlpha(60);
                    rankColor = AppColors.accentBlue;
                  } else {
                    bg = AppColors.surface;
                    rankColor = AppColors.textTertiary;
                  }

                  // Top-3 madalya renkleri (altın/gümüş/bronz)
                  Gradient? medal;
                  if (e.rank == 1) {
                    medal = AppColors.goldGradient;
                  } else if (e.rank == 2) {
                    medal = const LinearGradient(colors: [
                      Color(0xFFCFD8DC),
                      Color(0xFF90A4AE),
                    ]);
                  } else if (e.rank == 3) {
                    medal = const LinearGradient(colors: [
                      Color(0xFFD7995B),
                      Color(0xFFA76A3A),
                    ]);
                  }

                  return Container(
                    color: bg,
                    child: ListTile(
                      dense: true,
                      leading: SizedBox(
                        width: 36,
                        child: medal != null
                            ? Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: medal,
                                  shape: BoxShape.circle,
                                  boxShadow: const [
                                    BoxShadow(
                                        color: Colors.black26,
                                        blurRadius: 0,
                                        offset: Offset(0, 2)),
                                  ],
                                ),
                                child: Text('${e.rank}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15,
                                        color: Colors.white)),
                              )
                            : Text(
                                '#${e.rank}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: rankColor,
                                ),
                              ),
                      ),
                      title: Text(e.title,
                          style: TextStyle(
                              fontWeight: e.isOurs || e.isRival
                                  ? FontWeight.bold
                                  : FontWeight.normal)),
                      subtitle: Text(e.groupName,
                          style: TextStyle(fontSize: 12, color: rankColor)),
                      trailing: Text(
                        _fmtStreams(e.approxStreams),
                        style: TextStyle(
                            fontSize: 12,
                            color: rankColor,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AppColors.radius))),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppColors.onBgSoft)),
      ],
    );
  }

  String _fmtStreams(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}K';
    return '$n';
  }
}

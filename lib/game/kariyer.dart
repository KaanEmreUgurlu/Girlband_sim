part of '../main.dart';

// ════════════════════════════════════════════════════════════════════════════
//  KARİYER GEÇMİŞİ
// ════════════════════════════════════════════════════════════════════════════
class CareerHistoryScreen extends ConsumerWidget {
  const CareerHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final histAsync = ref.watch(careerHistoryProvider);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bordo,
        flexibleSpace: const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.headerGradient)),
        title: const Text('Kariyer Geçmişi'),
      ),
      body: histAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Hata: $e')),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                    'Henüz tamamlanmış kariyer yok.\nBir kariyer bitince burada görünür.',
                    textAlign: TextAlign.center),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final h = list[i];
              final awards = h.awardsWon;
              return Card(
                child: ListTile(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => CareerDetailScreen(history: h))),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  leading: CircleAvatar(
                    backgroundColor: AppColors.surfaceHigh,
                    child: Text('#${h.careerNumber}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(h.groupName ?? 'Grupsuz kariyer',
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      if (awards > 0) ...[
                        const SizedBox(width: 6),
                        Text('🏆×$awards',
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.gold)),
                      ],
                    ],
                  ),
                  subtitle: Text('${h.agencyName ?? "—"}\n'
                      'Skor: ${h.finalScore ?? 0}  •  Erişim: ${fmtCount(h.finalPopularity ?? 0)}  •  '
                      '${h.monthsPlayed ?? 0} ay'
                      '${h.peakChartPosition != null ? "  •  Zirve #${h.peakChartPosition}" : ""}'),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// Kariyer detayı: o kariyere ait grup/üye/şarkı istatistikleri
final careerDetailProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, int>((ref, careerId) async {
  final db = ref.watch(databaseProvider);
  final group = await (db.select(db.groups)
        ..where((t) => t.careerId.equals(careerId))
        ..orderBy([(t) => drift.OrderingTerm.desc(t.id)])
        ..limit(1))
      .getSingleOrNull();
  if (group == null) {
    return {'members': <Map<String, dynamic>>[], 'songs': 0};
  }
  // Üyeler (gruba katılmış herkes — ayrılanlar dahil), katılım sırasına göre
  final memberRows = await (db.select(db.groupMembers).join([
    drift.innerJoin(
        db.playerIdols, db.playerIdols.id.equalsExp(db.groupMembers.idolId)),
    drift.innerJoin(db.generatedCharacters,
        db.generatedCharacters.id.equalsExp(db.playerIdols.characterId)),
  ])
        ..where(db.groupMembers.groupId.equals(group.id)))
      .get();
  // Yedeğe alınıp dönen üyenin birden çok kaydı olur → son kaydı say
  final latest = {
    for (final r in memberRows) r.readTable(db.playerIdols).id: r
  };
  final members = latest.values
      .map((r) => {
            'name': r.readTable(db.generatedCharacters).name,
            'image': r.readTable(db.generatedCharacters).imagePath,
            'rarity': r.readTable(db.generatedCharacters).rarity,
            'left': r.readTable(db.groupMembers).leaveMonth != null,
          })
      .toList();

  final songs = await (db.select(db.songs)
        ..where((t) => t.groupId.equals(group.id)))
      .get();
  final hitSongs = songs.where((s) => (s.peakChartPosition ?? 99) <= 10).length;
  final number1 = songs.where((s) => (s.peakChartPosition ?? 99) <= 1).length;
  final albums = await (db.select(db.albums)
        ..where((t) => t.groupId.equals(group.id)))
      .get();
  final achievements = await AchievementManager(db).getForCareer(careerId);

  return {
    'group': group,
    'members': members,
    'totalSongs': songs.length,
    'hitSongs': hitSongs,
    'number1': number1,
    'albums': albums.length,
    'achievements': achievements.map((a) => a.title).toList(),
  };
});

// Kariyer detay ekranı (geçmişten bir karta tıklayınca)
class CareerDetailScreen extends ConsumerWidget {
  final CareerHistory history;
  const CareerDetailScreen({super.key, required this.history});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(careerDetailProvider(history.careerId));
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bordo,
        flexibleSpace: const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.headerGradient)),
        title: Text(history.groupName ?? 'Kariyer #${history.careerNumber}'),
      ),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Hata: $e')),
        data: (d) {
          final members = (d['members'] as List).cast<Map<String, dynamic>>();
          final achievements =
              (d['achievements'] as List?)?.cast<String>() ?? [];
          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              // Özet kartı
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.workspace_premium,
                              color: AppColors.gold, size: 30),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(history.groupName ?? 'Grupsuz',
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text('Ajans: ${history.agencyName ?? "—"}',
                          style:
                              const TextStyle(color: AppColors.textSecondary)),
                      const Divider(height: 18),
                      Wrap(
                        spacing: 16,
                        runSpacing: 10,
                        children: [
                          _stat('Final Skor', '${history.finalScore ?? 0}'),
                          _stat('🏆 Ödül', '${history.awardsWon}'),
                          _stat('Süre', '${history.monthsPlayed ?? 0} ay'),
                          _stat(
                              'Erişim', fmtCount(history.finalPopularity ?? 0)),
                          if (history.peakChartPosition != null)
                            _stat('Zirve', '#${history.peakChartPosition}'),
                          _stat('Toplam Şarkı', '${d['totalSongs'] ?? 0}'),
                          _stat('Hit (Top 10)', '${d['hitSongs'] ?? 0}'),
                          _stat('#1 Şarkı', '${d['number1'] ?? 0}'),
                          _stat('Albüm', '${d['albums'] ?? 0}'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('Grup Üyeleri (${members.length})',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...members.map((m) => Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      leading: CharacterAvatar(
                        imagePath: m['image'] as String?,
                        initial: m['name'] as String,
                        size: 42,
                        ringGradient:
                            AppTheme.rarityGradient(m['rarity'] as String),
                        tint: AppTheme.rarityColor(m['rarity'] as String)
                            .withAlpha(38),
                      ),
                      title: Text(m['name'] as String,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Align(
                          alignment: Alignment.centerLeft,
                          child: RarityBadge(rarity: m['rarity'] as String)),
                      trailing: (m['left'] as bool)
                          ? const Text('ayrıldı',
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.danger))
                          : const Text('kadroda',
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.success)),
                    ),
                  )),
              if (achievements.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Başarımlar (${achievements.length})',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: achievements
                      .map((t) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withAlpha(28),
                              borderRadius:
                                  BorderRadius.circular(AppColors.radius),
                              border: Border.all(color: AppColors.primary),
                            ),
                            child: Text(t,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary)),
                          ))
                      .toList(),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value,
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppColors.primary)),
        Text(label,
            style:
                const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}

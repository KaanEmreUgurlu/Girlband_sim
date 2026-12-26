part of '../main.dart';

// ════════════════════════════════════════════════════════════════════════════
//  KADRO YÖNETİMİ (grup kurulduktan sonra üye ekle / yedeğe al)
// ════════════════════════════════════════════════════════════════════════════
class SquadManagementScreen extends ConsumerWidget {
  const SquadManagementScreen({super.key});

  static const int maxGroupSize = 7;
  static const int minGroupSize = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashAsync = ref.watch(groupDashboardProvider);
    final benchAsync = ref.watch(benchIdolsProvider);
    final career = ref.watch(activeCareerProvider).value;
    final db = ref.watch(databaseProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bordo,
        flexibleSpace: const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.headerGradient)),
        title: const Text('Kadro Yönetimi'),
      ),
      body: dashAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Hata: $e')),
        data: (dash) {
          if (dash == null || career == null) {
            return const Center(
                child: Text('Aktif grup yok.',
                    style: TextStyle(color: AppColors.onBgSoft)));
          }
          final members = dash.members;
          final bench = benchAsync.value ?? [];

          Future<void> refresh() async {
            ref.invalidate(groupDashboardProvider);
            ref.invalidate(benchIdolsProvider);
            ref.invalidate(memberRelationsProvider);
          }

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Text('Aktif Üyeler (${members.length}/$maxGroupSize)',
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBgStrong)),
              const SizedBox(height: 4),
              const Text(
                  'En az 3 üye olmalı. Yedeğe alınan idol şirkette kalır.',
                  style:
                      TextStyle(fontSize: 12, color: AppColors.textTertiary)),
              const SizedBox(height: 8),
              ...members.map((m) {
                final overall = ((m.char.vocalSkill + m.idol.vocalBonus) +
                        (m.char.danceSkill + m.idol.danceBonus) +
                        (m.char.rapSkill + m.idol.rapBonus)) ~/
                    3;
                final fame = m.char.startingFame + m.idol.popularityBonus;
                final canBench = members.length > minGroupSize;
                return Card(
                  child: ListTile(
                    leading: CharacterAvatar(
                        mood: moodOf(m.idol.mood, m.idol.fatigue),
                        imagePath: m.char.imagePath,
                        initial: m.char.name,
                        size: 46),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(m.char.name,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 6),
                        _fameBadge(fame),
                      ],
                    ),
                    subtitle: Text('${positionTr(m.position)} • $overall OVR'),
                    trailing: OutlinedButton(
                      onPressed: !canBench
                          ? null
                          : () async {
                              final ok = await GroupManager(db).benchMember(
                                  dash.group.id, m.idol.id, absMonthOf(career));
                              await refresh();
                              if (context.mounted && !ok) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('En az 3 üye kalmalı.')));
                              }
                            },
                      child: const Text('Yedeğe Al'),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
              Text('Yedek İdoller (${bench.length})',
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBgStrong)),
              const SizedBox(height: 4),
              const Text('Şirkette olup grupta olmayan idoller.',
                  style:
                      TextStyle(fontSize: 12, color: AppColors.textTertiary)),
              const SizedBox(height: 8),
              if (bench.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('Yedek idol yok.'),
                )
              else
                ...bench.map((b) {
                  final idol = b['idol'] as PlayerIdol;
                  final c = b['character'] as GeneratedCharacter;
                  final overall = ((c.vocalSkill + idol.vocalBonus) +
                          (c.danceSkill + idol.danceBonus) +
                          (c.rapSkill + idol.rapBonus)) ~/
                      3;
                  final fame = c.startingFame + idol.popularityBonus;
                  final canAdd = members.length < maxGroupSize;
                  return Card(
                    child: ListTile(
                      leading: CharacterAvatar(
                          mood: moodOf(idol.mood, idol.fatigue),
                          imagePath: c.imagePath,
                          initial: c.name,
                          size: 46),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(c.name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 6),
                          _fameBadge(fame),
                        ],
                      ),
                      subtitle: Text(
                          'Şirket idolü • $overall OVR • ${c.rarity.toUpperCase()}'),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: canAdd
                                ? AppColors.accentBlue
                                : AppColors.textTertiary,
                            foregroundColor: Colors.white),
                        onPressed: !canAdd
                            ? null
                            : () async {
                                await GroupManager(db).addMemberToGroup(
                                    dash.group.id, idol.id, absMonthOf(career));
                                await refresh();
                              },
                        child: const Text('Gruba Kat'),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

part of '../main.dart';

// ════════════════════════════════════════════════════════════════════════════
//  ÜYELER & İLİŞKİLER EKRANI (ayrı sayfa)
// ════════════════════════════════════════════════════════════════════════════
class MembersRelationshipScreen extends ConsumerWidget {
  const MembersRelationshipScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final relAsync = ref.watch(memberRelationsProvider);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bordo,
        flexibleSpace: const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.headerGradient)),
        title: const Text('Üyeler & İlişkiler'),
      ),
      body: relAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Hata: $e')),
        data: (rel) {
          if (rel == null) {
            return const Center(
                child: Text('Aktif grup yok.',
                    style: TextStyle(color: AppColors.onBgSoft)));
          }
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              // ── Şöhret sıralaması ──
              const Text('Şöhret Sıralaması',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBgStrong)),
              const SizedBox(height: 6),
              ...rel.members.asMap().entries.map((entry) {
                final i = entry.key;
                final m = entry.value;
                final isCenter = m.idol.id == rel.centerIdolId;
                return Card(
                  color: isCenter ? AppColors.warning.withAlpha(28) : null,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: isCenter
                                  ? AppColors.bordo
                                  : AppColors.surfaceHigh,
                              child: Text('${i + 1}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13)),
                            ),
                            const SizedBox(width: 8),
                            if (isCenter)
                              const Text('👑 ', style: TextStyle(fontSize: 15)),
                            Expanded(
                              child: Text(m.char.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15)),
                            ),
                            _fameBadge(m.fame),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(positionTr(m.position),
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textTertiary)),
                        const SizedBox(height: 8),
                        _miniStat('Moral', m.idol.mood, AppColors.success),
                        _miniStat(
                            'Sadakat', m.idol.loyalty, AppColors.accentBlue),
                        _miniStat('Yorgunluk', m.idol.fatigue, AppColors.gold),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 16),
              const Text('Kimya Matrisi',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBgStrong)),
              const SizedBox(height: 4),
              const Text(
                  'Yeşil = dost, kırmızı = gergin. Köşegen kişinin kendisi.',
                  style:
                      TextStyle(fontSize: 12, color: AppColors.textTertiary)),
              const SizedBox(height: 8),
              _ChemistryMatrix(rel: rel),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Widget _miniStat(String label, int value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
              width: 70,
              child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(
            child: GameBar(
                value: (value / 100).clamp(0.0, 1.0), color: color, height: 7),
          ),
          const SizedBox(width: 6),
          SizedBox(
              width: 26,
              child: Text('$value',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }
}

// Kimya matrisi (NxN ızgara)
class _ChemistryMatrix extends StatelessWidget {
  final MemberRelations rel;
  const _ChemistryMatrix({required this.rel});

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1);
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final members = rel.members;
    const cell = 44.0;

    Widget headerCell(String text) => Container(
          width: cell,
          height: cell,
          alignment: Alignment.center,
          child: Text(text,
              style:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
        );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        children: [
          // Üst başlık satırı
          Row(
            children: [
              const SizedBox(width: cell, height: cell),
              ...members.map((m) => headerCell(_initials(m.char.name))),
            ],
          ),
          ...members.map((rowM) {
            return Row(
              children: [
                headerCell(_initials(rowM.char.name)),
                ...members.map((colM) {
                  if (rowM.idol.id == colM.idol.id) {
                    return Container(
                      width: cell,
                      height: cell,
                      margin: const EdgeInsets.all(1),
                      color: AppColors.surfaceHigh,
                      alignment: Alignment.center,
                      child: const Text('—',
                          style: TextStyle(color: AppColors.textTertiary)),
                    );
                  }
                  final score =
                      rel.chem[_chemKey(rowM.idol.id, colM.idol.id)] ?? 0;
                  final st = relationshipStyle(score);
                  return Container(
                    width: cell,
                    height: cell,
                    margin: const EdgeInsets.all(1),
                    color: st.color.withAlpha(55),
                    alignment: Alignment.center,
                    child: Text(
                      '${score >= 0 ? '+' : ''}$score',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: st.color),
                    ),
                  );
                }),
              ],
            );
          }),
        ],
      ),
    );
  }
}

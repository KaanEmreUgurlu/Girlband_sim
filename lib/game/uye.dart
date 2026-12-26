part of '../main.dart';

// Bir idolün kimya ilişkilerini alttan açılan panelde gösterir.
// Üye detayında birebir ilgi/moral bölümü: mood/loyalty/fatigue barları + aksiyonlar
class _MemberCareSection extends ConsumerStatefulWidget {
  final int idolId;
  const _MemberCareSection({required this.idolId});
  @override
  ConsumerState<_MemberCareSection> createState() => _MemberCareSectionState();
}

class _MemberCareSectionState extends ConsumerState<_MemberCareSection> {
  int _refresh = 0;
  bool _busy = false;

  Future<void> _care(String type) async {
    if (_busy) return;
    setState(() => _busy = true);
    final db = ref.read(databaseProvider);
    final career = ref.read(activeCareerProvider).value;
    if (career == null) {
      setState(() => _busy = false);
      return;
    }
    final res =
        await TrainingManager(db).careForIdol(career.id, widget.idolId, type);
    ref.invalidate(walletProvider);
    ref.invalidate(groupDashboardProvider);
    ref.invalidate(memberRelationsProvider);
    ref.invalidate(transactionsProvider);
    if (mounted) {
      setState(() {
        _busy = false;
        _refresh++;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res.message),
        backgroundColor: res.ok ? null : AppColors.danger,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.read(databaseProvider);
    final mult = ref.watch(costMultProvider);
    int cost(int base) => (base * mult).round();
    return FutureBuilder<PlayerIdol?>(
      key: ValueKey(_refresh),
      future: (db.select(db.playerIdols)
            ..where((t) => t.id.equals(widget.idolId)))
          .getSingleOrNull(),
      builder: (context, snap) {
        final idol = snap.data;
        return GamePanel(
          title: 'Birebir İlgi',
          headerIcon: Icons.favorite,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (idol != null) ...[
                _careBar('Moral', idol.mood,
                    idol.mood >= 50 ? AppColors.success : AppColors.danger),
                _careBar('Sadakat', idol.loyalty, AppColors.primary),
                _careBar('Yorgunluk', idol.fatigue,
                    idol.fatigue >= 70 ? AppColors.danger : AppColors.warning),
                const SizedBox(height: 8),
                if (idol.mood < 20)
                  Container(
                    padding: const EdgeInsets.all(8),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withAlpha(22),
                      borderRadius: BorderRadius.circular(AppColors.radius),
                    ),
                    child: const Text(
                        '⚠️ Morali çok düşük! İlgilenmezsen ayrılmak isteyebilir.',
                        style:
                            TextStyle(fontSize: 12, color: AppColors.danger)),
                  ),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _careBtn('💬 Sohbet', '${cost(1500)}₺', 'chat'),
                  _careBtn('🎁 Hediye', '${cost(4000)}₺', 'gift'),
                  _careBtn('🛌 Mola', '${cost(3000)}₺', 'rest'),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _careBar(String label, int value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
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
          Text('$value', style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _careBtn(String label, String price, String type) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.secondary.withAlpha(28),
          foregroundColor: AppColors.ink,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
      onPressed: _busy ? null : () => _care(type),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(price,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

void _showIdolDetailSheet(
    BuildContext context, WidgetRef ref, int idolId, GeneratedCharacter c) {
  final db = ref.read(databaseProvider);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) {
          return FutureBuilder<List<({String name, int score})>>(
            future: loadChemistryFor(db, idolId),
            builder: (context, snap) {
              final list = snap.data ?? const <({String name, int score})>[];
              return ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(16),
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                          color: AppColors.surfaceHigh,
                          borderRadius:
                              BorderRadius.circular(AppColors.radius)),
                    ),
                  ),
                  Row(
                    children: [
                      CharacterAvatar(
                          imagePath: c.imagePath, initial: c.name, size: 64),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name,
                                style: const TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.bold)),
                            if (c.specialTrait != null)
                              Text('Özellik: ${c.specialTrait}',
                                  style: const TextStyle(
                                      color: AppColors.primary, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _PerkList(idolId: idolId),

                  // ── Birebir ilgi / moral ──
                  _MemberCareSection(idolId: idolId),
                  const SizedBox(height: 16),

                  // ── Big5 kişilik profili ──
                  const Text('Kişilik (Big5)',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  _Big5Bars(c),
                  const SizedBox(height: 16),

                  // ── Kimya ──
                  const Text('Kimya İlişkileri',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  if (!snap.hasData)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (list.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                          'Henüz kimya oluşmadı. Birkaç ay birlikte geçince ilişkiler belirginleşir.'),
                    )
                  else
                    ...list.map((e) {
                      final st = relationshipStyle(e.score);
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading:
                            CircleAvatar(radius: 6, backgroundColor: st.color),
                        title: Text(e.name),
                        trailing: Text(
                          '${e.score >= 0 ? '+' : ''}${e.score}  ${st.label}',
                          style: TextStyle(
                              color: st.color, fontWeight: FontWeight.bold),
                        ),
                      );
                    }),
                ],
              );
            },
          );
        },
      );
    },
  );
}

// Tatil/Mola: tüm aktif idollerin yorgunluğunu düşürür (parayla).
Future<void> _giveVacation(BuildContext context, WidgetRef ref) async {
  final db = ref.read(databaseProvider);
  final career = ref.read(activeCareerProvider).value;
  if (career == null) return;
  // Aylık 1 tatil hakkı
  if ((ref.read(usageProvider)[UsageKind.vacation] ?? 0) > 0) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Bu ay zaten tatil verdin. Gelecek ay tekrar.')));
    return;
  }
  final res = await TrainingManager(db).giveVacation(career.id);
  if (res.ok) {
    await ref.read(usageProvider.notifier).use(UsageKind.vacation);
  }
  ref.invalidate(myInventoryProvider);
  ref.invalidate(walletProvider);
  ref.invalidate(groupDashboardProvider);
  ref.invalidate(memberRelationsProvider);
  ref.invalidate(transactionsProvider);
  if (context.mounted) {
    showActionResult(
        context,
        res.ok
            ? 'Ekip tatile çıktı! Yorgunluk düştü, moral ve sadakat arttı.'
            : res.reason,
        success: res.ok,
        title: res.ok ? '🏖️ Tatil' : '⚠️ Olmadı');
  }
}

/// Hikâyelerden kazanılan kalıcı özellikler.
class _PerkList extends ConsumerWidget {
  final int idolId;
  const _PerkList({required this.idolId});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perks = ref.watch(perksProvider).value?[idolId] ?? const <Perk>{};
    return Column(children: [
      for (final p in perks)
        Card(
          child: ListTile(
            leading: const Icon(Icons.star, color: AppColors.gold),
            title: Text(p.label),
            subtitle: Text(p.hint),
          ),
        ),
    ]);
  }
}

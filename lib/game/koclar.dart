part of '../main.dart';

// KOÇLAR (tut/bırak)
class _CoachesTab extends ConsumerWidget {
  const _CoachesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coachAsync = ref.watch(coachPoolProvider);
    final db = ref.watch(databaseProvider);

    return coachAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('Hata: $e')),
      data: (coaches) {
        if (coaches.isEmpty) {
          return const Center(
              child: Text('Koç havuzu boş.',
                  style: TextStyle(color: AppColors.onBgSoft)));
        }
        final mult = ref.watch(costMultProvider);
        final hired = coaches.where((c) => c.isHired);
        final totalSalary =
            hired.fold<int>(0, (s, c) => s + (c.monthlySalary * mult).round());

        return Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              color: AppColors.warning.withAlpha(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tutulan koç: ${hired.length}  •  Aylık maaş gideri: $totalSalary ₺',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: AppColors.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    mult > 1.05
                        ? 'Prestij vergisi ×${mult.toStringAsFixed(2)}: büyüdükçe tüm masraflar arttı.'
                        : 'Yorgunluk eğitim verimini düşürür. Tatili Yatakhane\'den verebilirsin.',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: coaches.length,
                itemBuilder: (context, i) {
                  final coach = coaches[i];
                  return Card(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    color: coach.isHired
                        ? AppColors.success.withAlpha(28)
                        : AppColors.surface,
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.gold,
                        child: Icon(Icons.school, color: Colors.white),
                      ),
                      title: Text(coach.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink)),
                      subtitle: Text(
                          '${discTr(coach.discipline)} koçu  •  Eğitim gücü: ${coach.quality}  •  Maaş: ${(coach.monthlySalary * mult).round()}₺/ay',
                          style:
                              const TextStyle(color: AppColors.textSecondary)),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: coach.isHired
                                ? AppColors.bordo
                                : AppColors.secondary),
                        onPressed: () async {
                          await (db.update(db.coaches)
                                ..where((t) => t.id.equals(coach.id)))
                              .write(CoachesCompanion(
                                  isHired: drift.Value(!coach.isHired)));
                          ref.invalidate(coachPoolProvider);
                        },
                        child: Text(coach.isHired ? 'Bırak' : 'Tut',
                            style: const TextStyle(color: Colors.white)),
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
}

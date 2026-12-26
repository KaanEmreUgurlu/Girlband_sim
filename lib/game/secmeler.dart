part of '../main.dart';

// ── Seçmeler: 50 adaydan 20 zorunlu seçim ──
class _RecruitView extends ConsumerWidget {
  const _RecruitView();

  static bool _busy = false; // çift dokunma: aynı aday iki kez alınmasın

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campAsync = ref.watch(traineeCampProvider);
    final career = ref.watch(activeCareerProvider).value;
    final companyCount = ref.watch(myInventoryProvider).value?.length ?? 0;
    final db = ref.watch(databaseProvider);

    return campAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('Hata: $e')),
      data: (trainees) {
        final remaining = kRecruitTarget - companyCount;
        return Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              color: AppColors.success.withAlpha(28),
              child: Text(
                'Seçmeler: 50 aday arasından $kRecruitTarget kişi seç. '
                'Kalan: $remaining ($companyCount/$kRecruitTarget). '
                '$kRecruitTarget olunca eleme aşaması başlar.',
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: AppColors.onBgStrong),
              ),
            ),
            Expanded(
              child: trainees.isEmpty
                  ? const Center(
                      child: Text('Kampta aday kalmadı.',
                          style: TextStyle(color: AppColors.onBgSoft)))
                  : ListView.builder(
                      itemCount: trainees.length,
                      itemBuilder: (context, i) {
                        final c = trainees[i];
                        final full = companyCount >= kRecruitTarget;
                        final grade = auditionGrade(c.auditionScore);
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          child: ListTile(
                            leading: CharacterAvatar(
                              imagePath: c.imagePath,
                              initial: c.name,
                              size: 48,
                              tint: grade.color.withAlpha(45),
                            ),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(c.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 17)),
                                ),
                                const SizedBox(width: 6),
                                _gradeChip(grade),
                                const SizedBox(width: 4),
                                _fameBadge(c.startingFame),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('İddia: ${c.claimedRole}',
                                    style: const TextStyle(
                                        color: AppColors.accentBlue,
                                        fontWeight: FontWeight.w600)),
                                if (c.bioSnippet != null)
                                  Text('"${c.bioSnippet}"',
                                      style: const TextStyle(
                                          fontStyle: FontStyle.italic,
                                          fontSize: 12)),
                                if (c.startingFame >= 70)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 2),
                                    child: Text(
                                        '⭐ Ünlü aday! Gelir & takipçi getirir.',
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: AppColors.gold,
                                            fontWeight: FontWeight.w600)),
                                  ),
                              ],
                            ),
                            trailing: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: full
                                      ? AppColors.surfaceHigh
                                      : AppColors.secondary),
                              onPressed: full || career == null
                                  ? null
                                  : () async {
                                      if (_busy) return;
                                      _busy = true;
                                      try {
                                        // %12 ihtimalle aday teklifi reddeder
                                        if (Random().nextDouble() < 0.12) {
                                          await (db.update(
                                                  db.generatedCharacters)
                                                ..where(
                                                    (t) => t.id.equals(c.id)))
                                              .write(
                                                  const GeneratedCharactersCompanion(
                                                      recruitStatus:
                                                          drift.Value('left')));
                                          ref.invalidate(traineeCampProvider);
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(SnackBar(
                                              content: Text(
                                                  '${c.name}: "${_refusalReason()}" — teklifi reddetti.'),
                                            ));
                                          }
                                          return;
                                        }
                                        await db.into(db.playerIdols).insert(
                                              PlayerIdolsCompanion.insert(
                                                careerId: career.id,
                                                characterId: c.id,
                                                recruitedMonth:
                                                    absMonthOf(career),
                                              ),
                                            );
                                        // 20'ye ulaştıysa eleme aşamasına geç
                                        if (companyCount + 1 >=
                                            kRecruitTarget) {
                                          await (db.update(db.playerCareers)
                                                ..where((t) =>
                                                    t.id.equals(career.id)))
                                              .write(
                                                  const PlayerCareersCompanion(
                                                      phase: drift.Value(
                                                          'elimination')));
                                          ref.invalidate(activeCareerProvider);
                                        }
                                        ref.invalidate(traineeCampProvider);
                                        ref.invalidate(myInventoryProvider);
                                        // Akışı bölmeyen hafif kutlama: küçük
                                        // konfeti serpintisi + anlık titreşim
                                        // (playConfetti ikisini de tetikler).
                                        if (context.mounted) {
                                          playConfetti(context);
                                        }
                                        // Liste tazelenmeden yeni alıma izin verme
                                        await ref
                                            .read(myInventoryProvider.future);
                                      } finally {
                                        _busy = false;
                                      }
                                    },
                              child: const Text('Şirkete Al',
                                  style: TextStyle(color: Colors.white)),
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

// ── Eleme: her ay max 2 kişi ele (gelişim analiziyle), 6 kişide grup ──
class _EliminationView extends ConsumerWidget {
  const _EliminationView();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invAsync = ref.watch(myInventoryProvider);
    final career = ref.watch(activeCareerProvider).value;
    final elimThisMonth = ref.watch(usageProvider)[UsageKind.elimination] ?? 0;
    final db = ref.watch(databaseProvider);

    return invAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('Hata: $e')),
      data: (idols) {
        final count = idols.length;
        // 10'a inildi → "Grup" sekmesinden 6'sı seçilecek
        if (count <= kElimTarget) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.celebration,
                      size: 56, color: AppColors.secondary),
                  const SizedBox(height: 12),
                  Text(
                      'Eleme tamam! $count kişi kaldı.\nSahne\'ye geç ve debüt edecek $kGroupSize kişiyi seç — kalan $count\'dan ${count - kGroupSize}\'i yedek olacak.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 15, color: AppColors.onBgStrong)),
                ],
              ),
            ),
          );
        }

        // Gelişim = eğitim bonuslarının toplamı (en az gelişen elenir)
        int growthOf(Map<String, dynamic> m) {
          final idol = m['idol'] as PlayerIdol;
          return idol.vocalBonus + idol.danceBonus + idol.rapBonus;
        }

        final sorted = [...idols]
          ..sort((a, b) => growthOf(a).compareTo(growthOf(b)));
        final canElim = elimThisMonth < kElimPerMonth;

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
                    'ELEME — kadroyu $kElimTarget kişiye indir (sonra $kGroupSize\'sını seçeceksin). '
                    'Kalan: $count → $kElimTarget. Bu ay elenen: $elimThisMonth/$kElimPerMonth. '
                    '${canElim ? "En az gelişen üstte. Ay ilerledikçe eğitimle ayrışırlar." : "Bu ayki eleme hakkın doldu — sonraki aya geç."}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: AppColors.onBgStrong),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.mic, size: 18),
                      label: const Text('Prova Değerlendirmesi Yap'),
                      onPressed: () => runInteractivePractice(context, ref),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: sorted.length,
                itemBuilder: (context, i) {
                  final m = sorted[i];
                  final idol = m['idol'] as PlayerIdol;
                  final c = m['character'] as GeneratedCharacter;
                  final growth = growthOf(m);
                  final eff = (c.vocalSkill + idol.vocalBonus) +
                      (c.danceSkill + idol.danceBonus) +
                      (c.rapSkill + idol.rapBonus);
                  final isLeast = i < kElimPerMonth; // en zayıf 2
                  return Card(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    color: isLeast ? AppColors.danger.withAlpha(28) : null,
                    child: ListTile(
                      leading: CharacterAvatar(
                        mood: moodOf(idol.mood, idol.fatigue),
                        imagePath: c.imagePath,
                        initial: c.name,
                        size: 48,
                        tint: isLeast
                            ? AppColors.danger.withAlpha(45)
                            : AppColors.success.withAlpha(40),
                      ),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(c.name,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 6),
                          _fameBadge(c.startingFame),
                        ],
                      ),
                      subtitle: Text(
                          'Gelişim: +$growth  •  Toplam yetenek: $eff  •  Ruh: ${idol.mood}'),
                      trailing: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: BorderSide(
                                color: canElim
                                    ? AppColors.danger
                                    : AppColors.surfaceHigh)),
                        onPressed: !canElim || career == null
                            ? null
                            : () async {
                                await GroupManager(db).eliminateIdol(idol.id);
                                await ref
                                    .read(usageProvider.notifier)
                                    .use(UsageKind.elimination);
                                ref.invalidate(myInventoryProvider);
                              },
                        child: const Text('Ele'),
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

// ŞİRKETİM (efektif yetenekler, sis perdesi)
class _CompanyTab extends ConsumerWidget {
  const _CompanyTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupSnap = ref.watch(hasActiveGroupProvider);
    if (!groupSnap.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    if (groupSnap.value == true) {
      return _lockedByGroup(
          'Grup debüt yaptıktan sonra şirket yönetim paneli kapanır.\nIdollerini Prova Odası\'nda geliştirmeye devam edebilirsin.');
    }
    final invAsync = ref.watch(myInventoryProvider);
    return invAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('Hata: $e')),
      data: (idols) {
        if (idols.isEmpty) {
          return const Center(
              child: Text('Henüz şirkette kimse yok.',
                  style: TextStyle(color: AppColors.onBgSoft)));
        }
        return ListView.builder(
          itemCount: idols.length,
          itemBuilder: (context, i) {
            final idol = idols[i]['idol'] as PlayerIdol;
            final c = idols[i]['character'] as GeneratedCharacter;

            // Efektif güncel = temel + eğitim bonusu
            final v =
                c.isVocalRevealed ? '${c.vocalSkill + idol.vocalBonus}' : '???';
            final d =
                c.isDanceRevealed ? '${c.danceSkill + idol.danceBonus}' : '???';
            final r = c.isRapRevealed ? '${c.rapSkill + idol.rapBonus}' : '???';

            final allRevealed =
                c.isVocalRevealed && c.isDanceRevealed && c.isRapRevealed;

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: ListTile(
                leading: CharacterAvatar(
                    mood: moodOf(idol.mood, idol.fatigue),
                    imagePath: c.imagePath,
                    initial: c.name,
                    size: 48),
                title: Text(c.name,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    'Vokal: $v   Dans: $d   Rap: $r\nRuh: ${idol.mood}  Yorgunluk: ${idol.fatigue}'),
                isThreeLine: true,
                trailing: allRevealed
                    ? RarityBadge(rarity: c.rarity)
                    : const Text('???',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textTertiary)),
                onTap: () => _showIdolDetailSheet(context, ref, idol.id, c),
              ),
            );
          },
        );
      },
    );
  }
}

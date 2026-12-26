part of '../main.dart';

/// "Haftayı bitir": haftayı işler ve sonuç pencerelerini sırayla gösterir.
Future<void> _finishWeek(BuildContext ctx, WidgetRef ref, PlayerCareer career,
    String? advanceBlock) async {
  if (ref.read(activeCareerProvider.notifier).isAdvancing) {
    return;
  }
  if (advanceBlock != null) {
    ScaffoldMessenger.of(ctx)
        .showSnackBar(SnackBar(content: Text(advanceBlock)));
    return;
  }
  final pendingNow = ref.read(pendingEventsProvider).value?.length ?? 0;
  if (pendingNow > 0) {
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
      content: Text('🔔 $pendingNow karar bekliyor. İlerlemeden önce yanıtla.'),
      action: SnackBarAction(
          label: 'GÖR', onPressed: () => openRoom(ctx, Room.ofis)),
    ));
    return;
  }
  final messenger = ScaffoldMessenger.of(ctx);
  messenger.showSnackBar(const SnackBar(
      content: Text('Hafta ilerliyor...'), duration: Duration(seconds: 60)));

  final TrainingReport? result;
  try {
    result = await ref.read(activeCareerProvider.notifier).nextWeek();
  } catch (e, st) {
    debugPrint('Hafta ilerletilemedi: $e\n$st');
    messenger.clearSnackBars();
    messenger.showSnackBar(const SnackBar(
        content:
            Text('Hafta ilerletilemedi, ilerlemen korundu. Tekrar dene.')));
    return;
  }
  messenger.clearSnackBars();
  GameAudio.play(Sfx.hafta);
  final report = result;
  if (report == null || !ctx.mounted) return;

  ref.invalidate(traineeCampProvider);
  ref.invalidate(myInventoryProvider);
  ref.invalidate(walletProvider);
  ref.invalidate(coachPoolProvider);
  ref.invalidate(groupDashboardProvider);
  ref.invalidate(hasActiveGroupProvider);
  ref.invalidate(songsProvider);
  ref.invalidate(chartProvider);
  ref.invalidate(pendingEventsProvider);
  ref.invalidate(eventFeedProvider);
  ref.invalidate(concertEligibilityProvider);
  ref.invalidate(memberRelationsProvider);
  ref.invalidate(albumsProvider);
  ref.invalidate(eligibleSongCountProvider);
  ref.invalidate(transactionsProvider);
  ref.invalidate(studioPointsProvider);
  ref.invalidate(rivalsProvider);
  ref.invalidate(perksProvider);

  if (career.phase == 'elimination' && ctx.mounted) {
    final cur = ref.read(activeCareerProvider).value;
    if (cur != null) {
      final curW = absWeekOf(cur);
      final lastP =
          ref.read(usageProvider.notifier).lastPeriod(UsageKind.practice);
      if (lastP == null || curW - lastP >= 2) {
        try {
          await runInteractivePractice(ctx, ref);
        } catch (_) {}
      }
    }
  }

  if (ctx.mounted) {
    if (report.groupDisbanded) {
      showDialog(
          context: ctx,
          builder: (dctx) => AlertDialog(
                title: const Text('🔴 Grup Dağıldı!',
                    style: TextStyle(color: AppColors.danger)),
                content: const Text(
                    'Grup ayakta kalamadı (maaş borcu, üye kaçışı ya da skandal). Kariyer sona erdi.\n\nAna menüden yeni bir kariyer başlatabilirsin.'),
                actions: [
                  TextButton(
                      onPressed: () {
                        final container =
                            ProviderScope.containerOf(dctx, listen: false);
                        Navigator.pop(dctx);
                        container.read(inGameProvider.notifier).state = false;
                      },
                      child: const Text('Ana Menü')),
                ],
              ));
      return;
    }

    if (report.awardWon) {
      final gName =
          ref.read(groupDashboardProvider).value?.group.groupName ?? 'Grubun';
      Navigator.of(ctx).push(MaterialPageRoute(
          builder: (_) => AwardCeremonyScreen(groupName: gName)));
    }

    if (report.careerGoalReached) {
      playConfetti(ctx, big: true);
      showDialog(
          context: ctx,
          builder: (dctx) => AlertDialog(
                title: const Text('🎉 OYUNU KAZANDIN!',
                    style: TextStyle(color: AppColors.gold)),
                content: const Text(
                    'Bir kariyerde tüm çekirdek başarımları açtın — ana hedef tamamlandı!\n\nEfsane bir menajersin. İstersen bu kariyeri sürdürebilir ya da yeni bir kariyer açabilirsin.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dctx),
                      child: const Text('Muhteşem!'))
                ],
              ));
    }

    if (report.newspaperHeadline != null) {
      GameAudio.play(Sfx.haber);
      showDialog(
          context: ctx,
          builder: (dctx) =>
              NewspaperDialog(headline: report.newspaperHeadline!));
    }

    if (report.monthlyAward != null) {
      playConfetti(ctx);
      showDialog(
          context: ctx,
          builder: (dctx) => _AwardDialog(title: report.monthlyAward!));
    }

    if (report.victoryAvailable) {
      showDialog(
          context: ctx,
          barrierDismissible: false,
          builder: (dctx) => AlertDialog(
                title: const Text('👑 Zirvedesin!',
                    style: TextStyle(color: AppColors.gold)),
                content: const Text(
                    'Rakibini geçtin ve Yılın Grubu oldun — efsane bir kariyer!\n\nKariyeri burada zaferle taçlandırmak ister misin, yoksa hükümranlığını sürdürmeye devam mı edeceksin?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dctx),
                      child: const Text('Devam Et')),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.ink),
                    onPressed: () async {
                      final container =
                          ProviderScope.containerOf(dctx, listen: false);
                      final db = container.read(databaseProvider);
                      final c = container.read(activeCareerProvider).value;
                      if (c != null) {
                        await GameClock(db).endCareer(c.id);
                      }
                      container.invalidate(activeCareerProvider);
                      container.invalidate(careerHistoryProvider);
                      if (dctx.mounted) Navigator.pop(dctx);
                      container.read(inGameProvider.notifier).state = false;
                    },
                    child: const Text('Kariyeri Taçlandır 👑'),
                  ),
                ],
              ));
      return;
    }

    if (report.departedMembers.isNotEmpty) {
      ref.invalidate(socialPostsProvider);
      showDialog(
          context: ctx,
          builder: (dctx) => _FlashNewsDialog(names: report.departedMembers));
    }

    if (report.lowMoraleWarnings.isNotEmpty) {
      showDialog(
          context: ctx,
          builder: (dctx) => AlertDialog(
                title: const Text('😞 Moral Uyarısı'),
                content: Text(
                    '${report.lowMoraleWarnings.join(", ")} morali çok düşük! İlgilenmen gerek — tatil ver, moral ver ya da başarı getir. Yoksa "ayrılmak istiyorum" diyebilirler.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dctx),
                      child: const Text('Anladım'))
                ],
              ));
    }

    if (report.newAchievements.isNotEmpty) {
      playConfetti(ctx);
      showDialog(
          context: ctx,
          builder: (dctx) => AlertDialog(
                title: const Text('🏅 Başarım Açıldı!'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: report.newAchievements
                      .map((t) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Text('• $t',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700))))
                      .toList(),
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dctx),
                      child: const Text('Harika!'))
                ],
              ));
    }

    final scandalStr =
        report.scandalPressure ? ' ⚠️ Skandal baskısı: grup geriliyor!' : '';

    if (report.isNewMonth) {
      await showDialog<void>(
          context: ctx,
          builder: (dctx) => _MonthlyReportDialog(report: report));
    }
    if (!ctx.mounted) return;
    if (report.eventHeadlines.isNotEmpty || report.programNotes.isNotEmpty) {
      showDialog(
          context: ctx,
          builder: (dctx) => AlertDialog(
                title: const Text('📰 Bu Hafta'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...report.eventHeadlines.map((h) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(h, style: const TextStyle(fontSize: 14)))),
                    for (final n in report.programNotes)
                      Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text('🎵 $n')),
                    if (scandalStr.isNotEmpty)
                      Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(scandalStr.trim(),
                              style: const TextStyle(
                                  fontSize: 13, color: AppColors.danger))),
                  ],
                ),
                actions: [
                  if (report.pendingDecisions > 0)
                    TextButton(
                        onPressed: () {
                          Navigator.pop(dctx);
                          openRoom(ctx, Room.ofis);
                        },
                        child: const Text('Kararı Gör')),
                  TextButton(
                      onPressed: () => Navigator.pop(dctx),
                      child: const Text('Tamam')),
                ],
              ));
    } else if (!report.isNewMonth) {
      final cur = ref.read(activeCareerProvider).value;
      if (cur != null && report.pendingDecisions == 0 && ctx.mounted) {
        final curAbsWeek = absWeekOf(cur);
        final lastTip = ref.read(lastTipAbsWeekProvider);
        if (curAbsWeek - lastTip >= 3 && math.Random().nextDouble() < 0.6) {
          final idx = ref.read(tipIndexProvider);
          final tip = kGameTips[idx % kGameTips.length];
          ref.read(tipIndexProvider.notifier).state = idx + 1;
          ref.read(lastTipAbsWeekProvider.notifier).state = curAbsWeek;
          showDialog(
              context: ctx,
              builder: (dctx) => AlertDialog(
                    title: const Text('💡 İpucu'),
                    content: Text(tip, style: const TextStyle(fontSize: 14)),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(dctx),
                          child: const Text('Anladım'))
                    ],
                  ));
        }
      }
    }
  }
}

part of '../main.dart';

// ── Konser / Tur kartı ──
class _ConcertCard extends ConsumerWidget {
  const _ConcertCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eligAsync = ref.watch(concertEligibilityProvider);
    return eligAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (elig) {
        if (elig == null) return const SizedBox.shrink();
        final unlocked = elig.unlocked;
        return Card(
          color: unlocked
              ? AppColors.secondary.withAlpha(28)
              : AppColors.surfaceHigh,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.stadium,
                        color: unlocked
                            ? AppColors.accentBlue
                            : AppColors.textTertiary),
                    const SizedBox(width: 8),
                    const Text('Sahne Etkinlikleri',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 6),
                if (!unlocked) ...[
                  Text(elig.reason,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textTertiary)),
                  const SizedBox(height: 6),
                  _progressLine('Hit şarkı', elig.hitSongs,
                      ConcertManager.hitSongsRequired),
                  _progressLine('Takipçi', elig.followers,
                      ConcertManager.followerThreshold),
                ] else ...[
                  const Text(
                      'Konser ve tur düzenleyerek büyük gelir ve erişim kazan.',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.mic_external_on, size: 18),
                          label: const Text('Konser'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.bordo,
                              foregroundColor: Colors.white),
                          onPressed: () => _pickConcertSize(context, ref),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.directions_bus, size: 18),
                          label: const Text('Tur'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.bordo,
                              foregroundColor: Colors.white),
                          onPressed: () => _pickTourPlan(context, ref),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _progressLine(String label, int value, int target) {
    final frac = (value / target).clamp(0.0, 1.0);
    final done = value >= target;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(label, style: const TextStyle(fontSize: 11)),
          ),
          Expanded(
            child: GameBar(
                value: frac,
                color: done ? AppColors.success : AppColors.accentBlue,
                height: 6),
          ),
          const SizedBox(width: 6),
          Text('${fmtCount(value)}/${fmtCount(target)}',
              style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }

  Future<void> _pickConcertSize(BuildContext context, WidgetRef ref) async {
    final grp = ref.read(groupDashboardProvider).value?.group;
    final followers = grp?.socialFollowers ?? 0;
    final rawMult = grp == null
        ? 1.0
        : GroupManager.costMultiplierFor(
            grp.socialFollowers, grp.totalPopularity);
    final mult = 1 + (rawMult - 1) * 0.6; // konser gideri yumuşatılmış çarpan
    final size = await showDialog<ConcertSize>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: const Text('🎤 Konser Boyutu Seç'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: ConcertManager.concertSizes.map((s) {
              final locked = followers < s.followerGate;
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 5),
                color: locked ? AppColors.surfaceHigh : null,
                child: InkWell(
                  onTap: locked ? null : () => Navigator.pop(dctx, s),
                  borderRadius: BorderRadius.circular(AppColors.radius),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${s.emoji}  ${s.label}',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: locked
                                    ? AppColors.textSecondary
                                    : AppColors.ink)),
                        const SizedBox(height: 2),
                        Text(locked ? '🔒 ${s.blurb}' : s.blurb,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 6),
                        Text(
                            'Gider ${fmtCount((s.cost * mult).round())}₺ • Gelir ×${s.incomeMult} • Erişim ×${s.popMult} • Yorgunluk +${s.fatigue}',
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dctx),
              child: const Text('Vazgeç')),
        ],
      ),
    );
    if (size == null) return;
    if (!context.mounted) return;
    final career = ref.read(activeCareerProvider).value;
    if (career == null) return;
    final check = await ConcertManager(ref.read(databaseProvider))
        .holdConcert(career.id, absMonthOf(career), size: size, dryRun: true);
    if (!context.mounted) return;
    if (!check.success) {
      showActionResult(context, check.message, success: false);
      return;
    }
    final members = ref.read(groupDashboardProvider).value?.members ?? const [];
    final bonus = await Navigator.of(context).push<double>(MaterialPageRoute(
        builder: (_) => RhythmScreen(portraits: [
              for (final m in members.take(6)) portraitId(m.char.imagePath)
            ])));
    if (context.mounted) {
      await _run(context, ref, isTour: false, size: size, bonus: bonus ?? 0);
    }
  }

  Future<void> _pickTourPlan(BuildContext context, WidgetRef ref) async {
    final grp = ref.read(groupDashboardProvider).value?.group;
    final followers = grp?.socialFollowers ?? 0;
    final rawMult = grp == null
        ? 1.0
        : GroupManager.costMultiplierFor(
            grp.socialFollowers, grp.totalPopularity);
    final mult = 1 + (rawMult - 1) * 0.6; // tur gideri yumuşatılmış çarpan
    final plan = await showDialog<TourPlan>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: const Text('🚌 Tur Planı Seç'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: ConcertManager.tourPlans.map((t) {
              final locked = followers < t.followerGate;
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 5),
                color: locked ? AppColors.surfaceHigh : null,
                child: InkWell(
                  onTap: locked ? null : () => Navigator.pop(dctx, t),
                  borderRadius: BorderRadius.circular(AppColors.radius),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${t.emoji}  ${t.label} • ${t.cities} şehir',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: locked
                                    ? AppColors.textSecondary
                                    : AppColors.ink)),
                        const SizedBox(height: 2),
                        Text(locked ? '🔒 ${t.blurb}' : t.blurb,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 6),
                        Text(
                            'Gider ${fmtCount((t.cost * mult).round())}₺ • Yorgunluk +${t.fatigue}',
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dctx),
              child: const Text('Vazgeç')),
        ],
      ),
    );
    if (plan == null) return;
    if (context.mounted) await _run(context, ref, isTour: true, tourPlan: plan);
  }

  Future<void> _run(BuildContext context, WidgetRef ref,
      {required bool isTour,
      ConcertSize? size,
      TourPlan? tourPlan,
      double bonus = 0}) async {
    final db = ref.read(databaseProvider);
    final career = ref.read(activeCareerProvider).value;
    if (career == null) return;
    final mgr = ConcertManager(db);
    final result = isTour
        ? await mgr.holdTour(career.id, absMonthOf(career), plan: tourPlan)
        : await mgr.holdConcert(career.id, absMonthOf(career),
            size: size, bonus: bonus);

    ref.invalidate(walletProvider);
    ref.invalidate(groupDashboardProvider);
    ref.invalidate(concertEligibilityProvider);
    ref.invalidate(eventFeedProvider);
    ref.invalidate(myInventoryProvider);

    if (context.mounted) {
      if (result.success) GameAudio.play(Sfx.para);
      showActionResult(context, result.message,
          success: result.success,
          title: result.success ? '🎤 Sahne Sonucu' : '⚠️ Olmadı');
    }
  }
}

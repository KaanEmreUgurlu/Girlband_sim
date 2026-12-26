part of '../main.dart';

// ════════════════════════════════════════════════════════════════════════════
//  SEKME 6: SOSYAL / PR
// ════════════════════════════════════════════════════════════════════════════
class _DecisionsView extends ConsumerWidget {
  const _DecisionsView();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingEventsProvider).value ?? [];
    final feed = ref.watch(eventFeedProvider).value ?? [];
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _sectionTitle('🔔 Bekleyen Kararlar'),
        if (pending.isEmpty)
          const Text('Bekleyen karar yok.',
              style: TextStyle(color: AppColors.onBgSoft))
        else
          ...pending.map((ev) => _PendingEventCard(ev: ev)),
        const SizedBox(height: 14),
        // ── Akış ──
        _sectionTitle('📰 Akış'),
        if (feed.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh.withAlpha(150),
              borderRadius: BorderRadius.circular(AppColors.radius),
              border: Border.all(color: AppColors.border, width: 1),
            ),
            child: const Text(
                'Henüz olay yok. Ay ilerledikçe haberler burada görünecek.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600)),
          )
        else
          ...feed.map((ev) => _FeedCard(ev: ev)),
      ],
    );
  }
}

class _DealsView extends StatelessWidget {
  final Group group;
  const _DealsView({required this.group});
  @override
  Widget build(BuildContext context) {
    final g = group;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // ── Sponsorluk ──
        _sectionTitle('🤝 Sponsorluk'),
        _SponsorCard(group: g),
        const SizedBox(height: 8),

        // ── Reklam anlaşması (aylık 3 hak) ──
        _sectionTitle('📺 Reklam Anlaşması'),
        const _AdDealCard(),
        const SizedBox(height: 8),

        // ── PR aksiyonları (reklam anlaşması hariç) ──
        _sectionTitle('📣 PR Aksiyonları'),
        ...PRManager.campaigns
            .where((c) => c.key != 'ad_deal')
            .map((c) => _PRCampaignCard(campaign: c)),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Kafe: takipçi durumu ve fanların yazdıkları.
class _CafeView extends ConsumerWidget {
  final Group group;
  const _CafeView({required this.group});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = group;
    final posts = ref.watch(socialPostsProvider).value ?? [];
    final career = ref.watch(activeCareerProvider).value;
    final week = career == null ? null : absWeekOf(career);
    return CustomScrollView(slivers: [
      SliverPadding(
        padding: const EdgeInsets.all(12),
        sliver: SliverList.list(children: [
          // ── Sosyal istatistikler (Premium Tasarım) ──
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.surface.withAlpha(240),
              borderRadius: BorderRadius.circular(AppColors.radius),
              border: Border.all(color: AppColors.border, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(150),
                  blurRadius: 0,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: AppColors.buttonGradient,
                          borderRadius: BorderRadius.circular(AppColors.radius),
                        ),
                        child: const Icon(Icons.people_alt,
                            color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fmtCount(g.socialFollowers),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: AppColors.ink,
                            ),
                          ),
                          const Text(
                            'takipçi',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _statBar('İtibar', g.reputation, 100, AppColors.success),
                  const SizedBox(height: 10),
                  _statBar(
                      'Skandal Isısı',
                      g.scandalHeat,
                      100,
                      g.scandalHeat > 50
                          ? AppColors.danger
                          : AppColors.warning),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(AppColors.radius),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.trending_up,
                            color: AppColors.primary, size: 16),
                        const SizedBox(width: 6),
                        Text('Erişim: ${fmtCount(g.totalPopularity)}',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          _statBar(g.fandomName ?? 'Fandom', g.fandomLoyalty, 100,
              AppColors.secondary),
          const SizedBox(height: 14),
          _sectionTitle('📱 Fanlar ne diyor?'),
          if (posts.isEmpty)
            const Text(
                'Henüz konuşulmuyorsunuz. Haftalar geçtikçe yorumlar burada birikir.',
                style: TextStyle(color: AppColors.onBgSoft)),
        ]),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        sliver: SliverList.builder(
            itemCount: posts.length,
            itemBuilder: (_, i) =>
                _BuzzCard(buzz: posts[i], currentAbsWeek: week)),
      ),
    ]);
  }
}

// Bölüm başlıkları için yardımcı widget
Widget _sectionTitle(String title) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 10, top: 4),
    child: Text(title,
        style: const TextStyle(
            fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.ink)),
  );
}

// İstatistik barları için yardımcı widget
Widget _statBar(String label, int value, int max, Color color) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink)),
          Text('$value/$max',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w900, color: color)),
        ],
      ),
      const SizedBox(height: 4),
      GameBar(value: value / max, color: color, height: 10),
    ],
  );
}

// ── Bekleyen olay kartı ──
class _PendingEventCard extends ConsumerWidget {
  final Event ev;
  const _PendingEventCard({required this.ev});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meta = kEventCategoryMeta[ev.category];
    return Card(
      color:
          Color.alphaBlend(AppColors.warning.withAlpha(28), AppColors.surface),
      shape: const PixelBorder(
        side: BorderSide(color: AppColors.gold),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(meta?.emoji ?? '🔔', style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(ev.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(ev.description ?? '',
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textPrimary)),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.gavel, size: 18),
                label: const Text('Karar Ver'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.ink),
                onPressed: () => _showEventDecision(context, ref, ev),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showEventDecision(
    BuildContext context, WidgetRef ref, Event ev) async {
  final db = ref.read(databaseProvider);
  final engine = EventEngine(db);
  // {name}/{rival} yer tutucuları + etkilenen üye avatarları
  final choices = await engine.renderedChoicesForEvent(ev);
  final members = await engine.affectedMembersInfo(ev.id);
  if (!context.mounted) return;

  final meta = kEventCategoryMeta[ev.category];
  var resolving = false; // çift dokunma koruması

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    shape: const RoundedRectangleBorder(),
    builder: (sheetCtx) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.74,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) => SingleChildScrollView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
          child: GamePanel(
            title: ev.title,
            headerIcon: Icons.remove_red_eye,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Etkilenen üye avatarları (varsa)
                if (members.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: members.map((m) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Column(
                          children: [
                            CharacterAvatar(
                              imagePath: m.imagePath,
                              initial: m.name,
                              size: 84,
                              tint: AppColors.surfaceHigh,
                            ),
                            const SizedBox(height: 6),
                            Text(m.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.ink)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 10),
                ],

                // Soru / açıklama
                Text(ev.description ?? '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                        height: 1.3)),
                const SizedBox(height: 16),

                // Chunky seçim butonları
                ...choices.asMap().entries.map((entry) {
                  final i = entry.key;
                  final c = entry.value;
                  return ChunkyButton(
                    label: c.label,
                    accent: _accentForCategory(ev.category, meta),
                    onTap: () async {
                      if (resolving) return;
                      resolving = true;
                      final result = await engine.resolveEvent(ev.id, i);
                      ref.invalidate(perksProvider);
                      if (!result.ok) {
                        resolving = false;
                        if (sheetCtx.mounted) {
                          showDialog(
                            context: sheetCtx,
                            builder: (dctx) => AlertDialog(
                              title: const Text('Bu seçim yapılamıyor'),
                              content: Text(result.outcome),
                              actions: [
                                TextButton(
                                    onPressed: () => Navigator.pop(dctx),
                                    child: const Text('Başka seçenek seç')),
                              ],
                            ),
                          );
                        }
                        return;
                      }
                      // Karar grubu dağıtmış olabilir (kariyer biter)
                      ref.invalidate(activeCareerProvider);
                      ref.invalidate(hasActiveGroupProvider);
                      ref.invalidate(pendingEventsProvider);
                      ref.invalidate(eventFeedProvider);
                      ref.invalidate(groupDashboardProvider);
                      ref.invalidate(memberRelationsProvider);
                      ref.invalidate(walletProvider);
                      ref.invalidate(myInventoryProvider);
                      ref.invalidate(songsProvider);
                      ref.invalidate(chartProvider);
                      ref.invalidate(socialPostsProvider);
                      ref.invalidate(transactionsProvider);
                      final outcomeLabel = c.label;
                      // Şablon metni değil, gerçekleşen sonuç
                      final outcomeText =
                          result.outcome.isEmpty ? c.outcome : result.outcome;
                      final rootCtx = sheetCtx.mounted
                          ? Navigator.of(sheetCtx, rootNavigator: true).context
                          : null;
                      if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                      if (rootCtx != null && rootCtx.mounted) {
                        showDialog(
                          context: rootCtx,
                          builder: (dialogCtx) => AlertDialog(
                            title: Text(outcomeLabel),
                            content: Text(outcomeText),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogCtx),
                                child: const Text('Tamam'),
                              ),
                            ],
                          ),
                        );
                      }
                    },
                  );
                }),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Color _accentForCategory(String category, dynamic meta) {
  switch (category) {
    case 'rival':
      return AppColors.danger;
    case 'company':
      return AppColors.accentBlue;
    case 'intra_group':
      return AppColors.secondary;
    default:
      return AppColors.primary;
  }
}

// ── Reklam anlaşması kartı (aylık 3 hak) ──
class _AdDealCard extends ConsumerWidget {
  const _AdDealCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final used = ref.watch(usageProvider)[UsageKind.adDeal] ?? 0;
    final full = used >= kAdDealsPerMonth;
    final ad = PRManager.campaigns.firstWhere((c) => c.key == 'ad_deal');
    final label = full ? 'Bu ay doldu' : 'Reklam Çek';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.success.withAlpha(40),
                  child: const Icon(Icons.handshake, color: AppColors.success),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Reklam Anlaşması',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: full
                        ? AppColors.danger.withAlpha(28)
                        : AppColors.success.withAlpha(28),
                    borderRadius: BorderRadius.circular(AppColors.radius),
                  ),
                  child: Text('Bu ay: $used/$kAdDealsPerMonth',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: full ? AppColors.danger : AppColors.success)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
                'Markayla reklam çek, hızlı gelir kazan — ama her çekim imajı biraz yıpratır. Ayda 3 hak.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor:
                        full ? AppColors.surfaceHigh : AppColors.secondary,
                    foregroundColor: Colors.white),
                onPressed: full ? null : () => _runAdDeal(context, ref, ad),
                child: Text(label),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _runAdDeal(
      BuildContext context, WidgetRef ref, PRCampaign ad) async {
    final db = ref.read(databaseProvider);
    final career = ref.read(activeCareerProvider).value;
    if (career == null) return;
    final result =
        await PRManager(db).runCampaign(career.id, absMonthOf(career), ad);
    if (result.success) {
      await ref.read(usageProvider.notifier).use(UsageKind.adDeal);
    }
    ref.invalidate(walletProvider);
    ref.invalidate(groupDashboardProvider);
    ref.invalidate(eventFeedProvider);
    ref.invalidate(transactionsProvider);
    if (context.mounted) {
      showActionResult(context, result.message,
          success: result.success,
          title: result.backfired ? '😬 Ters Tepti' : '📺 Reklam Geliri');
    }
  }
}

// ── PR kampanya kartı ──
class _PRCampaignCard extends ConsumerWidget {
  final PRCampaign campaign;
  const _PRCampaignCard({required this.campaign});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dash = ref.watch(groupDashboardProvider).value;
    final wallet = ref.watch(walletProvider).value ?? 0;
    final scandalHeat = dash?.group.scandalHeat ?? 0;
    final prUsed = ref.watch(usageProvider)[UsageKind.pr] ?? 0;
    final weekFull = prUsed >= kPrPerWeek;
    final mult = ref.watch(costMultProvider);
    final scaledCost = (campaign.cost * mult).round();

    // Kriz yönetimi sadece skandal varken anlamlı + haftalık PR limiti
    final disabled = (campaign.needsScandal && scandalHeat < 10) ||
        wallet < scaledCost ||
        weekFull;
    final costLabel = weekFull
        ? 'Hafta doldu'
        : (campaign.cost == 0 ? 'Ücretsiz' : '$scaledCost₺');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: campaign.color.withAlpha(40),
          child: Icon(campaign.icon, color: campaign.color),
        ),
        title: Text(campaign.name,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle:
            Text(campaign.description, style: const TextStyle(fontSize: 12)),
        trailing: ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor:
                  disabled ? AppColors.textTertiary : campaign.color,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10)),
          onPressed: disabled ? null : () => _confirmPR(context, ref, campaign),
          child: Text(costLabel, style: const TextStyle(fontSize: 12)),
        ),
      ),
    );
  }

  void _confirmPR(BuildContext context, WidgetRef ref, PRCampaign c) {
    final mult = ref.read(costMultProvider);
    final scaledCost = (c.cost * mult).round();
    showDialog(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Text(c.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c.description),
            const SizedBox(height: 12),
            Text('Maliyet: ${c.cost == 0 ? "Ücretsiz" : "$scaledCost₺"}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            if (c.backfireChance > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                    '⚠️ Ters tepme riski: %${(c.backfireChance * 100).round()}',
                    style:
                        const TextStyle(color: AppColors.gold, fontSize: 12)),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dctx),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: c.color, foregroundColor: Colors.white),
            onPressed: () async {
              final db = ref.read(databaseProvider);
              final career = ref.read(activeCareerProvider).value;
              if (career == null) return;
              final result = await PRManager(db)
                  .runCampaign(career.id, absMonthOf(career), c);
              // Başarılı PR haftalık hakkı tüketir
              if (result.success) {
                await ref.read(usageProvider.notifier).use(UsageKind.pr);
              }
              ref.invalidate(walletProvider);
              ref.invalidate(groupDashboardProvider);
              ref.invalidate(memberRelationsProvider);
              ref.invalidate(eventFeedProvider);
              ref.invalidate(myInventoryProvider);
              if (dctx.mounted) Navigator.pop(dctx);
              if (context.mounted) {
                showActionResult(context, result.message,
                    success: result.success,
                    title: result.backfired ? '😬 Ters Tepti' : '📣 PR Sonucu');
              }
            },
            child: const Text('Başlat'),
          ),
        ],
      ),
    );
  }
}

// ── Sponsor kartı ──
class _SponsorCard extends ConsumerWidget {
  final Group group;
  const _SponsorCard({required this.group});

  Future<void> _openSponsorOffers(BuildContext context, WidgetRef ref) async {
    final db = ref.read(databaseProvider);
    final career = ref.read(activeCareerProvider).value;
    if (career == null) return;
    final gate = await PRManager(db).canGetSponsor(career.id);
    if (!gate.ok) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(gate.reason)));
      }
      return;
    }
    final offers = await PRManager(db).generateSponsorOffers(career.id);
    if (!context.mounted) return;

    final picked = await showDialog<({SponsorOffer offer, int income})>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.handshake, color: AppColors.accentCyan),
            SizedBox(width: 10),
            Text('Sponsor Teklifleri', style: TextStyle(color: AppColors.ink)),
          ],
        ),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: offers.map((o) {
              final rep = o.offer.repDelta;
              final loy = o.offer.loyaltyDelta;
              return Container(
                margin: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh.withAlpha(150),
                  borderRadius: BorderRadius.circular(AppColors.radius),
                  border: Border.all(color: AppColors.border, width: 1.5),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.pop(dctx, o),
                    borderRadius: BorderRadius.circular(AppColors.radius),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${o.offer.emoji}  ${o.offer.name}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: AppColors.ink)),
                          const SizedBox(height: 4),
                          Text(o.offer.blurb,
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary)),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _sponsorStat('+${fmtCount(o.income)}₺/ay',
                                  AppColors.success),
                              _sponsorStat(
                                  'İtibar ${rep >= 0 ? "+" : ""}$rep',
                                  rep >= 0
                                      ? AppColors.success
                                      : AppColors.danger),
                              _sponsorStat(
                                  'Fandom ${loy >= 0 ? "+" : ""}$loy',
                                  loy >= 0
                                      ? AppColors.primary
                                      : AppColors.danger),
                            ],
                          ),
                        ],
                      ),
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
              child: const Text('Şimdilik Reddet',
                  style: TextStyle(fontWeight: FontWeight.bold))),
        ],
      ),
    );
    if (picked == null) return;

    final res = await PRManager(db).signSponsorOffer(
        career.id, absMonthOf(career), picked.offer, picked.income);
    ref.invalidate(groupDashboardProvider);
    ref.invalidate(eventFeedProvider);
    ref.invalidate(transactionsProvider);
    if (context.mounted) {
      showActionResult(context, res.message,
          success: res.success,
          title: res.success ? '🤝 Sponsor Anlaşması' : '⚠️ Olmadı');
    }
  }

  Widget _sponsorStat(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w800, color: color)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = group.sponsorMonthsLeft > 0;

    return Container(
      decoration: BoxDecoration(
        color: active
            ? (const Color(0xFF0F1F1E))
            : (AppColors.surface.withAlpha(200)),
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(
            color:
                active ? AppColors.accentCyan.withAlpha(120) : AppColors.border,
            width: 1.5),
        boxShadow: [
          BoxShadow(
            color: (active ? AppColors.accentCyan : AppColors.primary)
                .withAlpha(30),
            blurRadius: 0,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: active
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.accentCyan.withAlpha(40),
                          borderRadius: BorderRadius.circular(AppColors.radius),
                        ),
                        child: const Icon(Icons.handshake,
                            color: AppColors.accentCyan, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(group.sponsorName ?? 'Sponsor',
                            style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                                color: AppColors.ink)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                      'Aylık +${fmtCount(group.sponsorIncome)}₺ • ${group.sponsorMonthsLeft} ay kaldı',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary)),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                      'En az ${PRManager.sponsorFollowerGate ~/ 1000}K takipçiyle marka teklifleri gelir. ${PRManager.sponsorDurationMonths} ay sabit aylık gelir; her marka farklı para/itibar/fandom etkisi sunar — birini seç.',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          height: 1.4)),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.handshake, size: 18),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.bordo,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: const PixelBorder()),
                      label: const Text('Sponsor Tekliflerini Gör',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.bold)),
                      onPressed: () => _openSponsorOffers(context, ref),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// Göreceli zaman etiketi (sosyal medya)
String relativeWeekLabel(int deltaWeeks) {
  if (deltaWeeks <= 0) return 'bugün';
  if (deltaWeeks < 4) return '$deltaWeeks hafta önce';
  final months = deltaWeeks ~/ 4;
  return '$months ay önce';
}

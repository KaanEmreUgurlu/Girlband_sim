part of '../main.dart';

// GRUP (yoksa kurma, varsa pano)
class _GroupTab extends ConsumerWidget {
  const _GroupTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dash = ref.watch(groupDashboardProvider);
    return dash.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('Hata: $e')),
      data: (d) {
        if (d == null) return const _FormationView();
        return _GroupDashboardView(dash: d);
      },
    );
  }
}

// ---- Grup Kurma (eleme sonrası kalan kadroyla) ----
class _FormationView extends ConsumerStatefulWidget {
  const _FormationView();
  @override
  ConsumerState<_FormationView> createState() => _FormationViewState();
}

class _FormationViewState extends ConsumerState<_FormationView> {
  final TextEditingController _nameCtrl = TextEditingController();
  bool _creating = false;
  final List<int> _selected = []; // gruba seçilen idol id'leri (sıralı, max 6)

  static const List<String> _auditionQuotes = [
    'Sahne benim evim, beni seçin!',
    'Bu grup için doğdum sanki.',
    'Bir şans verin, fark yaratacağım.',
    'Çok çalıştım, hayalim bu.',
    'Sizi asla pişman etmem, söz!',
    'Müzik kalbimde, hadi başlayalım.',
    'Işıklar yansın, hazırım.',
    'En iyisi olmak için buradayım.',
  ];
  String _quoteFor(int id) => _auditionQuotes[id % _auditionQuotes.length];

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Widget _skillBar(String label, int value, Color color) {
    return Row(
      children: [
        SizedBox(
            width: 16,
            child: Text(label,
                style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w800, color: color))),
        const SizedBox(width: 4),
        Expanded(
          child: GameBar(
              value: (value / 100).clamp(0.0, 1.0), color: color, height: 5),
        ),
        const SizedBox(width: 4),
        SizedBox(
            width: 22,
            child: Text('$value',
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700))),
      ],
    );
  }

  // Tek bir adayı "gruba al" onay popup'ı (mini profil + replik)
  Future<void> _confirmPick(
      BuildContext context, PlayerIdol idol, GeneratedCharacter c) async {
    final v = c.vocalSkill + idol.vocalBonus;
    final d = c.danceSkill + idol.danceBonus;
    final r = c.rapSkill + idol.rapBonus;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Row(
          children: [
            CharacterAvatar(
                mood: moodOf(idol.mood, idol.fatigue),
                imagePath: c.imagePath,
                initial: c.name,
                size: 44,
                ringGradient: AppTheme.rarityGradient(c.rarity),
                tint: AppTheme.rarityColor(c.rarity).withAlpha(45)),
            const SizedBox(width: 10),
            Expanded(child: Text(c.name, style: const TextStyle(fontSize: 18))),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withAlpha(14),
                borderRadius: BorderRadius.circular(AppColors.radius),
              ),
              child: Text('"${_quoteFor(idol.id)}"',
                  style: const TextStyle(
                      fontStyle: FontStyle.italic, fontSize: 13)),
            ),
            const SizedBox(height: 12),
            _skillBar('V', v, AppColors.primary),
            const SizedBox(height: 5),
            _skillBar('D', d, AppColors.secondary),
            const SizedBox(height: 5),
            _skillBar('R', r, AppColors.accentBlue),
            const SizedBox(height: 8),
            Text('Ruh: ${idol.mood}  •  Nadirlik: ${c.rarity}',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dctx, false),
              child: const Text('Vazgeç')),
          ElevatedButton.icon(
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Gruba Al!'),
            onPressed: () => Navigator.pop(dctx, true),
          ),
        ],
      ),
    );
    if (ok == true) {
      setState(() => _selected.add(idol.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final invAsync = ref.watch(myInventoryProvider);
    final career = ref.watch(activeCareerProvider).value;
    final db = ref.watch(databaseProvider);

    return invAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('Hata: $e')),
      data: (idols) {
        // Grup kurma ekranına SADECE seçmeler + eleme aşamasını tamamlamış
        // oyuncular girebilir. (Önceden burada faz kontrolü yoktu; sadece
        // "$kElimTarget kişiden az" bakılıyordu — yani 20 kişi seçip elemeden
        // geçmeden, örneğin sadece 6 kişi alarak doğrudan buraya girilebiliyordu.)
        if (career == null || career.phase == 'recruiting') {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Grubu kurabilmek için önce Sahne\'deki seçmelerden $kRecruitTarget '
                'stajyer seçmelisin.\nŞu an ${idols.length}/$kRecruitTarget kişi var.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: AppColors.onBgSoft),
              ),
            ),
          );
        }
        // Sonra eleme bitmeli ($kElimTarget kişiye inilmeli)
        if (idols.length > kElimTarget) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Grubu kurmak için önce Prova Odası\'ndaki elemeyi tamamla.\n'
                'Şu an ${idols.length} kişi var, $kElimTarget kişiye inmen gerekiyor '
                '(her ay en fazla $kElimPerMonth eleme). Sonra $kGroupSize\'sını seçeceksin.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: AppColors.onBgSoft),
              ),
            ),
          );
        }

        final reserveCount = idols.length - kGroupSize;
        final ready = !_creating &&
            _selected.length == kGroupSize &&
            _nameCtrl.text.trim().isNotEmpty;
        // id → karakter (sahne dizilişi avatarları için)
        final charById = <int, GeneratedCharacter>{
          for (final m in idols)
            (m['idol'] as PlayerIdol).id: m['character'] as GeneratedCharacter
        };

        return Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              decoration:
                  const BoxDecoration(gradient: AppColors.headerGradient),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '🎤 KADRO SEÇİMİ — ${_selected.length}/$kGroupSize seçildi',
                    style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        color: Colors.white),
                  ),
                  Text(
                    '${idols.length} aday içinden debüt $kGroupSize\'sını seç • kalan ${reserveCount < 0 ? 0 : reserveCount} kişi yedek',
                    style: const TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  // ── SAHNE DİZİLİŞİ (6 slot) ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(kGroupSize, (i) {
                      final filled = i < _selected.length;
                      final id = filled ? _selected[i] : null;
                      final c = id != null ? charById[id] : null;
                      return GestureDetector(
                        onTap: filled
                            ? () => setState(() => _selected.removeAt(i))
                            : null,
                        child: filled && c != null
                            ? CharacterAvatar(
                                imagePath: c.imagePath,
                                initial: c.name,
                                size: 44,
                                ringWidth: 2.5,
                                ringGradient: AppColors.goldGradient,
                                tint: Colors.white)
                            : Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withAlpha(30),
                                  border: Border.all(
                                      color: Colors.white54, width: 2),
                                ),
                                child: const Icon(Icons.add,
                                    color: Colors.white60, size: 20),
                              ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: TextField(
                controller: _nameCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Grup adı',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: idols.length,
                itemBuilder: (context, i) {
                  final idol = idols[i]['idol'] as PlayerIdol;
                  final c = idols[i]['character'] as GeneratedCharacter;
                  final v = c.vocalSkill + idol.vocalBonus;
                  final d = c.danceSkill + idol.danceBonus;
                  final r = c.rapSkill + idol.rapBonus;
                  final sel = _selected.contains(idol.id);
                  final atLimit = _selected.length >= kGroupSize && !sel;
                  return PressableScale(
                    onTap: atLimit
                        ? null
                        : (sel
                            ? () => setState(() => _selected.remove(idol.id))
                            : () => _confirmPick(context, idol, c)),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppColors.radius),
                        border: Border.all(
                            color: sel
                                ? AppColors.gold
                                : (atLimit
                                    ? AppColors.border
                                    : AppColors.border),
                            width: sel ? 2 : 1.5),
                        boxShadow: sel
                            ? [
                                BoxShadow(
                                    color: AppColors.gold.withAlpha(70),
                                    blurRadius: 0)
                              ]
                            : null,
                      ),
                      child: Opacity(
                        opacity: atLimit ? 0.45 : 1,
                        child: Row(
                          children: [
                            CharacterAvatar(
                                imagePath: c.imagePath,
                                initial: c.name,
                                size: 52,
                                ringGradient: sel
                                    ? AppColors.goldGradient
                                    : AppTheme.rarityGradient(c.rarity),
                                tint: AppTheme.rarityColor(c.rarity)
                                    .withAlpha(40)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(c.name,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 15)),
                                      ),
                                      const SizedBox(width: 6),
                                      _fameBadge(c.startingFame),
                                    ],
                                  ),
                                  Text('"${_quoteFor(idol.id)}"',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 11,
                                          fontStyle: FontStyle.italic,
                                          color: AppColors.textSecondary)),
                                  const SizedBox(height: 5),
                                  _skillBar('V', v, AppColors.primary),
                                  const SizedBox(height: 3),
                                  _skillBar('D', d, AppColors.secondary),
                                  const SizedBox(height: 3),
                                  _skillBar('R', r, AppColors.accentBlue),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              sel
                                  ? Icons.check_circle
                                  : (atLimit
                                      ? Icons.lock_outline
                                      : Icons.add_circle_outline),
                              color: sel
                                  ? AppColors.gold
                                  : AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.groups),
                  label: Text(ready
                      ? 'Grubu Kur & Debüt Yap'
                      : 'Önce $kGroupSize kişi + isim seç (${_selected.length}/$kGroupSize)'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: ready
                      ? () async {
                          setState(() => _creating = true);
                          final selectedIds = _selected.toList();
                          final groupId =
                              await GroupManager(db).createGroupAuto(
                            careerId: career.id,
                            name: _nameCtrl.text.trim(),
                            month: absMonthOf(career),
                            idolIds: selectedIds,
                          );
                          // Seçilmeyenler YEDEK olur (kadro yönetiminden çağrılır)
                          for (final m in idols) {
                            final id = (m['idol'] as PlayerIdol).id;
                            if (!_selected.contains(id)) {
                              await (db.update(db.playerIdols)
                                    ..where((t) => t.id.equals(id)))
                                  .write(const PlayerIdolsCompanion(
                                      status: drift.Value('reserve')));
                            }
                          }
                          final buzz = await SocialManager(db)
                              .addDebutBuzz(career.id, groupId);
                          ref.invalidate(groupDashboardProvider);
                          ref.invalidate(hasActiveGroupProvider);
                          ref.invalidate(activeCareerProvider);
                          ref.invalidate(benchIdolsProvider);
                          ref.invalidate(myInventoryProvider);
                          ref.invalidate(socialPostsProvider);
                          if (buzz != null && context.mounted) {
                            showBuzzDialog(context, buzz);
                          }
                        }
                      : null,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---- Grup Panosu ----
class _GroupDashboardView extends ConsumerWidget {
  final GroupDashboard dash;
  const _GroupDashboardView({required this.dash});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider).value ?? 0;
    final chemStyle = relationshipStyle(dash.chem);
    final g = dash.group;

    final sortedMembers = [...dash.members]..sort((a, b) =>
        (b.char.startingFame + b.idol.popularityBonus)
            .compareTo(a.char.startingFame + a.idol.popularityBonus));
    final centerId = sortedMembers.isEmpty ? -1 : sortedMembers.first.idol.id;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        // ── Başlık ──
        Text(g.groupName,
            style: Theme.of(context)
                .textTheme
                .displayMedium
                ?.copyWith(color: AppColors.onBgStrong)),
        Text(
            'Kuruluş: ${monthYearLabel(g.formationMonth)} • ${dash.members.length} üye',
            style: const TextStyle(color: AppColors.onBgSoft, fontSize: 13)),
        const SizedBox(height: 14),

        // ── SAHNE GÖRÜNÜMÜ ──
        _stageView(context, ref, sortedMembers, centerId),
        const SizedBox(height: 16),

        // ── ÜYELER (en üstte) ──
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Üyeler',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(color: AppColors.onBgStrong)),
            Text('${dash.members.length} kişi',
                style:
                    const TextStyle(color: AppColors.onBgSoft, fontSize: 14)),
          ],
        ),
        const SizedBox(height: 12),
        ...sortedMembers.map((m) {
          final overall = ((m.char.vocalSkill + m.idol.vocalBonus) +
                  (m.char.danceSkill + m.idol.danceBonus) +
                  (m.char.rapSkill + m.idol.rapBonus)) ~/
              3;
          final fame = m.char.startingFame + m.idol.popularityBonus;
          return _MemberTile(
            name: m.char.name,
            position: positionTr(m.position),
            overall: overall,
            morale: m.idol.mood,
            fame: fame,
            vocal: m.char.vocalSkill + m.idol.vocalBonus,
            dance: m.char.danceSkill + m.idol.danceBonus,
            rap: m.char.rapSkill + m.idol.rapBonus,
            imagePath: m.char.imagePath,
            face: moodOf(m.idol.mood, m.idol.fatigue),
            isCenter: m.idol.id == centerId,
            onTap: () => _showIdolDetailSheet(context, ref, m.idol.id, m.char),
          );
        }),
        const SizedBox(height: 8),
        // Tatil/mola (eskiden Koçlar sekmesindeydi)
        _vacationButton(context, ref),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.diversity_3, size: 18),
                label: const Text('İlişkiler', style: TextStyle(fontSize: 13)),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const MembersRelationshipScreen(),
                )),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.manage_accounts, size: 18),
                label: const Text('Kadro', style: TextStyle(fontSize: 13)),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const SquadManagementScreen(),
                )),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // ── Kaynak chip'leri (Erişim artık Güç/Kimya satırında) ──
        Row(
          children: [
            Expanded(
              child: _resChip(
                  Icons.savings_outlined, AppColors.accentCyan, 'Kasa', '',
                  animatedValue: wallet, formatter: (n) => '$n₺'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _resChip(
                  Icons.people_alt,
                  AppColors.secondary,
                  'Takipçi',
                  g.lastFollowerDelta == 0
                      ? fmtCount(g.socialFollowers)
                      : '${fmtCount(g.socialFollowers)}  ${g.lastFollowerDelta > 0 ? "▲" : "▼"}${fmtCount(g.lastFollowerDelta.abs())}'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _resChip(
                  Icons.verified,
                  g.reputation >= 50 ? AppColors.success : AppColors.warning,
                  'İtibar',
                  '${g.reputation}/100'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _resChip(Icons.favorite, AppColors.secondary,
                  g.fandomName ?? 'Fandom', 'Sadakat ${g.fandomLoyalty}/100'),
            ),
          ],
        ),
        if (g.scandalHeat > 0) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _resChip(
                    Icons.local_fire_department,
                    g.scandalHeat > 50 ? AppColors.danger : AppColors.warning,
                    'Skandal Isısı',
                    '${g.scandalHeat}/100'),
              ),
              const SizedBox(width: 10),
              const Spacer(),
            ],
          ),
        ],
        const SizedBox(height: 16),

        // Güç • Erişim • Kimya — grup istatistikleri yan yana (ayrı çip yok)
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: _miniStat(Icons.fitness_center, AppColors.secondary,
                      'Güç', '${dash.power}'),
                ),
                Container(width: 1, height: 30, color: AppColors.border),
                Expanded(
                  child: _miniStat(Icons.public, AppColors.primary, 'Erişim',
                      fmtCount(g.totalPopularity)),
                ),
                Container(width: 1, height: 30, color: AppColors.border),
                Expanded(
                  child: _miniStat(Icons.favorite, chemStyle.color, 'Kimya',
                      '${dash.chem >= 0 ? "+" : ""}${dash.chem}'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Tatil/mola butonu (aylık 1 hak; eskiden Koçlar sekmesindeydi)
  Widget _vacationButton(BuildContext context, WidgetRef ref) {
    final vacUsed = (ref.watch(usageProvider)[UsageKind.vacation] ?? 0) > 0;
    final mult = ref.watch(costMultProvider);
    final vacCost = (TrainingManager.vacationCost * mult).round();
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.beach_access, size: 18),
        label: Text(vacUsed
            ? 'Tatil hakkı bu ay kullanıldı'
            : 'Tatil Ver ($vacCost₺) — yorgunluk↓ moral↑'),
        style: OutlinedButton.styleFrom(
            foregroundColor:
                vacUsed ? AppColors.textTertiary : AppColors.accentCyan,
            side: BorderSide(
                color:
                    vacUsed ? AppColors.textTertiary : AppColors.accentCyan)),
        onPressed: vacUsed ? null : () => _giveVacation(context, ref),
      ),
    );
  }

  // Sahne görünümü: üyeleri ışıklı bir sahnede dizer (center ortada, büyük + taç).
// Sahne görünümü: Koyu temada büyüleyici bir sahne. Center ortada büyük ve altın taçlı.
  Widget _stageView(
      BuildContext context, WidgetRef ref, List members, int centerId) {
    if (members.isEmpty) return const SizedBox.shrink();

    final left = [], right = [];
    dynamic center;
    for (var i = 0; i < members.length; i++) {
      if (i == 0) {
        center = members[i];
      } else if (i.isOdd) {
        left.add(members[i]);
      } else {
        right.add(members[i]);
      }
    }
    final ordered = [...left.reversed, center, ...right];

    return Container(
      height: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppColors.radius),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A0E22), Color(0xFF160314)],
        ), // Açık temada orjinal arkadaşının header gradyanı
        border: Border.all(color: AppColors.gold.withAlpha(60), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: AppColors.primary.withAlpha(80),
              blurRadius: 0,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: -20,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                    colors: [AppColors.gold.withAlpha(50), Colors.transparent]),
              ),
            ),
          ),
          Positioned.fill(
              child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: ordered.map((m) {
              final isCenter = m.idol.id == centerId;
              final c = m.char;
              // Dar ekranda 6-7 üye yan yana sığsın diye gerekirse küçülür
              return Flexible(
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.bottomCenter,
                      child: GestureDetector(
                        onTap: () =>
                            _showIdolDetailSheet(context, ref, m.idol.id, c),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (isCenter)
                                const Padding(
                                  padding: EdgeInsets.only(bottom: 4),
                                  child: Icon(Icons.workspace_premium,
                                      color: AppColors.gold, size: 30),
                                ),
                              CharacterAvatar(
                                mood: moodOf(m.idol.mood, m.idol.fatigue),
                                imagePath: c.imagePath,
                                initial: c.name,
                                size: isCenter ? 76 : 56,
                                ringWidth: isCenter ? 4 : 2.5,
                                ringGradient: isCenter
                                    ? AppColors.goldGradient
                                    : AppColors.buttonGradient,
                                tint: AppColors.surfaceHigh,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                c.name,
                                style: TextStyle(
                                    fontSize: isCenter ? 14 : 12,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      )));
            }).toList(),
          )),
        ],
      ),
    );
  }

  Widget _resChip(IconData icon, Color color, String label, String value,
      {int? animatedValue, String Function(int)? formatter}) {
    const valueStyle = TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
              color: color.withAlpha(26),
              blurRadius: 0,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withAlpha(30),
              borderRadius: BorderRadius.circular(AppColors.radius),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondary)),
                animatedValue != null
                    ? AnimatedCount(animatedValue,
                        formatter: formatter, style: valueStyle)
                    : Text(value,
                        overflow: TextOverflow.ellipsis, style: valueStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Güç/Erişim/Kimya satırı için kompakt istatistik (yan yana, ayrı çip değil)
  Widget _miniStat(IconData icon, Color color, String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(height: 3),
        Text(label,
            style:
                const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
        const SizedBox(height: 1),
        Text(value,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w800, color: color)),
      ],
    );
  }
}

// Maaş dökümü paneli: kime ne kadar + neden (katsayı açıklaması)
class _SalaryPanel extends ConsumerWidget {
  const _SalaryPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(salaryBreakdownProvider).value;
    if (data == null || data.rows.isEmpty) return const SizedBox.shrink();
    return GamePanel(
      title: 'Aylık İdol Maaşları',
      headerIcon: Icons.payments,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...data.rows.map((r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: AppTheme.rarityColor(r.rarity),
                          shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(r.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13)),
                    ),
                    if (r.bonus > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text('(+${fmtCount(r.bonus)} zam)',
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.danger)),
                      ),
                    Text('${fmtCount(r.total)}₺',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w800)),
                  ],
                ),
              )),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Katsayı ×${data.growthMult.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
              Text('Toplam: ${fmtCount(data.total)}₺/ay',
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 6),
          Builder(builder: (ctx) {
            final mult = ref.watch(costMultProvider);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.danger.withAlpha(20),
                borderRadius: BorderRadius.circular(AppColors.radius),
              ),
              child: Row(
                children: [
                  const Icon(Icons.trending_up,
                      size: 16, color: AppColors.danger),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                        'Prestij Vergisi ×${mult.toStringAsFixed(2)} — şarkı, konser, tur, PR, koç, tatil dahil TÜM masraflar bu oranda artar.',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 4),
          const Text(
              'Maaşlar nadirliğe göre belirlenir; büyüdükçe katsayı büyür. Rakip transfer baskısında üyeyi tutmak için verilen zam da eklenir.',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

// Üye kartı (career_screen tasarımından: OVR + moral)
// Üye kartı (Premium kart stili)
class _MemberTile extends StatelessWidget {
  final String name;
  final String position;
  final int overall;
  final int morale;
  final Mood face;
  final int fame;
  final int vocal;
  final int dance;
  final int rap;
  final String? imagePath;
  final bool isCenter;
  final VoidCallback onTap;

  const _MemberTile({
    required this.name,
    required this.position,
    required this.overall,
    required this.morale,
    required this.face,
    required this.fame,
    required this.vocal,
    required this.dance,
    required this.rap,
    required this.imagePath,
    required this.isCenter,
    required this.onTap,
  });

  Widget _skill(String label, int v, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(AppColors.radius),
      ),
      child: Text('$label $v',
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w900, color: color)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
            color: AppColors
                .surface, // Tema rengine duyarlı (Koyuda koyu, açıkta beyaz)
            borderRadius: BorderRadius.circular(AppColors.radius),
            border: Border.all(
                color: isCenter ? AppColors.gold : AppColors.primary, width: 2),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withAlpha(50),
                  blurRadius: 0,
                  offset: const Offset(0, 4))
            ]),
        child: Row(
          children: [
            CharacterAvatar(
              mood: face,
              imagePath: imagePath,
              initial: name,
              size: 58,
              ringGradient:
                  isCenter ? AppColors.goldGradient : AppColors.buttonGradient,
              tint: AppColors.surfaceHigh,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (isCenter)
                        const Padding(
                          padding: EdgeInsets.only(right: 6),
                          child: Icon(Icons.workspace_premium,
                              color: AppColors.gold, size: 18),
                        ),
                      Flexible(
                        child: Text(name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: AppColors.ink)),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                            color: AppColors.gold.withAlpha(40),
                            borderRadius:
                                BorderRadius.circular(AppColors.radius)),
                        child: Row(
                          children: [
                            const Text('🔥', style: TextStyle(fontSize: 12)),
                            const SizedBox(width: 4),
                            Text('$fame',
                                style: const TextStyle(
                                    color: AppColors.gold,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13))
                          ],
                        ),
                      ),
                    ],
                  ),
                  Text('$position${isCenter ? " • Center" : ""}',
                      style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textTertiary,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _skill('V', vocal, AppColors.primary),
                      _skill('D', dance, AppColors.secondary),
                      _skill('R', rap, AppColors.accentBlue),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('$overall OVR',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textTertiary)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.favorite,
                        size: 14, color: AppColors.danger),
                    const SizedBox(width: 4),
                    Text('$morale',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.danger)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

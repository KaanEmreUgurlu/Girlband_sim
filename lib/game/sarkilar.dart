part of '../main.dart';

// ŞARKILAR
class _SongsTab extends ConsumerStatefulWidget {
  const _SongsTab();
  @override
  ConsumerState<_SongsTab> createState() => _SongsTabState();
}

class _SongsTabState extends ConsumerState<_SongsTab> {
  bool _preparing = false;
  int _view = 0; // 0=diskografi, 1=grafik, 2=albümler

  @override
  Widget build(BuildContext context) {
    final dashAsync = ref.watch(groupDashboardProvider);
    final career = ref.watch(activeCareerProvider).value;
    final db = ref.watch(databaseProvider);

    return dashAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Hata: $e')),
      data: (dash) {
        if (dash == null) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Şarkı çıkarmak için önce bir grup kurman gerekiyor.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return Column(
          children: [
            // ── Şarkı çıkarma butonu ─────────────────────────────────────
            Container(
              color: AppColors.primary.withAlpha(22),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Yeni Single',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                        Text(
                          'Güç: ${dash.power}  •  Kimya: ${dash.chem >= 0 ? "+" : ""}${dash.chem}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textTertiary),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    icon: _preparing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator())
                        : const Icon(Icons.music_note),
                    label: const Text('Şarkı Hazırla'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                        foregroundColor: Colors.white),
                    onPressed: (_preparing || career == null)
                        ? null
                        : () async {
                            setState(() => _preparing = true);
                            try {
                              // Cooldown + bütçe kontrolü (ayda 1 şarkı)
                              final mgr = SongManager(db);
                              final costMult = GroupManager.costMultiplierFor(
                                  dash.group.socialFollowers,
                                  dash.group.totalPopularity);
                              final baseCost = (SongManager.releaseCost(
                                          hasMusicVideo: false) *
                                      costMult)
                                  .round();
                              final gate = await mgr.canRelease(
                                  career.id, absMonthOf(career), baseCost);
                              if (!gate.ok) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(gate.reason)));
                                }
                                return;
                              }
                              final data = await mgr.generateSelectionOptions(
                                careerId: career.id,
                                groupPower: dash.power,
                                avgChem: dash.chem,
                              );
                              if (!context.mounted) return;
                              final result =
                                  await showModalBottomSheet<SongReleaseResult>(
                                context: context,
                                isScrollControlled: true,
                                useSafeArea: true,
                                builder: (_) => _SongSelectionSheet(
                                  data: data,
                                  groupId: dash.group.id,
                                  careerId: career.id,
                                  month: career.currentMonth,
                                  absMonth: absMonthOf(career),
                                  groupPower: dash.power,
                                  avgChemistry: dash.chem,
                                  walletBalance:
                                      ref.read(walletProvider).value ?? 0,
                                  costMult: costMult,
                                  db: db,
                                ),
                              );
                              if (result != null && context.mounted) {
                                ref.invalidate(songsProvider);
                                ref.invalidate(chartProvider);
                                ref.invalidate(groupDashboardProvider);
                                ref.invalidate(walletProvider);
                                ref.invalidate(socialPostsProvider);
                                final pos = result.song.currentChartPosition;
                                final isHit =
                                    !result.flopped && pos != null && pos <= 10;
                                final mega = pos == 1;
                                final band = SongManager.qualityBand(
                                    result.finalQuality);
                                final title = isHit
                                    ? (mega
                                        ? '🚀 MEGA HIT! #1'
                                        : '🔥 HIT! #$pos')
                                    : (result.flopped
                                        ? '📉 Flop'
                                        : '🎵 Şarkı Yayında');
                                final body = isHit
                                    ? (mega
                                        ? '"${result.song.title}" listeye 1 numaradan girdi! Efsane bir çıkış!'
                                        : '"${result.song.title}" listeye #$pos\'den girdi! Harika.')
                                    : (result.flopped
                                        ? '"${result.song.title}" listeye giremedi, gelir getirmedi.'
                                        : result.scandalTriggered
                                            ? '"${result.song.title}" yayınlandı! ⚠️ ${result.scandalDesc}'
                                            : '"${result.song.title}" yayınlandı! İlk tepki: ${band.label} ${band.emoji}');
                                // Hit ise konfeti (mega → büyük)
                                if (isHit) {
                                  playConfetti(context, big: mega);
                                }
                                // TEK POP-UP: sonuç + sosyal medya twiti
                                showDialog(
                                  context: context,
                                  builder: (dctx) => AlertDialog(
                                    title: Text(title),
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(body),
                                        if (result.buzzHeadline != null) ...[
                                          const SizedBox(height: 12),
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: AppColors.accentBlue
                                                  .withAlpha(18),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      AppColors.radius),
                                            ),
                                            child: Text(
                                                '🐦 ${result.buzzHeadline}',
                                                style: const TextStyle(
                                                    fontSize: 13)),
                                          ),
                                        ],
                                      ],
                                    ),
                                    actions: [
                                      if (result.buzzHeadline != null)
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(dctx);
                                            Navigator.of(dctx).push(
                                                MaterialPageRoute(
                                                    builder: (_) =>
                                                        const RoomScreen(
                                                            Room.kafe)));
                                          },
                                          child: const Text('Akışı Gör'),
                                        ),
                                      TextButton(
                                          onPressed: () => Navigator.pop(dctx),
                                          child: const Text('Tamam')),
                                    ],
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) setState(() => _preparing = false);
                            }
                          },
                  ),
                ],
              ),
            ),

            // ── Görünüm seçici (Diskografi / Grafik / Albümler) ──────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  _viewTab('Diskografi', 0),
                  const SizedBox(width: 6),
                  _viewTab('Grafik', 1),
                  const SizedBox(width: 6),
                  _viewTab('Albümler', 2),
                ],
              ),
            ),

            // ── Albüm çıkarma butonu (yalnızca Albümler görünümünde) ─────
            if (_view == 2)
              Consumer(builder: (context, ref, _) {
                final count = ref.watch(eligibleSongCountProvider).value ?? 0;
                final canMake = count >= AlbumManager.minTracks;
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.album, size: 18),
                      label: Text(canMake
                          ? 'Albüm Çıkar ($count single hazır)'
                          : 'Albüm için en az ${AlbumManager.minTracks} albümsüz şarkı ($count)'),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: canMake
                              ? AppColors.primary
                              : AppColors.textTertiary,
                          foregroundColor: Colors.white),
                      onPressed: (!canMake || career == null)
                          ? null
                          : () => _albumFlow(context, dash, career, db),
                    ),
                  ),
                );
              }),

            Expanded(
              child: _view == 1
                  ? _ChartView()
                  : _view == 2
                      ? _AlbumsView()
                      : _DiscoView(),
            ),
          ],
        );
      },
    );
  }

  Widget _viewTab(String label, int index) {
    final active = _view == index;
    return Expanded(
      child: PressableScale(
        onTap: () => setState(() => _view = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: active ? AppColors.buttonGradient : null,
            color: active ? null : AppColors.surface,
            borderRadius: BorderRadius.circular(AppColors.radius),
            border: Border.all(
                color: active ? Colors.transparent : AppColors.border,
                width: 1.5),
            boxShadow: active
                ? [
                    BoxShadow(
                        color: AppColors.primary.withAlpha(80),
                        blurRadius: 0,
                        offset: const Offset(0, 3)),
                  ]
                : null,
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : AppColors.textSecondary)),
        ),
      ),
    );
  }

  Future<void> _albumFlow(BuildContext context, GroupDashboard dash,
      PlayerCareer career, AppDatabase db) async {
    final mgr = AlbumManager(db);
    final eligible = await mgr.eligibleSongs(dash.group.id);
    if (eligible.length < AlbumManager.minTracks) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Albüm için en az ${AlbumManager.minTracks} albümsüz şarkı gerek.')));
      }
      return;
    }
    if (!context.mounted) return;

    final result =
        await showDialog<({String title, List<int> ids, String concept})>(
      context: context,
      builder: (dctx) => _AlbumComposerDialog(
        mgr: mgr,
        careerId: career.id,
        groupId: dash.group.id,
        eligible: eligible,
      ),
    );
    if (result == null) return;

    final gate = await mgr.canRelease(career.id, dash.group.id, result.ids);
    if (!gate.ok) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(gate.reason)));
      }
      return;
    }

    final res = await mgr.releaseAlbum(
      careerId: career.id,
      groupId: dash.group.id,
      title: result.title,
      absMonth: absMonthOf(career),
      songIds: result.ids,
      concept: result.concept,
    );
    ref.invalidate(albumsProvider);
    ref.invalidate(eligibleSongCountProvider);
    ref.invalidate(songsProvider);
    ref.invalidate(chartProvider);
    ref.invalidate(groupDashboardProvider);
    ref.invalidate(walletProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            '"${res.album.title}" çıktı! Satış +${fmtCount(res.salesIncome)}₺ • Erişim +${fmtCount(res.popBoost)} • Takipçi +${fmtCount(res.followerGain)}'),
        duration: const Duration(seconds: 4),
      ));
    }
  }
}

// Albüm besteci diyaloğu: şarkı seçimi + konsept + gider/gelir tablosu
class _AlbumComposerDialog extends StatefulWidget {
  final AlbumManager mgr;
  final int careerId;
  final int groupId;
  final List<Song> eligible;
  const _AlbumComposerDialog({
    required this.mgr,
    required this.careerId,
    required this.groupId,
    required this.eligible,
  });

  @override
  State<_AlbumComposerDialog> createState() => _AlbumComposerDialogState();
}

class _AlbumComposerDialogState extends State<_AlbumComposerDialog> {
  final _ctrl = TextEditingController(text: 'Yeni Albüm');
  late Set<int> _selected;
  String _concept = 'standart';
  ({int cost, int salesIncome, int popBoost, int followerGain})? _q;

  @override
  void initState() {
    super.initState();
    // Varsayılan: en kaliteli ilk 5 şarkı seçili
    _selected = widget.eligible.take(5).map((s) => s.id).toSet();
    _refreshQuote();
  }

  Future<void> _refreshQuote() async {
    final q = await widget.mgr
        .quote(widget.careerId, widget.groupId, _selected.toList(), _concept);
    if (mounted) setState(() => _q = q);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q;
    return AlertDialog(
      title: const Text('Albüm Besteci 💿'),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _ctrl,
                maxLength: 24,
                decoration: const InputDecoration(
                    labelText: 'Albüm adı', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              const Text('Konsept',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              Wrap(
                spacing: 6,
                children: AlbumManager.concepts.map((c) {
                  final sel = _concept == c.$1;
                  return ChoiceChip(
                    label: Text(c.$2),
                    selected: sel,
                    onSelected: (_) {
                      setState(() => _concept = c.$1);
                      _refreshQuote();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Text('Şarkılar (${_selected.length} seçili)',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              ...widget.eligible.map((s) {
                final sel = _selected.contains(s.id);
                return CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: sel,
                  title: Text(s.title, style: const TextStyle(fontSize: 13)),
                  subtitle: Text('Kalite ${s.qualityScore ?? 0}',
                      style: const TextStyle(fontSize: 11)),
                  onChanged: (v) {
                    setState(() {
                      if (v == true) {
                        _selected.add(s.id);
                      } else {
                        _selected.remove(s.id);
                      }
                    });
                    _refreshQuote();
                  },
                );
              }),
              const Divider(),
              if (q != null) ...[
                _tableRow(
                    'Üretim Gideri', '-${fmtCount(q.cost)}₺', AppColors.danger),
                _tableRow('Tahmini Satış Geliri',
                    '+${fmtCount(q.salesIncome)}₺', AppColors.success),
                _tableRow(
                    'Net',
                    '${q.salesIncome - q.cost >= 0 ? "+" : ""}${fmtCount(q.salesIncome - q.cost)}₺',
                    q.salesIncome - q.cost >= 0
                        ? AppColors.success
                        : AppColors.danger),
                const SizedBox(height: 4),
                _tableRow(
                    'Erişim', '+${fmtCount(q.popBoost)}', AppColors.primary),
                _tableRow('Takipçi', '+${fmtCount(q.followerGain)}',
                    AppColors.accentBlue),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Vazgeç')),
        ElevatedButton(
          onPressed: (_selected.length < AlbumManager.minTracks ||
                  _ctrl.text.trim().isEmpty)
              ? null
              : () => Navigator.pop(context, (
                    title: _ctrl.text.trim(),
                    ids: _selected.toList(),
                    concept: _concept
                  )),
          child: const Text('Yayınla'),
        ),
      ],
    );
  }

  Widget _tableRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          Text(value,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

// ── Albümler görünümü ──────────────────────────────────────────────────────────
class _AlbumsView extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albumsAsync = ref.watch(albumsProvider);
    return albumsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Hata: $e')),
      data: (albums) {
        if (albums.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                  'Henüz albüm yok.\n3+ single biriktirince albüm yapabilirsin.',
                  textAlign: TextAlign.center),
            ),
          );
        }
        return ListView.builder(
          itemCount: albums.length,
          itemBuilder: (context, i) {
            final a = albums[i];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.surfaceHigh,
                  child: Icon(Icons.album, color: AppColors.primary),
                ),
                title: Text(a.title,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    '${a.trackCount} parça  •  Ort. kalite ${a.avgQuality}  •  Erişim +${fmtCount(a.popBoost)}'),
                trailing: Text(monthYearLabel(a.releaseMonth),
                    style: const TextStyle(
                        color: AppColors.textTertiary, fontSize: 12)),
              ),
            );
          },
        );
      },
    );
  }
}

// ── Şarkı seçim bottom sheet ──────────────────────────────────────────────────
class _SongSelectionSheet extends StatefulWidget {
  final SongSelectionData data;
  final int groupId;
  final int careerId;
  final int month;
  final int absMonth;
  final int groupPower;
  final int avgChemistry;
  final int walletBalance;
  final double costMult;
  final AppDatabase db;

  const _SongSelectionSheet({
    required this.data,
    required this.groupId,
    required this.careerId,
    required this.month,
    required this.absMonth,
    required this.groupPower,
    required this.avgChemistry,
    required this.walletBalance,
    required this.costMult,
    required this.db,
  });

  @override
  State<_SongSelectionSheet> createState() => _SongSelectionSheetState();
}

class _SongSelectionSheetState extends State<_SongSelectionSheet> {
  int _step = 0; // 0=başlık, 1=tür, 2=söz
  TitleOption? _selectedTitle;
  String _selectedGenre = kSongGenres.first;
  LyricOption? _selectedLyric;
  bool _hasMV = false;
  bool _releasing = false;
  ComebackConcept _concept = kComebackConcepts[1]; // varsayılan Girl-Crush

  late final SongManager _mgr = SongManager(widget.db);
  ({double v, double d, double r, double overall})? _disc;

  @override
  void initState() {
    super.initState();
    _mgr.groupDisciplineAvg(widget.groupId).then((d) {
      if (mounted) setState(() => _disc = d);
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppColors.radius)),
        ),
        child: Column(
          children: [
            // Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(AppColors.radius),
                ),
              ),
            ),
            // Adım göstergesi
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  _stepChip(0, 'Başlık'),
                  const SizedBox(width: 6),
                  _stepChip(1, 'Tür'),
                  const SizedBox(width: 6),
                  _stepChip(2, 'Sözler'),
                ],
              ),
            ),
            // ── COMEBACK KONSEPTİ (kalıcı seçim) ──
            Container(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              color: _concept.color.withAlpha(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome,
                          size: 15, color: AppColors.primary),
                      const SizedBox(width: 5),
                      const Text('Comeback Konsepti',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      const Spacer(),
                      Text(_concept.hint,
                          style: const TextStyle(
                              fontSize: 10, color: AppColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: kComebackConcepts.map((c) {
                        final sel = _concept.key == c.key;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: GestureDetector(
                            onTap: () => setState(() => _concept = c),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: sel
                                    ? c.color.withAlpha(45)
                                    : AppColors.surfaceHigh,
                                borderRadius:
                                    BorderRadius.circular(AppColors.radius),
                                border: Border.all(
                                    color: sel ? c.color : AppColors.border,
                                    width: sel ? 2 : 1),
                              ),
                              child: Text(c.label,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: sel ? c.color : AppColors.ink)),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _step == 0
                  ? _TitleStep(
                      titles: widget.data.titles,
                      selected: _selectedTitle,
                      onSelect: (t) => setState(() => _selectedTitle = t),
                      scrollCtrl: scrollCtrl,
                    )
                  : _step == 1
                      ? _GenreStep(
                          selected: _selectedGenre,
                          onSelect: (g) => setState(() => _selectedGenre = g),
                          mgr: _mgr,
                          disc: _disc,
                          month: widget.month,
                          scrollCtrl: scrollCtrl,
                        )
                      : _LyricStep(
                          lyrics: widget.data.lyrics,
                          selected: _selectedLyric,
                          onSelect: (l) => setState(() => _selectedLyric = l),
                          groupPower: widget.groupPower,
                          avgChem: widget.avgChemistry,
                          titleBonus: _selectedTitle?.qualityBonus ?? 0,
                          genre: _selectedGenre,
                          mgr: _mgr,
                          disc: _disc,
                          month: widget.month,
                          hasMV: _hasMV,
                          walletBalance: widget.walletBalance,
                          costMult: widget.costMult,
                          onToggleMV: (v) => setState(() => _hasMV = v),
                          scrollCtrl: scrollCtrl,
                        ),
            ),
            // Alt buton
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: _step < 2
                      ? ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.secondary,
                              foregroundColor: Colors.white),
                          onPressed:
                              _canNext() ? () => setState(() => _step++) : null,
                          child:
                              Text(_step == 0 ? 'Tür Seç →' : 'Sözleri Seç →'),
                        )
                      : ElevatedButton.icon(
                          icon: _releasing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator())
                              : const Icon(Icons.publish),
                          label: const Text('Şarkıyı Yayınla!'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.secondary,
                              foregroundColor: Colors.white),
                          onPressed: (_releasing || _selectedLyric == null)
                              ? null
                              : _release,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _canNext() {
    if (_step == 0) return _selectedTitle != null;
    if (_step == 1) return true; // tür her zaman seçili
    return _selectedLyric != null;
  }

  Future<void> _release() async {
    final cost =
        (SongManager.releaseCost(hasMusicVideo: _hasMV) * widget.costMult)
            .round();
    if (widget.walletBalance < cost) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Yetersiz bütçe (gerekli: $cost₺).')));
      return;
    }
    setState(() => _releasing = true);
    try {
      final result = await _mgr.releaseSong(
        groupId: widget.groupId,
        careerId: widget.careerId,
        title: _selectedTitle!.title,
        genre: _selectedGenre,
        month: widget.month,
        absMonth: widget.absMonth,
        groupPower: widget.groupPower,
        avgChemistry: widget.avgChemistry,
        titleQualityBonus: _selectedTitle!.qualityBonus,
        lyricOption: _selectedLyric!,
        hasMusicVideo: _hasMV,
        conceptQBonus: _concept.qBonus,
        conceptFollMult: _concept.follMult,
        conceptPopMult: _concept.popMult,
        conceptRep: _concept.repBonus,
        conceptScandal: _concept.scandal,
      );
      if (mounted) Navigator.pop(context, result);
    } finally {
      if (mounted) setState(() => _releasing = false);
    }
  }

  Widget _stepChip(int index, String label) {
    final active = _step == index;
    final done = _step > index;
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: done
              ? AppColors.success.withAlpha(28)
              : active
                  ? AppColors.primary.withAlpha(22)
                  : AppColors.surfaceHigh,
          border: Border.all(
              color: done
                  ? AppColors.success
                  : active
                      ? AppColors.secondary
                      : AppColors.surfaceHigh),
          borderRadius: BorderRadius.circular(AppColors.radius),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (done)
              const Icon(Icons.check, size: 14, color: AppColors.success),
            if (!done)
              Text('${index + 1}',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: active
                          ? AppColors.secondary
                          : AppColors.textTertiary)),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.bold : FontWeight.normal,
                    color: done
                        ? AppColors.success
                        : active
                            ? AppColors.secondary
                            : AppColors.textTertiary)),
          ],
        ),
      ),
    );
  }
}

// Adım 1 — Başlık
class _TitleStep extends StatelessWidget {
  final List<TitleOption> titles;
  final TitleOption? selected;
  final void Function(TitleOption) onSelect;
  final ScrollController scrollCtrl;

  const _TitleStep({
    required this.titles,
    required this.selected,
    required this.onSelect,
    required this.scrollCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: scrollCtrl,
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Başlık Seç',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('Başlık, şarkının ilk izlenimini belirler.',
            style: TextStyle(color: AppColors.textTertiary, fontSize: 13)),
        const SizedBox(height: 16),
        ...titles.map((t) {
          final sel = selected == t;
          final bonus = t.qualityBonus;
          final bonusStr = bonus >= 0 ? '+$bonus kalite' : '$bonus kalite';
          return GestureDetector(
            onTap: () => onSelect(t),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color:
                    sel ? AppColors.primary.withAlpha(22) : AppColors.surface,
                border: Border.all(
                    color: sel ? AppColors.secondary : AppColors.surfaceHigh,
                    width: sel ? 2 : 1),
                borderRadius: BorderRadius.circular(AppColors.radius),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.title,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(t.hint,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textTertiary)),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: bonus > 0
                          ? AppColors.success.withAlpha(28)
                          : bonus < 0
                              ? AppColors.danger.withAlpha(28)
                              : AppColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(AppColors.radius),
                    ),
                    child: Text(bonusStr,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: bonus > 0
                                ? AppColors.success
                                : bonus < 0
                                    ? AppColors.danger
                                    : AppColors.textTertiary)),
                  ),
                  if (sel)
                    const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child:
                          Icon(Icons.check_circle, color: AppColors.secondary),
                    ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

// Adım 2 — Tür (grup yatkınlığı + sezon ipuçlarıyla)
class _GenreStep extends StatelessWidget {
  final String selected;
  final void Function(String) onSelect;
  final SongManager mgr;
  final ({double v, double d, double r, double overall})? disc;
  final int month;
  final ScrollController scrollCtrl;

  const _GenreStep({
    required this.selected,
    required this.onSelect,
    required this.mgr,
    required this.disc,
    required this.month,
    required this.scrollCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: scrollCtrl,
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Müzik Türü',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text(
            'Grubunuzun yeteneklerine ve mevsime uygun tür seçin. Uygun olmayan tür daha az dinlenir.',
            style: TextStyle(color: AppColors.textTertiary, fontSize: 13)),
        const SizedBox(height: 16),
        ...kSongGenres.map((g) {
          final sel = selected == g;
          final fit = disc == null ? 0.0 : mgr.genreFit(disc!, g);
          final season = mgr.seasonFit(g, month);
          final fitInfo = _fitLabel(fit);
          return GestureDetector(
            onTap: () => onSelect(g),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:
                    sel ? AppColors.primary.withAlpha(22) : AppColors.surface,
                border: Border.all(
                    color: sel ? AppColors.secondary : AppColors.surfaceHigh,
                    width: sel ? 2 : 1),
                borderRadius: BorderRadius.circular(AppColors.radius),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(g,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _chip(disc == null ? '...' : fitInfo.label,
                                fitInfo.color),
                            if (season > 0)
                              _chip('Sezona uygun', AppColors.accentCyan),
                            if (season < 0) _chip('Sezon dışı', AppColors.gold),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (sel)
                    const Icon(Icons.check_circle, color: AppColors.secondary),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  ({String label, Color color}) _fitLabel(double fit) {
    if (fit >= 6) {
      return (label: 'Grubunuza çok uygun', color: AppColors.success);
    }
    if (fit >= 0) return (label: 'Uygun', color: AppColors.success);
    if (fit >= -8) return (label: 'Zorlayıcı', color: AppColors.gold);
    return (label: 'Uygun değil', color: AppColors.danger);
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: color.withAlpha(90)),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

// Adım 3 — Söz seçimi (gizli kalite bandı + klip seçeneği)
class _LyricStep extends StatelessWidget {
  final List<LyricOption> lyrics;
  final LyricOption? selected;
  final void Function(LyricOption) onSelect;
  final int groupPower;
  final int avgChem;
  final int titleBonus;
  final String genre;
  final SongManager mgr;
  final ({double v, double d, double r, double overall})? disc;
  final int month;
  final bool hasMV;
  final int walletBalance;
  final double costMult;
  final void Function(bool) onToggleMV;
  final ScrollController scrollCtrl;

  const _LyricStep({
    required this.lyrics,
    required this.selected,
    required this.onSelect,
    required this.groupPower,
    required this.avgChem,
    required this.titleBonus,
    required this.genre,
    required this.mgr,
    required this.disc,
    required this.costMult,
    required this.month,
    required this.hasMV,
    required this.walletBalance,
    required this.onToggleMV,
    required this.scrollCtrl,
  });

  @override
  Widget build(BuildContext context) {
    final gFit = disc == null ? 0.0 : mgr.genreFit(disc!, genre);
    final sFit = mgr.seasonFit(genre, month);
    final mvBonus = hasMV ? 7 : 0;
    // Tahmini taban (gizli sayı; sadece banda çevrilecek)
    final estBase =
        groupPower * 0.6 + avgChem * 0.4 + titleBonus + gFit + sFit + mvBonus;
    final cost =
        (SongManager.releaseCost(hasMusicVideo: hasMV) * costMult).round();

    return ListView(
      controller: scrollCtrl,
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Şarkı Sözleri',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text(
            'Kesin kalite gizli — sadece tahmini bir izlenim görürsün. Tutup tutmayacağı çıkıştan sonra belli olur.',
            style: TextStyle(color: AppColors.textTertiary, fontSize: 12)),
        const SizedBox(height: 12),

        // Klip seçeneği
        Container(
          decoration: BoxDecoration(
            color: hasMV
                ? (AppColors.primary.withAlpha(80))
                : AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(AppColors.radius),
            border: Border.all(
                color: hasMV ? AppColors.primary : AppColors.surfaceHigh),
          ),
          child: SwitchListTile(
            value: hasMV,
            onChanged: onToggleMV,
            activeThumbColor: AppColors.primary,
            title: const Text('Klip çek (+kalite, +erişim)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            subtitle: Text(
                'Klipli daha pahalı ama daha çok dinlenir.\nMaliyet: ${(SongManager.baseReleaseCost * costMult).round()}₺ + ${(SongManager.musicVideoCost * costMult).round()}₺ klip'
                '${costMult > 1.01 ? '\n(Prestij Vergisi ×${costMult.toStringAsFixed(1)} dahil)' : ''}'),
            secondary: Icon(Icons.movie,
                color: hasMV ? AppColors.primary : AppColors.textTertiary),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.payments, size: 16, color: AppColors.success),
            const SizedBox(width: 4),
            Text('Toplam maliyet: $cost₺',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const Spacer(),
            Text('Kasa: $walletBalance₺',
                style: TextStyle(
                    color: walletBalance >= cost
                        ? AppColors.textTertiary
                        : AppColors.danger,
                    fontSize: 12)),
          ],
        ),
        const Divider(height: 24),

        ...lyrics.map((l) {
          final sel = selected == l;
          final est = (estBase + l.qualityBonus).round().clamp(1, 100);
          final band = SongManager.qualityBand(est);
          final driftLabel = l.driftPerMonth <= 2
              ? 'Uzun ömürlü'
              : l.driftPerMonth <= 4
                  ? 'Normal ömür'
                  : l.driftPerMonth <= 5
                      ? 'Kısa ömürlü'
                      : 'Çok kısa ömürlü';

          return GestureDetector(
            onTap: () => onSelect(l),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: sel ? l.color.withAlpha(25) : AppColors.surface,
                border: Border.all(
                    color: sel ? l.color : AppColors.surfaceHigh,
                    width: sel ? 2 : 1),
                borderRadius: BorderRadius.circular(AppColors.radius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(l.icon, color: l.color, size: 20),
                      const SizedBox(width: 8),
                      Text(l.profile,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: l.color)),
                      if (l.coachRecommended)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceHigh,
                            borderRadius:
                                BorderRadius.circular(AppColors.radius),
                          ),
                          child: const Text('Koç tavsiyesi',
                              style: TextStyle(
                                  fontSize: 10, color: AppColors.gold)),
                        ),
                      if (l.isRisky)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withAlpha(28),
                            borderRadius:
                                BorderRadius.circular(AppColors.radius),
                          ),
                          child: const Text('Riskli',
                              style: TextStyle(
                                  fontSize: 10, color: AppColors.danger)),
                        ),
                      const Spacer(),
                      if (sel)
                        Icon(Icons.check_circle, color: l.color, size: 20),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(l.description,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textTertiary)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      // GİZLİ KALİTE → sadece band
                      _tag('Tahmin: ${band.label} ${band.emoji}',
                          AppColors.textTertiary),
                      _tag(driftLabel, AppColors.accentCyan),
                      _tag(
                          'Skandal: %${(l.scandalChance * 100).round()}',
                          l.scandalChance > 0.3
                              ? AppColors.danger
                              : AppColors.gold),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

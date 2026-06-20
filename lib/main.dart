// Öğrenci No: 202313171033
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;

import 'providers/database_provider.dart';
import 'providers/career_controller.dart';
import 'data/database/app_database.dart';
import 'domain/game_logic/group_manager.dart';
import 'domain/game_logic/song_manager.dart';
import 'domain/game_logic/event_engine.dart';
import 'domain/game_logic/pr_manager.dart';
import 'domain/game_logic/concert_manager.dart';
import 'domain/game_logic/album_manager.dart';
import 'domain/game_logic/game_clock.dart';

// --- ELEME AKIŞI ---
// 50 adaydan 20 zorunlu seçim → her ay max 2 eleme → 6 kişide grup kurulur.
const int kRecruitTarget = 20;
const int kGroupSize = 6;
const int kElimPerMonth = 2;

// Bu ay kaç idol elendi (ay başında sıfırlanır)
final eliminatedThisMonthProvider =
    StateProvider.autoDispose<int>((ref) => 0);

// --- ŞARKI TÜRLERİ ---
const List<String> kSongGenres = [
  'K-Pop', 'Ballad', 'R&B', 'Dance', 'Hip-Hop',
  'Pop', 'Synth-Pop', 'EDM',
];

// Mutlak ay/hafta yardımcıları (cooldown ve chart seed için)
int absMonthOf(PlayerCareer c) => (c.currentYear - 1) * 12 + c.currentMonth;
int absWeekOf(PlayerCareer c) => (absMonthOf(c) - 1) * 4 + c.currentWeek;

// --- VERİ PROVIDER'LARI ---
final walletProvider = FutureProvider.autoDispose<int>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return 0;
  final w = await (db.select(db.currencyWallets)
        ..where((t) => t.careerId.equals(career.id)))
      .getSingleOrNull();
  return w?.fanPoints ?? 0;
});

final traineeCampProvider =
    FutureProvider.autoDispose<List<GeneratedCharacter>>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return [];

  final myIdols = await (db.select(db.playerIdols)
        ..where((t) => t.careerId.equals(career.id)))
      .get();
  final hiredCharIds = myIdols.map((i) => i.characterId).toSet();

  // Sadece müsait adaylar (başka ajansa gidenler 'left' → görünmez)
  final all = await (db.select(db.generatedCharacters)
        ..where((t) =>
            t.careerId.equals(career.id) &
            t.recruitStatus.equals('available')))
      .get();
  final pool = all.where((t) => !hiredCharIds.contains(t.id)).toList();
  // Popüler adaylar üstte (cazip fırsatlar görünür olsun)
  pool.sort((a, b) => b.startingFame.compareTo(a.startingFame));
  return pool;
});

final myInventoryProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return [];

  final query = db.select(db.playerIdols).join([
    drift.innerJoin(db.generatedCharacters,
        db.generatedCharacters.id.equalsExp(db.playerIdols.characterId))
  ])
    ..where(db.playerIdols.careerId.equals(career.id) &
        db.playerIdols.status.equals('active'));

  final result = await query.get();
  return result
      .map((row) => {
            'idol': row.readTable(db.playerIdols),
            'character': row.readTable(db.generatedCharacters),
          })
      .toList();
});

final coachPoolProvider =
    FutureProvider.autoDispose<List<Coach>>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return [];
  return await (db.select(db.coaches)
        ..where((t) => t.careerId.equals(career.id))
        ..orderBy([
          (t) => drift.OrderingTerm(expression: t.discipline),
          (t) => drift.OrderingTerm(expression: t.monthlySalary),
        ]))
      .get();
});

// Grup panosu için toplu veri
class GroupDashboard {
  final Group group;
  final List<({PlayerIdol idol, GeneratedCharacter char, String position})>
      members;
  final int power;
  final int chem;
  final String rivalName;
  final int rivalPop;
  GroupDashboard({
    required this.group,
    required this.members,
    required this.power,
    required this.chem,
    required this.rivalName,
    required this.rivalPop,
  });
}

final groupDashboardProvider =
    FutureProvider.autoDispose<GroupDashboard?>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return null;

  final gm = GroupManager(db);
  final g = await gm.getActiveGroup(career.id);
  if (g == null) return null;

  final members = await gm.membersFull(g.id);
  final ids = members.map((m) => m.idol.id).toList();
  final power = members.isEmpty
      ? 0
      : (members
                  .map((m) => gm.memberOverall(m.idol, m.char))
                  .fold<int>(0, (s, o) => s + o) /
              members.length)
          .round();
  final chem = await gm.avgChemistryForIds(ids);
  final rival = await gm.rivalStatusAt(absMonthOf(career));

  return GroupDashboard(
    group: g,
    members: members,
    power: power,
    chem: chem,
    rivalName: rival.name,
    rivalPop: rival.popularity,
  );
});

/// Hafif kontrol: aktif grup var mı? Kamp/Şirket kilidi için kullanılır.
final hasActiveGroupProvider = FutureProvider.autoDispose<bool>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return false;
  final g = await (db.select(db.groups)
        ..where((t) =>
            t.careerId.equals(career.id) & t.status.equals('active'))
        ..limit(1))
      .getSingleOrNull();
  return g != null;
});

final songsProvider = FutureProvider.autoDispose<List<Song>>((ref) async {
  final db = ref.watch(databaseProvider);
  final dash = ref.watch(groupDashboardProvider).value;
  if (dash == null) return [];
  return SongManager(db).getSongsForGroup(dash.group.id);
});

// Albümler + albüme girmemiş ("single") şarkı sayısı
final albumsProvider = FutureProvider.autoDispose<List<Album>>((ref) async {
  final db = ref.watch(databaseProvider);
  final dash = ref.watch(groupDashboardProvider).value;
  if (dash == null) return [];
  return AlbumManager(db).getAlbums(dash.group.id);
});

final eligibleSongCountProvider =
    FutureProvider.autoDispose<int>((ref) async {
  final db = ref.watch(databaseProvider);
  final dash = ref.watch(groupDashboardProvider).value;
  if (dash == null) return 0;
  final songs = await AlbumManager(db).eligibleSongs(dash.group.id);
  return songs.length;
});

final chartProvider =
    FutureProvider.autoDispose<List<ChartEntry>>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return [];
  return SongManager(db)
      .generateChartEntries(career.id, absMonthOf(career), absWeekOf(career));
});

// Üyeler & İlişkiler ekranı için toplu veri
class MemberRelations {
  final List<({PlayerIdol idol, GeneratedCharacter char, String position, int fame})> members;
  final Map<String, int> chem; // 'minId_maxId' -> skor
  final int centerIdolId;
  MemberRelations(this.members, this.chem, this.centerIdolId);
}

String _chemKey(int a, int b) => a < b ? '${a}_$b' : '${b}_$a';

final memberRelationsProvider =
    FutureProvider.autoDispose<MemberRelations?>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return null;
  final gm = GroupManager(db);
  final g = await gm.getActiveGroup(career.id);
  if (g == null) return null;

  final raw = await gm.membersFull(g.id);
  if (raw.isEmpty) return null;

  final members = raw
      .map((m) => (
            idol: m.idol,
            char: m.char,
            position: m.position,
            fame: m.char.startingFame + m.idol.popularityBonus,
          ))
      .toList()
    ..sort((a, b) => b.fame.compareTo(a.fame));

  final ids = members.map((m) => m.idol.id).toList();
  final rels = await (db.select(db.chemistryRelations)
        ..where((t) => t.idolAId.isIn(ids) & t.idolBId.isIn(ids)))
      .get();
  final chem = <String, int>{
    for (final r in rels) _chemKey(r.idolAId, r.idolBId): r.chemistryScore
  };

  return MemberRelations(members, chem, members.first.idol.id);
});

// Yedek idoller: şirkette aktif olup grupta olmayan idoller (kadro yönetimi)
final benchIdolsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return [];
  final gm = GroupManager(db);
  final g = await gm.getActiveGroup(career.id);
  if (g == null) return [];

  // Gruptaki aktif idol id'leri
  final inGroup = await (db.select(db.groupMembers)
        ..where((t) => t.groupId.equals(g.id) & t.leaveMonth.isNull()))
      .get();
  final inGroupIds = inGroup.map((m) => m.idolId).toSet();

  // Şirketteki aktif idoller + karakterleri
  final rows = await (db.select(db.playerIdols).join([
    drift.innerJoin(db.generatedCharacters,
        db.generatedCharacters.id.equalsExp(db.playerIdols.characterId)),
  ])
        ..where(db.playerIdols.careerId.equals(career.id) &
            db.playerIdols.status.equals('active')))
      .get();

  return rows
      .where((r) => !inGroupIds.contains(r.readTable(db.playerIdols).id))
      .map((r) => {
            'idol': r.readTable(db.playerIdols),
            'character': r.readTable(db.generatedCharacters),
          })
      .toList();
});

// Bekleyen karar olayları (sosyal sekmesi + appbar rozeti)
final pendingEventsProvider =
    FutureProvider.autoDispose<List<Event>>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return [];
  return (db.select(db.events)
        ..where((t) =>
            t.careerId.equals(career.id) &
            t.requiresDecision.equals(true) &
            t.resolved.equals(false))
        ..orderBy([(t) => drift.OrderingTerm.desc(t.id)]))
      .get();
});

// Tüm olay akışı (haber + çözülmüş olaylar)
final eventFeedProvider =
    FutureProvider.autoDispose<List<Event>>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return [];
  return (db.select(db.events)
        ..where((t) => t.careerId.equals(career.id))
        ..orderBy([(t) => drift.OrderingTerm.desc(t.id)])
        ..limit(50))
      .get();
});

// Konser/tur uygunluğu
final concertEligibilityProvider =
    FutureProvider.autoDispose<ConcertEligibility?>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return null;
  return ConcertManager(db).checkEligibility(career.id);
});

String _phaseLabel(String phase, int companyCount) {
  switch (phase) {
    case 'recruiting':
      return 'Seçmeler: $companyCount/$kRecruitTarget';
    case 'elimination':
      return 'Eleme: $companyCount → $kGroupSize';
    default:
      return 'Şirket: $companyCount';
  }
}

String positionTr(String p) {
  switch (p) {
    case 'leader':
      return 'Lider';
    case 'main_vocal':
      return 'Ana Vokal';
    case 'lead_dancer':
      return 'Lider Dansçı';
    case 'rapper':
      return 'Rapçi';
    case 'visual':
      return 'Visual';
    default:
      return 'Üye';
  }
}

// Oyun içinde miyiz (true) yoksa ana menüde mi (false)?
final inGameProvider = StateProvider<bool>((ref) => false);
// Ses ayarı (şimdilik placeholder — gerçek ses yok)
final soundEnabledProvider = StateProvider<bool>((ref) => true);

// Kariyer geçmişi
final careerHistoryProvider =
    FutureProvider.autoDispose<List<CareerHistory>>((ref) async {
  final db = ref.watch(databaseProvider);
  return (db.select(db.careerHistories)
        ..orderBy([(t) => drift.OrderingTerm.desc(t.careerNumber)]))
      .get();
});

void main() {
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Girlband Sim',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.pink)),
      home: const RootScreen(),
    );
  }
}

// Ana menü ↔ oyun yönlendiricisi
class RootScreen extends ConsumerWidget {
  const RootScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inGame = ref.watch(inGameProvider);
    return inGame ? const DashboardScreen() : const MainMenuScreen();
  }
}

String discTr(String d) {
  switch (d) {
    case 'vocal':
      return 'Vokal';
    case 'dance':
      return 'Dans';
    case 'rap':
      return 'Rap';
    default:
      return d;
  }
}

// Gizli seçme puanını harf notuna çevirir (kesin sayı gösterilmez).
({String letter, Color color}) auditionGrade(int score) {
  if (score >= 90) return (letter: 'S', color: Colors.purple);
  if (score >= 80) return (letter: 'A', color: Colors.red);
  if (score >= 70) return (letter: 'B', color: Colors.deepOrange);
  if (score >= 60) return (letter: 'C', color: Colors.orange);
  if (score >= 50) return (letter: 'D', color: Colors.blueGrey);
  return (letter: 'F', color: Colors.grey);
}

// İlişki skorunu etiket + renge çevirir.
({String label, Color color}) relationshipStyle(int score) {
  if (score >= 60) return (label: 'Can dostu', color: Colors.green);
  if (score >= 30) return (label: 'Yakın', color: Colors.lightGreen);
  if (score > -30) return (label: 'Nötr', color: Colors.blueGrey);
  if (score > -60) return (label: 'Gergin', color: Colors.orange);
  return (label: 'Düşman', color: Colors.red);
}

// Bir idolün diğer şirket üyeleriyle kimyasını yükler.
Future<List<({String name, int score})>> loadChemistryFor(
    AppDatabase db, int idolId) async {
  final rels = await (db.select(db.chemistryRelations)
        ..where((t) => t.idolAId.equals(idolId) | t.idolBId.equals(idolId)))
      .get();

  final out = <({String name, int score})>[];
  for (final r in rels) {
    final otherId = r.idolAId == idolId ? r.idolBId : r.idolAId;
    final row = await (db.select(db.playerIdols).join([
      drift.innerJoin(db.generatedCharacters,
          db.generatedCharacters.id.equalsExp(db.playerIdols.characterId))
    ])
          ..where(db.playerIdols.id.equals(otherId)))
        .getSingleOrNull();
    if (row == null) continue;
    final ch = row.readTable(db.generatedCharacters);
    out.add((name: ch.name, score: r.chemistryScore));
  }
  out.sort((a, b) => b.score.compareTo(a.score));
  return out;
}

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final careerState = ref.watch(activeCareerProvider);

    return careerState.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, stack) => Scaffold(body: Center(child: Text('Hata: $err'))),
      data: (career) {
        if (career == null) {
          // Kariyer bitti (grup dağıldı vb.) → ana menüye dön
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Bu kariyer sona erdi.',
                      style: TextStyle(fontSize: 16)),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.home),
                    label: const Text('Ana Menü'),
                    onPressed: () =>
                        ref.read(inGameProvider.notifier).state = false,
                  ),
                ],
              ),
            ),
          );
        }
        return _GameScaffold(career: career);
      },
    );
  }
}

class _GameScaffold extends ConsumerWidget {
  final PlayerCareer career;
  const _GameScaffold({required this.career});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider).value ?? 0;
    final companyCount = ref.watch(myInventoryProvider).value?.length ?? 0;
    final season = seasonForMonth(career.currentMonth);

    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.pink.shade200,
          leading: Builder(
            builder: (ctx) => IconButton(
              icon: const Icon(Icons.home),
              tooltip: 'Ana Menü',
              onPressed: () =>
                  ref.read(inGameProvider.notifier).state = false,
            ),
          ),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(career.agencyName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18)),
              ),
              Row(
                children: [
                  const Icon(Icons.account_balance_wallet, size: 18),
                  const SizedBox(width: 4),
                  Text('$wallet ₺',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
          actions: [
            // Bekleyen karar rozeti
            Builder(
              builder: (ctx) {
                final pending =
                    ref.watch(pendingEventsProvider).value?.length ?? 0;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications),
                      tooltip: 'Olaylar',
                      onPressed: () => DefaultTabController.of(ctx).animateTo(5),
                    ),
                    if (pending > 0)
                      Positioned(
                        right: 6,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                              color: Colors.red, shape: BoxShape.circle),
                          constraints:
                              const BoxConstraints(minWidth: 18, minHeight: 18),
                          child: Text('$pending',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ),
                  ],
                );
              },
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.fast_forward),
                tooltip: 'Sonraki Hafta',
                onPressed: () async {
                  // ctx, DefaultTabController'ın ALTINDA → animateTo güvenli
                  final tabController = DefaultTabController.of(ctx);
                  final messenger = ScaffoldMessenger.of(ctx);
                  messenger.showSnackBar(const SnackBar(
                    content: Text('Hafta ilerliyor...'),
                    duration: Duration(seconds: 60),
                  ));

                  final report =
                      await ref.read(activeCareerProvider.notifier).nextWeek();
                  messenger.clearSnackBars();

                  // Ay sınırında eleme hakkı tazelenir
                  if (report?.isNewMonth ?? false) {
                    ref.read(eliminatedThisMonthProvider.notifier).state = 0;
                  }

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

                  if (report != null && ctx.mounted) {
                    if (report.groupDisbanded) {
                      showDialog(
                        context: ctx,
                        builder: (dctx) => AlertDialog(
                          title: const Text('🔴 Grup Dağıldı!',
                              style: TextStyle(color: Colors.red)),
                          content: const Text(
                              'Grup ayakta kalamadı (maaş borcu, üye kaçışı ya da skandal). '
                              'Kariyer sona erdi.\n\nAna menüden yeni bir kariyer başlatabilirsin.'),
                          actions: [
                            TextButton(
                              onPressed: () {
                                // _GameScaffold'un ref'i bu noktada yok olmuş
                                // olabilir (kariyer null oldu). Container'ı
                                // dialog context'inden al → güvenli.
                                final container = ProviderScope.containerOf(
                                    dctx,
                                    listen: false);
                                Navigator.pop(dctx);
                                container
                                    .read(inGameProvider.notifier)
                                    .state = false;
                              },
                              child: const Text('Ana Menü'),
                            ),
                          ],
                        ),
                      );
                      return;
                    }

                    // Yıl sonu ödül kutlaması
                    if (report.awardWon) {
                      showDialog(
                        context: ctx,
                        builder: (dctx) => AlertDialog(
                          title: const Text('🏆 YILIN GRUBU!',
                              style: TextStyle(color: Colors.amber)),
                          content: const Text(
                              'Tebrikler! Grubun yılın en iyisi seçildi.\n\n'
                              'Popülarite +300K • Takipçi +50K • İtibar +10 • Moral +8'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dctx),
                              child: const Text('Harika!'),
                            ),
                          ],
                        ),
                      );
                    }

                    // Üye ayrılma uyarısı (kritik)
                    if (report.departedMembers.isNotEmpty) {
                      showDialog(
                        context: ctx,
                        builder: (dctx) => AlertDialog(
                          title: const Text('💔 Üye Ayrıldı'),
                          content: Text(
                              '${report.departedMembers.join(", ")} sadakatini yitirerek gruptan ayrıldı.'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dctx),
                              child: const Text('Tamam'),
                            ),
                          ],
                        ),
                      );
                    }

                    final pendingStr = report.pendingDecisions > 0
                        ? ' 🔔 ${report.pendingDecisions} karar bekliyor'
                        : '';

                    String msg;
                    if (report.isNewMonth) {
                      // Ay sınırı: ekonomi raporu
                      final quit = report.quitCoaches.isEmpty
                          ? ''
                          : ' | Ayrılan koç: ${report.quitCoaches.join(", ")}';
                      final incomeLabel =
                          report.isStreamIncome ? 'Stream' : 'Yayın';
                      final debtStr = report.idolSalaryDebt > 0
                          ? ' ⚠️ Borç: ${report.idolSalaryDebt}₺'
                          : '';
                      final idolStr = report.idolSalaryPaid > 0
                          ? ' • Idol: -${report.idolSalaryPaid}₺'
                          : '';
                      msg =
                          '🗓️ Yeni ay! $incomeLabel: +${report.broadcastIncome}₺ • Koç: -${report.totalSalaryPaid}₺$idolStr$debtStr • Kasa: ${report.endingBalance}₺$quit$pendingStr';
                    } else {
                      // Normal hafta: kısa özet
                      final headline = report.eventHeadlines.isNotEmpty
                          ? report.eventHeadlines.first
                          : 'Sakin bir hafta.';
                      msg = '$headline$pendingStr';
                    }

                    messenger.showSnackBar(SnackBar(
                      content: Text(msg),
                      duration: const Duration(seconds: 4),
                      action: report.pendingDecisions > 0
                          ? SnackBarAction(
                              label: 'GÖR',
                              onPressed: () => tabController.animateTo(5),
                            )
                          : null,
                    ));
                  }
                },
              ),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(icon: Icon(Icons.gite), text: 'Kamp'),
              Tab(icon: Icon(Icons.star), text: 'Şirketim'),
              Tab(icon: Icon(Icons.school), text: 'Koçlar'),
              Tab(icon: Icon(Icons.groups), text: 'Grup'),
              Tab(icon: Icon(Icons.music_note), text: 'Şarkılar'),
              Tab(icon: Icon(Icons.campaign), text: 'Sosyal'),
            ],
          ),
        ),
        body: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              color: Colors.pink.shade50,
              width: double.infinity,
              child: Text(
                'Yıl ${career.currentYear} • Ay ${career.currentMonth} • Hafta ${career.currentWeek}'
                '   |   ${seasonLabel(season)}   |   ${_phaseLabel(career.phase, companyCount)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const Expanded(
              child: TabBarView(
                children: [
                  _CampTab(),
                  _CompanyTab(),
                  _CoachesTab(),
                  _GroupTab(),
                  _SongsTab(),
                  _SocialTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Grup kurulunca kilitli sekme ──────────────────────────────────────────
Widget _lockedByGroup(String message) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock, size: 56, color: Colors.grey),
          const SizedBox(height: 16),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: Colors.grey)),
        ],
      ),
    ),
  );
}

// ============ SEKME 1: SEÇMELER → ELEME ============
class _CampTab extends ConsumerWidget {
  const _CampTab();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final career = ref.watch(activeCareerProvider).value;
    if (career == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (career.phase == 'debuted') {
      return _lockedByGroup(
          'Grup kuruldu.\nIdollerini Koçlar sekmesinden geliştirmeye devam edebilirsin.');
    }
    if (career.phase == 'elimination') {
      return const _EliminationView();
    }
    return const _RecruitView();
  }
}

// ── Seçmeler: 50 adaydan 20 zorunlu seçim ──
class _RecruitView extends ConsumerWidget {
  const _RecruitView();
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
              color: Colors.green.shade50,
              child: Text(
                'Seçmeler: 50 aday arasından $kRecruitTarget kişi seç. '
                'Kalan: $remaining ($companyCount/$kRecruitTarget). '
                '$kRecruitTarget olunca eleme aşaması başlar.',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
            ),
            Expanded(
              child: trainees.isEmpty
                  ? const Center(child: Text('Kampta aday kalmadı.'))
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
                            leading: CircleAvatar(
                              backgroundColor: grade.color,
                              child: Text(grade.letter,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18)),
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
                                _fameBadge(c.startingFame),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('İddia: ${c.claimedRole}',
                                    style: const TextStyle(
                                        color: Colors.indigo,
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
                                            color: Colors.deepOrange,
                                            fontWeight: FontWeight.w600)),
                                  ),
                              ],
                            ),
                            trailing: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      full ? Colors.grey : Colors.green),
                              onPressed: full || career == null
                                  ? null
                                  : () async {
                                      await db.into(db.playerIdols).insert(
                                            PlayerIdolsCompanion.insert(
                                              careerId: career.id,
                                              characterId: c.id,
                                              recruitedMonth:
                                                  career.currentMonth,
                                            ),
                                          );
                                      // 20'ye ulaştıysa eleme aşamasına geç
                                      if (companyCount + 1 >= kRecruitTarget) {
                                        await (db.update(db.playerCareers)
                                              ..where((t) =>
                                                  t.id.equals(career.id)))
                                            .write(const PlayerCareersCompanion(
                                                phase:
                                                    drift.Value('elimination')));
                                        ref.invalidate(activeCareerProvider);
                                      }
                                      ref.invalidate(traineeCampProvider);
                                      ref.invalidate(myInventoryProvider);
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
    final elimThisMonth = ref.watch(eliminatedThisMonthProvider);
    final db = ref.watch(databaseProvider);

    return invAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('Hata: $e')),
      data: (idols) {
        final count = idols.length;
        // 6'ya inildi → grup kurmaya hazır
        if (count <= kGroupSize) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.celebration,
                      size: 56, color: Colors.pink),
                  const SizedBox(height: 12),
                  Text(
                      'Eleme tamam! $count kişi kaldı.\n"Grup" sekmesinden grubunu kurabilirsin.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15)),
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
              color: Colors.orange.shade50,
              child: Text(
                'ELEME — kadroyu $kGroupSize kişiye indir. '
                'Kalan: $count → $kGroupSize. Bu ay elenen: $elimThisMonth/$kElimPerMonth. '
                '${canElim ? "En az gelişen üstte. Ay ilerledikçe eğitimle ayrışırlar." : "Bu ayki eleme hakkın doldu — sonraki aya geç."}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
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
                    margin: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    color: isLeast ? Colors.red.shade50 : null,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isLeast
                            ? Colors.red.shade200
                            : Colors.green.shade100,
                        child: Text('+$growth',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12)),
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
                            foregroundColor: Colors.red,
                            side: BorderSide(
                                color: canElim
                                    ? Colors.red
                                    : Colors.grey.shade300)),
                        onPressed: !canElim || career == null
                            ? null
                            : () async {
                                await GroupManager(db).eliminateIdol(idol.id);
                                ref.read(eliminatedThisMonthProvider.notifier)
                                    .state = elimThisMonth + 1;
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

// ============ SEKME 2: ŞİRKETİM (efektif yetenekler, sis perdesi) ============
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
          'Grup debüt yaptıktan sonra şirket yönetim paneli kapanır.\nIdollerini Koçlar sekmesinden geliştirmeye devam edebilirsin.');
    }
    final invAsync = ref.watch(myInventoryProvider);
    return invAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('Hata: $e')),
      data: (idols) {
        if (idols.isEmpty) {
          return const Center(child: Text('Henüz şirkette kimse yok.'));
        }
        return ListView.builder(
          itemCount: idols.length,
          itemBuilder: (context, i) {
            final idol = idols[i]['idol'] as PlayerIdol;
            final c = idols[i]['character'] as GeneratedCharacter;

            // Efektif güncel = temel + eğitim bonusu
            final v = c.isVocalRevealed
                ? '${c.vocalSkill + idol.vocalBonus}'
                : '???';
            final d = c.isDanceRevealed
                ? '${c.danceSkill + idol.danceBonus}'
                : '???';
            final r =
                c.isRapRevealed ? '${c.rapSkill + idol.rapBonus}' : '???';

            final allRevealed =
                c.isVocalRevealed && c.isDanceRevealed && c.isRapRevealed;

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.star)),
                title: Text(c.name,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    'Vokal: $v   Dans: $d   Rap: $r\nRuh: ${idol.mood}  Yorgunluk: ${idol.fatigue}'),
                isThreeLine: true,
                trailing: Text(
                  allRevealed ? c.rarity.toUpperCase() : '???',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.purple),
                ),
                onTap: () => _showIdolDetailSheet(context, ref, idol.id, c),
              ),
            );
          },
        );
      },
    );
  }
}

// Bir idolün kimya ilişkilerini alttan açılan panelde gösterir.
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
                      width: 40, height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  Text(c.name,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                  if (c.specialTrait != null)
                    Text('Özellik: ${c.specialTrait}',
                        style: const TextStyle(
                            color: Colors.deepPurple, fontSize: 12)),
                  const SizedBox(height: 14),

                  // ── Big5 kişilik profili ──
                  const Text('Kişilik (Big5)',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  _Big5Bars(c),
                  const SizedBox(height: 16),

                  // ── Kimya ──
                  const Text('Kimya İlişkileri',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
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
                        leading: CircleAvatar(
                            radius: 6, backgroundColor: st.color),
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

// ============ SEKME 3: KOÇLAR (tut/bırak) ============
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
          return const Center(child: Text('Koç havuzu boş.'));
        }
        final hired = coaches.where((c) => c.isHired);
        final totalSalary =
            hired.fold<int>(0, (s, c) => s + c.monthlySalary);

        return Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              color: Colors.amber.shade50,
              child: Text(
                'Tutulan koç: ${hired.length}  •  Aylık maaş gideri: $totalSalary ₺',
                style: const TextStyle(fontWeight: FontWeight.bold),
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
                    color: coach.isHired ? Colors.green.shade50 : Colors.white,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.amber.shade200,
                        child: const Icon(Icons.school, color: Colors.brown),
                      ),
                      title: Text(coach.name,
                          style:
                              const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          '${discTr(coach.discipline)} koçu  •  Eğitim gücü: ${coach.quality}  •  Maaş: ${coach.monthlySalary}₺/ay'),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor:
                                coach.isHired ? Colors.red : Colors.green),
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

// ============ SEKME 4: GRUP (yoksa kurma, varsa pano) ============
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

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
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
        // Önce eleme bitmeli (6 kişiye inilmeli)
        if (idols.length > kGroupSize) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Grubu kurmak için önce "Kamp" sekmesindeki elemeyi tamamla.\n'
                'Şu an ${idols.length} kişi var, $kGroupSize kişiye inmen gerekiyor '
                '(her ay en fazla $kElimPerMonth eleme).',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          );
        }

        return Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Colors.pink.shade50,
              child: Text(
                'Kadron hazır (${idols.length} kişi)! Grubuna bir isim ver ve debüt yap. '
                'Pozisyonlar yeteneğe göre otomatik atanır.',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _nameCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Grup adı',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: idols.length,
                itemBuilder: (context, i) {
                  final idol = idols[i]['idol'] as PlayerIdol;
                  final c = idols[i]['character'] as GeneratedCharacter;
                  final eff = (c.vocalSkill + idol.vocalBonus) +
                      (c.danceSkill + idol.danceBonus) +
                      (c.rapSkill + idol.rapBonus);
                  return Card(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.pink.shade100,
                        child: Text('${eff ~/ 3}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.pink)),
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
                      subtitle: Text('Toplam yetenek: $eff'),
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
                  label: const Text('Grubu Kur & Debüt Yap'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.pink,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: (_nameCtrl.text.trim().isNotEmpty &&
                          career != null &&
                          idols.length >= 3)
                      ? () async {
                          await GroupManager(db).createGroupAuto(
                            careerId: career.id,
                            name: _nameCtrl.text.trim(),
                            month: career.currentMonth,
                            idolIds: idols
                                .map((m) => (m['idol'] as PlayerIdol).id)
                                .toList(),
                          );
                          ref.invalidate(groupDashboardProvider);
                          ref.invalidate(hasActiveGroupProvider);
                          ref.invalidate(activeCareerProvider);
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
    final chemStyle = relationshipStyle(dash.chem);
    final mult = (1.0 + dash.chem / 333.0);
    final youLead = dash.group.totalPopularity >= dash.rivalPop;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(dash.group.groupName,
            style:
                const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        Text('${dash.group.formationMonth}. ayda kuruldu',
            style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 12),

        // Güç ve kimya kartı
        Card(
          color: Colors.pink.shade50,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Grup Gücü: ${dash.power}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  'Kimya: ${dash.chem >= 0 ? "+" : ""}${dash.chem} (${chemStyle.label})  •  Gelişim çarpanı: x${mult.toStringAsFixed(2)}',
                  style: TextStyle(
                      color: chemStyle.color, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.people_alt,
                        size: 15, color: Colors.deepPurple.shade300),
                    const SizedBox(width: 4),
                    Text('${fmtCount(dash.group.socialFollowers)} takipçi',
                        style: const TextStyle(fontSize: 13)),
                    const SizedBox(width: 12),
                    Icon(Icons.verified,
                        size: 15,
                        color: dash.group.reputation >= 50
                            ? Colors.green
                            : Colors.orange),
                    const SizedBox(width: 4),
                    Text('İtibar ${dash.group.reputation}/100',
                        style: const TextStyle(fontSize: 13)),
                  ],
                ),
                if (dash.group.scandalHeat > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                        '🔥 Skandal ısısı: ${dash.group.scandalHeat}/100',
                        style: TextStyle(
                            fontSize: 12,
                            color: dash.group.scandalHeat > 50
                                ? Colors.red
                                : Colors.orange,
                            fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
        ),

        // Rakip karşılaştırması
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Popülarite Yarışı',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _popBar('Senin grubun', dash.group.totalPopularity,
                    Colors.pink, dash.group.totalPopularity, dash.rivalPop),
                const SizedBox(height: 6),
                _popBar(dash.rivalName, dash.rivalPop, Colors.indigo,
                    dash.group.totalPopularity, dash.rivalPop),
                const SizedBox(height: 8),
                Text(
                  youLead
                      ? 'Öndesin! 🎉'
                      : '${dash.rivalName} önde — yetişmek için kimyayı ve gücü yükselt.',
                  style: TextStyle(
                      color: youLead ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),

        // Konser / Tur
        const SizedBox(height: 8),
        const _ConcertCard(),

        // Üyeler & İlişkiler + Kadro Yönetimi
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.diversity_3,
                    color: Colors.deepPurple, size: 18),
                label: const Text('İlişkiler',
                    style: TextStyle(fontSize: 13)),
                style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.deepPurple,
                    side: const BorderSide(color: Colors.deepPurple)),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const MembersRelationshipScreen(),
                )),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.manage_accounts,
                    color: Colors.indigo, size: 18),
                label: const Text('Kadro', style: TextStyle(fontSize: 13)),
                style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.indigo,
                    side: const BorderSide(color: Colors.indigo)),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const SquadManagementScreen(),
                )),
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),
        const Text('Üyeler',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ...(() {
          final sorted = [...dash.members]..sort((a, b) =>
              (b.char.startingFame + b.idol.popularityBonus)
                  .compareTo(a.char.startingFame + a.idol.popularityBonus));
          return sorted.map((m) {
            final overall = ((m.char.vocalSkill + m.idol.vocalBonus) +
                        (m.char.danceSkill + m.idol.danceBonus) +
                        (m.char.rapSkill + m.idol.rapBonus)) ~/
                    3;
            final fame = m.char.startingFame + m.idol.popularityBonus;
            final isCenter = m.idol.id == sorted.first.idol.id;
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.pink.shade100,
                  child: Text('$overall',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.pink)),
                ),
                title: Row(
                  children: [
                    if (isCenter)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Text('👑', style: TextStyle(fontSize: 14)),
                      ),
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
                subtitle: Text(
                    '${positionTr(m.position)}${isCenter ? "  •  Center" : ""}'),
                trailing: IconButton(
                  icon:
                      const Icon(Icons.psychology_alt, color: Colors.deepPurple),
                  tooltip: 'Kişilik & Kimya',
                  onPressed: () =>
                      _showIdolDetailSheet(context, ref, m.idol.id, m.char),
                ),
              ),
            );
          });
        })(),
      ],
    );
  }

  Widget _popBar(String label, int value, Color color, int a, int b) {
    final maxV = (a > b ? a : b);
    final frac = maxV <= 0 ? 0.0 : (value / maxV).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: $value',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: frac,
            minHeight: 10,
            backgroundColor: Colors.grey.shade300,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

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
          color: unlocked ? Colors.indigo.shade50 : Colors.grey.shade100,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.stadium,
                        color: unlocked ? Colors.indigo : Colors.grey),
                    const SizedBox(width: 8),
                    const Text('Sahne Etkinlikleri',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 6),
                if (!unlocked) ...[
                  Text(elig.reason,
                      style:
                          const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 6),
                  _progressLine('Hit şarkı', elig.hitSongs,
                      ConcertManager.hitSongsRequired),
                  _progressLine('Popülarite', elig.popularity,
                      ConcertManager.popThreshold),
                  _progressLine('Takipçi', elig.followers,
                      ConcertManager.followerThreshold),
                ] else ...[
                  const Text('Konser ve tur düzenleyerek büyük gelir ve popülarite kazan.',
                      style: TextStyle(fontSize: 12, color: Colors.black54)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.mic_external_on, size: 18),
                          label: const Text('Konser'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.indigo,
                              foregroundColor: Colors.white),
                          onPressed: () => _run(context, ref, isTour: false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.directions_bus, size: 18),
                          label: const Text('Tur'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white),
                          onPressed: () => _run(context, ref, isTour: true),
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
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: frac,
                minHeight: 6,
                backgroundColor: Colors.grey.shade300,
                valueColor: AlwaysStoppedAnimation(
                    done ? Colors.green : Colors.indigo),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text('${fmtCount(value)}/${fmtCount(target)}',
              style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }

  Future<void> _run(BuildContext context, WidgetRef ref,
      {required bool isTour}) async {
    final db = ref.read(databaseProvider);
    final career = ref.read(activeCareerProvider).value;
    if (career == null) return;
    final mgr = ConcertManager(db);
    final result = isTour
        ? await mgr.holdTour(career.id, career.currentMonth)
        : await mgr.holdConcert(career.id, career.currentMonth);

    ref.invalidate(walletProvider);
    ref.invalidate(groupDashboardProvider);
    ref.invalidate(concertEligibilityProvider);
    ref.invalidate(eventFeedProvider);
    ref.invalidate(myInventoryProvider);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result.message),
        backgroundColor: result.success ? null : Colors.red,
        duration: const Duration(seconds: 4),
      ));
    }
  }
}

// ============ SEKME 5: ŞARKILAR ============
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
              color: Colors.pink.shade50,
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
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    icon: _preparing
                        ? const SizedBox(
                            width: 14, height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.music_note),
                    label: const Text('Şarkı Hazırla'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.pinkAccent,
                        foregroundColor: Colors.white),
                    onPressed: (_preparing || career == null)
                        ? null
                        : () async {
                            setState(() => _preparing = true);
                            try {
                              // Cooldown + bütçe kontrolü (ayda 1 şarkı)
                              final mgr = SongManager(db);
                              final baseCost =
                                  SongManager.releaseCost(hasMusicVideo: false);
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
                                  db: db,
                                ),
                              );
                              if (result != null && context.mounted) {
                                ref.invalidate(songsProvider);
                                ref.invalidate(chartProvider);
                                ref.invalidate(groupDashboardProvider);
                                ref.invalidate(walletProvider);
                                final band =
                                    SongManager.qualityBand(result.finalQuality);
                                final msg = result.flopped
                                    ? '"${result.song.title}" FLOP oldu! 📉 Listeye giremedi, gelir getirmedi.'
                                    : result.scandalTriggered
                                        ? '"${result.song.title}" yayınlandı! ⚠️ ${result.scandalDesc}'
                                        : '"${result.song.title}" yayınlandı! İlk tepki: ${band.label} ${band.emoji}';
                                ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(msg),
                                        duration: const Duration(seconds: 5)));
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
                          ? 'Albüm Çıkar ($count parça • ${AlbumManager.productionCost}₺)'
                          : 'Albüm için en az ${AlbumManager.minTracks} albümsüz şarkı ($count)'),
                      style: ElevatedButton.styleFrom(
                          backgroundColor:
                              canMake ? Colors.deepPurple : Colors.grey,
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
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: active ? Colors.pink : Colors.transparent,
          foregroundColor: active ? Colors.white : Colors.pink,
          side: const BorderSide(color: Colors.pink),
          padding: const EdgeInsets.symmetric(horizontal: 4),
        ),
        onPressed: () => setState(() => _view = index),
        child: Text(label, style: const TextStyle(fontSize: 13)),
      ),
    );
  }

  Future<void> _albumFlow(BuildContext context, GroupDashboard dash,
      PlayerCareer career, AppDatabase db) async {
    final mgr = AlbumManager(db);
    final gate = await mgr.canRelease(
        career.id, dash.group.id, AlbumManager.productionCost);
    if (!gate.ok) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(gate.reason)));
      }
      return;
    }
    final eligible = await mgr.eligibleSongs(dash.group.id);
    if (!context.mounted) return;

    final ctrl = TextEditingController(text: 'İlk Albüm');
    final title = await showDialog<String>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: const Text('Albüm Çıkar'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${eligible.length} parça albümde toplanacak:',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            ...eligible.take(8).map((s) => Text('• ${s.title}',
                style: const TextStyle(fontSize: 12))),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              autofocus: true,
              maxLength: 24,
              decoration: const InputDecoration(
                  labelText: 'Albüm adı', border: OutlineInputBorder()),
            ),
            const Text('Maliyet: ${AlbumManager.productionCost}₺',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.deepPurple)),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dctx),
              child: const Text('Vazgeç')),
          ElevatedButton(
            onPressed: () => Navigator.pop(dctx, ctrl.text.trim()),
            child: const Text('Yayınla'),
          ),
        ],
      ),
    );
    if (title == null || title.isEmpty) return;

    final res = await mgr.releaseAlbum(
      careerId: career.id,
      groupId: dash.group.id,
      title: title,
      absMonth: absMonthOf(career),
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
            '"${res.album.title}" çıktı! Popülarite +${fmtCount(res.popBoost)} • Takipçi +${fmtCount(res.followerGain)}'),
        duration: const Duration(seconds: 4),
      ));
    }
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
                leading: CircleAvatar(
                  backgroundColor: Colors.deepPurple.shade100,
                  child: const Icon(Icons.album, color: Colors.deepPurple),
                ),
                title: Text(a.title,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    '${a.trackCount} parça  •  Ort. kalite ${a.avgQuality}  •  Popülarite +${fmtCount(a.popBoost)}'),
                trailing: Text('Ay ${a.releaseMonth}',
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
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
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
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
                              backgroundColor: Colors.pink,
                              foregroundColor: Colors.white),
                          onPressed: _canNext() ? () => setState(() => _step++) : null,
                          child: Text(_step == 0 ? 'Tür Seç →' : 'Sözleri Seç →'),
                        )
                      : ElevatedButton.icon(
                          icon: _releasing
                              ? const SizedBox(
                                  width: 16, height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.publish),
                          label: const Text('Şarkıyı Yayınla!'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.pinkAccent,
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
    final cost = SongManager.releaseCost(hasMusicVideo: _hasMV);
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
              ? Colors.green.shade50
              : active
                  ? Colors.pink.shade50
                  : Colors.grey.shade100,
          border: Border.all(
              color: done
                  ? Colors.green
                  : active
                      ? Colors.pink
                      : Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (done) const Icon(Icons.check, size: 14, color: Colors.green),
            if (!done)
              Text('${index + 1}',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: active ? Colors.pink : Colors.grey)),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.bold : FontWeight.normal,
                    color: done
                        ? Colors.green
                        : active
                            ? Colors.pink
                            : Colors.grey)),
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
            style: TextStyle(color: Colors.grey, fontSize: 13)),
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
                color: sel ? Colors.pink.shade50 : Colors.white,
                border: Border.all(
                    color: sel ? Colors.pinkAccent : Colors.grey.shade300,
                    width: sel ? 2 : 1),
                borderRadius: BorderRadius.circular(12),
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
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade600)),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: bonus > 0
                          ? Colors.green.shade50
                          : bonus < 0
                              ? Colors.red.shade50
                              : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(bonusStr,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: bonus > 0
                                ? Colors.green
                                : bonus < 0
                                    ? Colors.red
                                    : Colors.grey)),
                  ),
                  if (sel)
                    const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Icon(Icons.check_circle, color: Colors.pinkAccent),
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
            style: TextStyle(color: Colors.grey, fontSize: 13)),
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
                color: sel ? Colors.pink.shade50 : Colors.white,
                border: Border.all(
                    color: sel ? Colors.pinkAccent : Colors.grey.shade300,
                    width: sel ? 2 : 1),
                borderRadius: BorderRadius.circular(12),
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
                              _chip('Sezona uygun', Colors.teal),
                            if (season < 0)
                              _chip('Sezon dışı', Colors.orange),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (sel)
                    const Icon(Icons.check_circle, color: Colors.pinkAccent),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  ({String label, Color color}) _fitLabel(double fit) {
    if (fit >= 6) return (label: 'Grubunuza çok uygun', color: Colors.green);
    if (fit >= 0) return (label: 'Uygun', color: Colors.lightGreen);
    if (fit >= -8) return (label: 'Zorlayıcı', color: Colors.orange);
    return (label: 'Uygun değil', color: Colors.red);
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(6),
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
    final estBase = groupPower * 0.6 +
        avgChem * 0.4 +
        titleBonus +
        gFit +
        sFit +
        mvBonus;
    final cost = SongManager.releaseCost(hasMusicVideo: hasMV);

    return ListView(
      controller: scrollCtrl,
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Şarkı Sözleri',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text(
            'Kesin kalite gizli — sadece tahmini bir izlenim görürsün. Tutup tutmayacağı çıkıştan sonra belli olur.',
            style: TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 12),

        // Klip seçeneği
        Container(
          decoration: BoxDecoration(
            color: hasMV ? Colors.deepPurple.shade50 : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: hasMV ? Colors.deepPurple : Colors.grey.shade300),
          ),
          child: SwitchListTile(
            value: hasMV,
            onChanged: onToggleMV,
            activeThumbColor: Colors.deepPurple,
            title: const Text('Klip çek (+kalite, +erişim)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            subtitle: const Text(
                'Klipli daha pahalı ama daha çok dinlenir.\nMaliyet: ${SongManager.baseReleaseCost}₺ + ${SongManager.musicVideoCost}₺ klip'),
            secondary: Icon(Icons.movie,
                color: hasMV ? Colors.deepPurple : Colors.grey),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.payments, size: 16, color: Colors.green),
            const SizedBox(width: 4),
            Text('Toplam maliyet: $cost₺',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const Spacer(),
            Text('Kasa: $walletBalance₺',
                style: TextStyle(
                    color: walletBalance >= cost ? Colors.grey : Colors.red,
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
                color: sel ? l.color.withAlpha(25) : Colors.white,
                border: Border.all(
                    color: sel ? l.color : Colors.grey.shade300,
                    width: sel ? 2 : 1),
                borderRadius: BorderRadius.circular(12),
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
                            color: Colors.amber.shade100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('Koç tavsiyesi',
                              style:
                                  TextStyle(fontSize: 10, color: Colors.brown)),
                        ),
                      if (l.isRisky)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('Riskli',
                              style:
                                  TextStyle(fontSize: 10, color: Colors.red)),
                        ),
                      const Spacer(),
                      if (sel)
                        Icon(Icons.check_circle, color: l.color, size: 20),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(l.description,
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      // GİZLİ KALİTE → sadece band
                      _tag('Tahmin: ${band.label} ${band.emoji}',
                          Colors.blueGrey),
                      _tag(driftLabel, Colors.teal),
                      _tag('Skandal: %${(l.scandalChance * 100).round()}',
                          l.scandalChance > 0.3 ? Colors.red : Colors.orange),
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
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

// ── Diskografi listesi ────────────────────────────────────────────────────────
class _DiscoView extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songsAsync = ref.watch(songsProvider);
    return songsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Hata: $e')),
      data: (songs) {
        if (songs.isEmpty) {
          return const Center(child: Text('Henüz şarkı çıkarılmadı.'));
        }
        return ListView.builder(
          itemCount: songs.length,
          itemBuilder: (context, i) {
            final s = songs[i];
            final pos = s.currentChartPosition;
            final offChart = pos == null;
            final quality = s.qualityScore ?? 0;
            final streams = s.totalStreams;
            return Card(
              margin:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: offChart
                      ? Colors.grey.shade300
                      : Colors.pink.shade100,
                  child: Text(
                    offChart ? '—' : '#$pos',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: offChart ? 14 : 11,
                      color: offChart ? Colors.grey : Colors.pinkAccent,
                    ),
                  ),
                ),
                title:
                    Text(s.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  '${s.genre ?? "—"}  •  Kalite: $quality'
                  '  •  ${_fmtStreams(streams)} stream'
                  '${offChart ? "  •  Grafik dışı" : ""}',
                ),
                trailing: Text('${s.releaseMonth}. ay',
                    style:
                        const TextStyle(color: Colors.grey, fontSize: 12)),
              ),
            );
          },
        );
      },
    );
  }

  String _fmtStreams(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}K';
    return '$n';
  }
}

// ── Haftalık grafik listesi ───────────────────────────────────────────────────
class _ChartView extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chartAsync = ref.watch(chartProvider);
    return chartAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Hata: $e')),
      data: (entries) {
        if (entries.isEmpty) {
          return const Center(child: Text('Grafik verisi yok.'));
        }
        return Column(
          children: [
            // Renk açıklaması
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              child: Row(
                children: [
                  _legend(Colors.pink.shade100, 'Senin grubun'),
                  const SizedBox(width: 12),
                  _legend(Colors.indigo.shade100, 'Manifesto'),
                  const SizedBox(width: 12),
                  _legend(Colors.grey.shade200, 'Diğer'),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: entries.length,
                itemBuilder: (context, i) {
                  final e = entries[i];
                  Color bg;
                  Color rankColor;
                  if (e.isOurs) {
                    bg = Colors.pink.shade50;
                    rankColor = Colors.pinkAccent;
                  } else if (e.isRival) {
                    bg = Colors.indigo.shade50;
                    rankColor = Colors.indigo;
                  } else {
                    bg = Colors.white;
                    rankColor = Colors.grey;
                  }

                  return Container(
                    color: bg,
                    child: ListTile(
                      dense: true,
                      leading: SizedBox(
                        width: 36,
                        child: Text(
                          '#${e.rank}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: rankColor,
                          ),
                        ),
                      ),
                      title: Text(e.title,
                          style: TextStyle(
                              fontWeight: e.isOurs || e.isRival
                                  ? FontWeight.bold
                                  : FontWeight.normal)),
                      subtitle: Text(e.groupName,
                          style:
                              TextStyle(fontSize: 12, color: rankColor)),
                      trailing: Text(
                        _fmtStreams(e.approxStreams),
                        style: TextStyle(
                            fontSize: 12,
                            color: rankColor,
                            fontWeight: FontWeight.w600),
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

  Widget _legend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 12,
            height: 12,
            decoration:
                BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  String _fmtStreams(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}K';
    return '$n';
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  Ortak yardımcılar
// ════════════════════════════════════════════════════════════════════════════
String fmtCount(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
  return '$n';
}

// Şöhret rozeti (kampta + üyelerde). Yüksek şöhret turuncu/kırmızı.
Widget _fameBadge(int fame) {
  final Color c = fame >= 70
      ? Colors.deepOrange
      : fame >= 40
          ? Colors.orange
          : Colors.blueGrey;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: c.withAlpha(28),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: c.withAlpha(110)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('🔥', style: TextStyle(fontSize: 11)),
        const SizedBox(width: 2),
        Text('$fame',
            style: TextStyle(
                fontSize: 12, color: c, fontWeight: FontWeight.bold)),
      ],
    ),
  );
}

// Big5 mini-bar göstergesi
class _Big5Bars extends StatelessWidget {
  final GeneratedCharacter c;
  const _Big5Bars(this.c);

  @override
  Widget build(BuildContext context) {
    final rows = <({String label, int val, Color color})>[
      (label: 'Açıklık', val: c.openness, color: Colors.purple),
      (label: 'Özdisiplin', val: c.conscientiousness, color: Colors.blue),
      (label: 'Dışadönüklük', val: c.extraversion, color: Colors.orange),
      (label: 'Uyumluluk', val: c.agreeableness, color: Colors.green),
      (label: 'Duygusal Dengesizlik', val: c.neuroticism, color: Colors.red),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows.map((r) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              SizedBox(
                width: 120,
                child: Text(r.label, style: const TextStyle(fontSize: 12)),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: r.val / 100.0,
                    minHeight: 8,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation(r.color),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 26,
                child: Text('${r.val}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  SEKME 6: SOSYAL / PR
// ════════════════════════════════════════════════════════════════════════════
class _SocialTab extends ConsumerWidget {
  const _SocialTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashAsync = ref.watch(groupDashboardProvider);

    return dashAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Hata: $e')),
      data: (dash) {
        if (dash == null) {
          return _lockedByGroup(
              'Sosyal medya ve PR yönetimi grup kurulduktan sonra açılır.');
        }
        final g = dash.group;
        final pending = ref.watch(pendingEventsProvider).value ?? [];
        final feed = ref.watch(eventFeedProvider).value ?? [];

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            // ── Sosyal istatistikler ──
            Card(
              color: Colors.deepPurple.shade50,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.people_alt, color: Colors.deepPurple),
                        const SizedBox(width: 8),
                        Text(fmtCount(g.socialFollowers),
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 6),
                        const Text('takipçi',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _statBar('İtibar', g.reputation, 100, Colors.green),
                    const SizedBox(height: 6),
                    _statBar('Skandal Isısı', g.scandalHeat, 100,
                        g.scandalHeat > 50 ? Colors.red : Colors.orange),
                    const SizedBox(height: 8),
                    Text('Popülarite: ${fmtCount(g.totalPopularity)}',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),

            // ── Bekleyen kararlar ──
            if (pending.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('🔔 Bekleyen Kararlar',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              ...pending.map((ev) => _PendingEventCard(ev: ev)),
            ],

            // ── PR aksiyonları ──
            const SizedBox(height: 12),
            const Text('📣 PR Aksiyonları',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            ...PRManager.campaigns.map((c) => _PRCampaignCard(campaign: c)),

            // ── Akış ──
            const SizedBox(height: 12),
            const Text('📰 Akış',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            if (feed.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Henüz olay yok. Ay ilerledikçe haberler burada.'),
              )
            else
              ...feed.map((ev) => _FeedCard(ev: ev)),
          ],
        );
      },
    );
  }

  Widget _statBar(String label, int value, int max, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13)),
            Text('$value/$max',
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 2),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: value / max,
            minHeight: 9,
            backgroundColor: Colors.grey.shade300,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

// ── Bekleyen olay kartı ──
class _PendingEventCard extends ConsumerWidget {
  final Event ev;
  const _PendingEventCard({required this.ev});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meta = kEventCategoryMeta[ev.category];
    return Card(
      color: Colors.amber.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.amber.shade300),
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
                style: const TextStyle(fontSize: 13, color: Colors.black87)),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.gavel, size: 18),
                label: const Text('Karar Ver'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber.shade700,
                    foregroundColor: Colors.white),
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
  // {name}/{rival} yer tutucuları hedef üyenin adıyla çözülür
  final choices = await engine.renderedChoicesForEvent(ev);
  if (!context.mounted) return;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetCtx) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: Container(
                width: 40, height: 4, margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Text(ev.title,
                style: const TextStyle(
                    fontSize: 19, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(ev.description ?? '',
                style: const TextStyle(fontSize: 14, color: Colors.black87)),
            const SizedBox(height: 16),
            ...choices.asMap().entries.map((entry) {
              final i = entry.key;
              final c = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    await engine.resolveEvent(ev.id, i);
                    ref.invalidate(pendingEventsProvider);
                    ref.invalidate(eventFeedProvider);
                    ref.invalidate(groupDashboardProvider);
                    ref.invalidate(memberRelationsProvider);
                    ref.invalidate(walletProvider);
                    ref.invalidate(myInventoryProvider);
                    final outcomeLabel = c.label;
                    final outcomeText = c.outcome;
                    final rootCtx = sheetCtx.mounted
                        ? Navigator.of(sheetCtx, rootNavigator: true).context
                        : null;
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    // Sonuç dialogunu kök navigator context'iyle göster ki
                    // karttan bağımsız olsun (kart invalidate ile ağaçtan kalkar).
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
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.label,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: c.effect.badges
                              .map((b) => _effectChip(b.text, b.good))
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      );
    },
  );
}

Widget _effectChip(String text, bool good) {
  final color = good ? Colors.green : Colors.red;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withAlpha(20),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: color.withAlpha(90)),
    ),
    child: Text(text,
        style: TextStyle(
            fontSize: 11, color: color, fontWeight: FontWeight.w600)),
  );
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

    // Kriz yönetimi sadece skandal varken anlamlı
    final disabled = (campaign.needsScandal && scandalHeat < 10) ||
        wallet < campaign.cost;
    final costLabel = campaign.cost == 0 ? 'Ücretsiz' : '${campaign.cost}₺';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: campaign.color.withAlpha(40),
          child: Icon(campaign.icon, color: campaign.color),
        ),
        title: Text(campaign.name,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(campaign.description,
            style: const TextStyle(fontSize: 12)),
        trailing: ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: disabled ? Colors.grey : campaign.color,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10)),
          onPressed:
              disabled ? null : () => _confirmPR(context, ref, campaign),
          child: Text(costLabel, style: const TextStyle(fontSize: 12)),
        ),
      ),
    );
  }

  void _confirmPR(BuildContext context, WidgetRef ref, PRCampaign c) {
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
            Text('Maliyet: ${c.cost == 0 ? "Ücretsiz" : "${c.cost}₺"}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            if (c.backfireChance > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                    '⚠️ Ters tepme riski: %${(c.backfireChance * 100).round()}',
                    style: const TextStyle(color: Colors.orange, fontSize: 12)),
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
                  .runCampaign(career.id, career.currentMonth, c);
              ref.invalidate(walletProvider);
              ref.invalidate(groupDashboardProvider);
              ref.invalidate(memberRelationsProvider);
              ref.invalidate(eventFeedProvider);
              ref.invalidate(myInventoryProvider);
              if (dctx.mounted) Navigator.pop(dctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(result.message),
                  backgroundColor: result.success
                      ? (result.backfired ? Colors.orange.shade800 : null)
                      : Colors.red,
                  duration: const Duration(seconds: 4),
                ));
              }
            },
            child: const Text('Başlat'),
          ),
        ],
      ),
    );
  }
}

// ── Akış kartı ──
class _FeedCard extends StatelessWidget {
  final Event ev;
  const _FeedCard({required this.ev});

  @override
  Widget build(BuildContext context) {
    final meta = kEventCategoryMeta[ev.category];
    final isNews = ev.category == 'news';
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      color: isNews ? Colors.blueGrey.shade50 : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(meta?.emoji ?? '•', style: const TextStyle(fontSize: 15)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(ev.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14)),
                ),
                Text('${ev.monthOccurred}. ay',
                    style:
                        const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
            if (ev.description != null && ev.description!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(ev.description!,
                  style:
                      const TextStyle(fontSize: 12, color: Colors.black87)),
            ],
            if (ev.resolutionChoice != null) ...[
              const SizedBox(height: 6),
              Text('Kararın: ${ev.resolutionChoice}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: Colors.indigo)),
            ],
            if (ev.resolutionOutcome != null &&
                ev.resolutionOutcome!.isNotEmpty &&
                ev.category != 'news') ...[
              const SizedBox(height: 4),
              Text(ev.resolutionOutcome!,
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ],
        ),
      ),
    );
  }
}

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
        backgroundColor: Colors.deepPurple.shade200,
        title: const Text('Üyeler & İlişkiler'),
      ),
      body: relAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Hata: $e')),
        data: (rel) {
          if (rel == null) {
            return const Center(child: Text('Aktif grup yok.'));
          }
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              // ── Şöhret sıralaması ──
              const Text('Şöhret Sıralaması',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              ...rel.members.asMap().entries.map((entry) {
                final i = entry.key;
                final m = entry.value;
                final isCenter = m.idol.id == rel.centerIdolId;
                return Card(
                  color: isCenter ? Colors.amber.shade50 : null,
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
                                  ? Colors.amber
                                  : Colors.deepPurple.shade100,
                              child: Text('${i + 1}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13)),
                            ),
                            const SizedBox(width: 8),
                            if (isCenter)
                              const Text('👑 ',
                                  style: TextStyle(fontSize: 15)),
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
                                fontSize: 12, color: Colors.grey)),
                        const SizedBox(height: 8),
                        _miniStat('Moral', m.idol.mood, Colors.green),
                        _miniStat('Sadakat', m.idol.loyalty, Colors.blue),
                        _miniStat('Yorgunluk', m.idol.fatigue, Colors.orange),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 16),
              const Text('Kimya Matrisi',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text(
                  'Yeşil = dost, kırmızı = gergin. Köşegen kişinin kendisi.',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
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
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (value / 100).clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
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
              style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.bold)),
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
                      color: Colors.grey.shade200,
                      alignment: Alignment.center,
                      child: const Text('—',
                          style: TextStyle(color: Colors.grey)),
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

// ════════════════════════════════════════════════════════════════════════════
//  ANA MENÜ
// ════════════════════════════════════════════════════════════════════════════
class MainMenuScreen extends ConsumerWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final career = ref.watch(activeCareerProvider).value;
    final hasActive = career != null;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.pink.shade200, Colors.purple.shade100],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.music_note, size: 72, color: Colors.white),
                  const SizedBox(height: 8),
                  const Text('GIRLBAND',
                      style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 4)),
                  const Text('MENAJER',
                      style: TextStyle(
                          fontSize: 22,
                          color: Colors.white,
                          letterSpacing: 8)),
                  const SizedBox(height: 40),

                  if (hasActive)
                    _menuButton(
                      icon: Icons.play_arrow,
                      label: 'Devam Et  (${career.agencyName})',
                      color: Colors.pinkAccent,
                      onTap: () =>
                          ref.read(inGameProvider.notifier).state = true,
                    ),
                  if (hasActive) const SizedBox(height: 12),

                  _menuButton(
                    icon: Icons.add,
                    label: 'Yeni Kariyer',
                    color: Colors.pink,
                    onTap: () => _newCareerFlow(context, ref, hasActive),
                  ),
                  const SizedBox(height: 12),
                  _menuButton(
                    icon: Icons.history,
                    label: 'Kariyer Geçmişi',
                    color: Colors.deepPurple,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const CareerHistoryScreen())),
                  ),
                  const SizedBox(height: 12),
                  _menuButton(
                    icon: Icons.settings,
                    label: 'Ayarlar',
                    color: Colors.blueGrey,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const SettingsScreen())),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _menuButton(
      {required IconData icon,
      required String label,
      required Color color,
      required VoidCallback onTap}) {
    return SizedBox(
      width: 280,
      child: ElevatedButton.icon(
        icon: Icon(icon),
        label: Text(label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: onTap,
      ),
    );
  }

  Future<void> _newCareerFlow(
      BuildContext context, WidgetRef ref, bool hasActive) async {
    final ctrl = TextEditingController(text: 'Yıldız Ajans');
    final name = await showDialog<String>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: const Text('Yeni Kariyer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ajansının adını gir:'),
            const SizedBox(height: 8),
            TextField(
              controller: ctrl,
              autofocus: true,
              maxLength: 24,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            if (hasActive)
              const Text(
                  '⚠️ Mevcut aktif kariyerin sona erip geçmişe kaydedilecek.',
                  style: TextStyle(fontSize: 12, color: Colors.orange)),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dctx),
              child: const Text('Vazgeç')),
          ElevatedButton(
            onPressed: () => Navigator.pop(dctx, ctrl.text),
            child: const Text('Başla'),
          ),
        ],
      ),
    );
    if (name == null) return;
    await ref
        .read(activeCareerProvider.notifier)
        .startNewGame(agencyName: name);
    // Tüm oyun durumunu tazele
    ref.invalidate(traineeCampProvider);
    ref.invalidate(myInventoryProvider);
    ref.invalidate(walletProvider);
    ref.invalidate(coachPoolProvider);
    ref.invalidate(groupDashboardProvider);
    ref.invalidate(hasActiveGroupProvider);
    ref.invalidate(careerHistoryProvider);
    ref.read(inGameProvider.notifier).state = true;
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  AYARLAR
// ════════════════════════════════════════════════════════════════════════════
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sound = ref.watch(soundEnabledProvider);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blueGrey.shade200,
        title: const Text('Ayarlar'),
      ),
      body: ListView(
        children: [
          SwitchListTile(
            value: sound,
            onChanged: (v) =>
                ref.read(soundEnabledProvider.notifier).state = v,
            secondary: const Icon(Icons.volume_up),
            title: const Text('Ses'),
            subtitle: const Text('(Yakında — şu an placeholder)'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text('Tüm Veriyi Sıfırla',
                style: TextStyle(color: Colors.red)),
            subtitle: const Text(
                'Tüm kariyerler, idoller ve geçmiş silinir. Geri alınamaz.'),
            onTap: () => _confirmReset(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: const Text('Emin misin?'),
        content: const Text(
            'Bütün oyun verisi kalıcı olarak silinecek. Bu işlem geri alınamaz.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dctx, false),
              child: const Text('Vazgeç')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dctx, true),
            child: const Text('Sıfırla',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final db = ref.read(databaseProvider);
    await db.resetAllData();
    ref.read(inGameProvider.notifier).state = false;
    ref.invalidate(activeCareerProvider);
    ref.invalidate(careerHistoryProvider);
    ref.invalidate(traineeCampProvider);
    ref.invalidate(myInventoryProvider);
    ref.invalidate(walletProvider);
    if (context.mounted) {
      Navigator.of(context).pop(); // ayarlardan çık
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tüm veri sıfırlandı.')));
    }
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  KARİYER GEÇMİŞİ
// ════════════════════════════════════════════════════════════════════════════
class CareerHistoryScreen extends ConsumerWidget {
  const CareerHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final histAsync = ref.watch(careerHistoryProvider);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.deepPurple.shade200,
        title: const Text('Kariyer Geçmişi'),
      ),
      body: histAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Hata: $e')),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                    'Henüz tamamlanmış kariyer yok.\nBir kariyer bitince burada görünür.',
                    textAlign: TextAlign.center),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final h = list[i];
              final awards = h.awardsWon;
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.deepPurple.shade100,
                    child: Text('#${h.careerNumber}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(h.groupName ?? 'Grupsuz kariyer',
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      if (awards > 0) ...[
                        const SizedBox(width: 6),
                        Text('🏆×$awards',
                            style: const TextStyle(
                                fontSize: 13, color: Colors.amber)),
                      ],
                    ],
                  ),
                  subtitle: Text(
                      '${h.agencyName ?? "—"}\n'
                      'Skor: ${h.finalScore ?? 0}  •  Pop: ${fmtCount(h.finalPopularity ?? 0)}  •  '
                      '${h.monthsPlayed ?? 0} ay'
                      '${h.peakChartPosition != null ? "  •  Zirve #${h.peakChartPosition}" : ""}'),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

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
        backgroundColor: Colors.indigo.shade200,
        title: const Text('Kadro Yönetimi'),
      ),
      body: dashAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Hata: $e')),
        data: (dash) {
          if (dash == null || career == null) {
            return const Center(child: Text('Aktif grup yok.'));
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
                      fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('En az 3 üye olmalı. Yedeğe alınan idol şirkette kalır.',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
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
                    leading: CircleAvatar(
                      backgroundColor: Colors.pink.shade100,
                      child: Text('$overall',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, color: Colors.pink)),
                    ),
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
                    subtitle: Text(positionTr(m.position)),
                    trailing: OutlinedButton(
                      onPressed: !canBench
                          ? null
                          : () async {
                              final ok = await GroupManager(db).benchMember(
                                  dash.group.id, m.idol.id, career.currentMonth);
                              await refresh();
                              if (context.mounted && !ok) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content:
                                            Text('En az 3 üye kalmalı.')));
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
                      fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Şirkette olup grupta olmayan idoller.',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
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
                      leading: CircleAvatar(
                        backgroundColor: Colors.grey.shade300,
                        child: Text('$overall',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold)),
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
                          _fameBadge(fame),
                        ],
                      ),
                      subtitle: Text('Şirket idolü • ${c.rarity.toUpperCase()}'),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor:
                                canAdd ? Colors.indigo : Colors.grey,
                            foregroundColor: Colors.white),
                        onPressed: !canAdd
                            ? null
                            : () async {
                                await GroupManager(db).addMemberToGroup(
                                    dash.group.id,
                                    idol.id,
                                    career.currentMonth);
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

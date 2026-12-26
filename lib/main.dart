// Öğrenci No: 202313171033
import 'dart:async';
import 'dart:math';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart'
    hide Text, Icon, CircularProgressIndicator;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:drift/drift.dart' as drift;

import 'providers/database_provider.dart';
import 'providers/career_controller.dart';
import 'providers/usage_limits.dart';
import 'audio/concert_chart.dart';
import 'audio/game_audio.dart';
import 'data/database/app_database.dart';
import 'domain/game_logic/group_manager.dart';
import 'domain/game_logic/song_manager.dart';
import 'domain/game_logic/event_engine.dart';
import 'domain/game_logic/pr_manager.dart';
import 'domain/game_logic/concert_manager.dart';
import 'domain/game_logic/album_manager.dart';
import 'domain/game_logic/achievement_manager.dart';
import 'domain/game_logic/social_manager.dart';
import 'domain/game_logic/training_manager.dart';
import 'domain/game_logic/game_clock.dart';
import 'domain/game_logic/perks.dart';
import 'domain/game_logic/program_manager.dart';
import 'domain/game_logic/rhythm.dart';
import 'domain/game_logic/rival_manager.dart';
import 'theme/app_theme.dart';
import 'theme/widgets.dart';
import 'pixel/gorunus.dart';
import 'pixel/pixel.dart';
import 'pixel/ui.dart';
import 'screens/main_menu_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'domain/solo/solo_career_events.dart';
import 'domain/solo/solo_game.dart';
import 'domain/solo/mini_games.dart';
import 'domain/solo/solo_home.dart';
import 'domain/solo/solo_jury.dart';
import 'domain/solo/solo_lyrics.dart';
import 'domain/solo/solo_messages.dart';
import 'domain/solo/solo_cast_events.dart';
import 'domain/solo/solo_people.dart';
import 'domain/solo/solo_road_events.dart';
import 'domain/solo/solo_state.dart';
import 'domain/solo/solo_course.dart';
import 'domain/solo/solo_store.dart';
import 'screens/new_career_dialog.dart';
import 'domain/game_logic/career_slots.dart';

part 'game/aday.dart';
part 'game/aday_akis.dart';
part 'game/aday_album.dart';
part 'game/aday_duello.dart';
part 'game/aday_ev.dart';
part 'game/aday_gardirop.dart';
part 'game/aday_grup.dart';
part 'game/aday_hikaye.dart';
part 'game/aday_is.dart';
part 'game/aday_juri.dart';
part 'game/aday_kariyer.dart';
part 'game/aday_muzik.dart';
part 'game/aday_sahne.dart';
part 'game/aday_turne.dart';
part 'game/aday_yasam.dart';
part 'game/bina.dart';
part 'game/odalar.dart';
part 'game/program.dart';
part 'game/rakipler.dart';
part 'game/hafta.dart';
part 'game/mini_oyun.dart';
part 'game/ritim.dart';
part 'game/secmeler.dart';
part 'game/uye.dart';
part 'game/koclar.dart';
part 'game/grup.dart';
part 'game/konser.dart';
part 'game/sarkilar.dart';
part 'game/listeler.dart';
part 'game/ortak.dart';
part 'game/ofis.dart';
part 'game/sosyal.dart';
part 'game/raporlar.dart';
part 'game/iliskiler.dart';
part 'game/kariyer_menu.dart';
part 'game/kariyer.dart';
part 'game/kadro.dart';

// --- ELEME AKIŞI ---
// 50 adaydan 20 zorunlu seçim → her ay max 2 eleme → 6 kişide grup kurulur.
const int kRecruitTarget = 20;
const int kElimTarget = 10; // elemede inilecek sayı (sonra 6'sı seçilir)
const int kGroupSize = 6; // gruba seçilecek nihai kadro
const int kElimPerMonth = 2;

// Kullanılan haklar kalıcıdır, bkz. providers/usage_limits.dart
const int kPrPerWeek = 2; // haftada en fazla 2 PR aksiyonu
const int kAdDealsPerMonth = 3; // ayda 3 reklam anlaşması

// İlk kez yeni kariyere başlayınca "Nasıl Oynanır?" otomatik gösterildi mi
// (oturum içi; her uygulama açılışında en fazla 1 kez).
final onboardingShownProvider = StateProvider<bool>((ref) => false);

// Oynanış ipuçları (oynadıkça ara ara pop-up olarak çıkar)
const List<String> kGameTips = [
  'Program ekranındaki "Yorgunlar dinlensin" düğmesi, yorgun üyeleri tek dokunuşla Yatakhane\'ye yollar.',
  'Şarkı çıkarmadan önce birkaç hafta Stüdyo\'da çalışın: şarkının kalitesi artar.',
  'Rakibinle aynı ay şarkı çıkarırsan ikiniz de sıra kaybedersiniz.',
  'Gergin bir rakibe Ofis\'ten çiçek gönder; üyelerine daha az teklif götürür.',
  'Bekleyen bir karar varsa haftaya geçemezsin — Ofis\'te yanıtla.',
  'Şarkı çıkarmak ekibi yorar. Yorgunluk 80\'i geçince yeni şarkı çıkamazsın; tatil ver.',
  'İtibarın düşük, skandalın yüksekse konser ZARAR edebilir. Önce itibarı toparla.',
  'Bir üyenin morali çok düşerse ayrılmak ister. Detayından "Birebir İlgi" ile moral ver.',
  'Reklam anlaşması ayda 3 hak verir — hızlı para ama imajı yıpratır.',
  'Büyüdükçe "prestij vergisi" tüm masrafları artırır — gelirini gidere göre planla.',
  'Albümde kaliteli single\'ları topla; hit albüm "Yılın Grubu" için şart.',
  'Sponsor seçerken sadece parayı değil, itibar ve fandom etkisini de düşün.',
  'Cüzdana dokunarak Mali Geçmiş\'i açıp paranın nereye gittiğini görebilirsin.',
  'Fandom sadakati yüksekse konser bileti daha çok satar; skandal onu düşürür.',
  'Rakip bir üyeni transfer etmek isterse maaş zammı ya da ilişkiyle tutabilirsin.',
  'Tatil ekibin tamamını dinlendirir ama ayda 1 hakkın var — idareli kullan.',
];
final tipIndexProvider = StateProvider<int>((ref) => 0);
final lastTipAbsWeekProvider = StateProvider<int>((ref) => -99);

// --- ŞARKI TÜRLERİ ---
const List<String> kSongGenres = [
  'K-Pop',
  'Ballad',
  'R&B',
  'Dance',
  'Hip-Hop',
  'Pop',
  'Synth-Pop',
  'EDM',
];

// Comeback konseptleri: şarkının görsel/kavramsal kimliği. Çıkışı etkiler.
class ComebackConcept {
  final String key, label, hint;
  final Color color;
  final int qBonus, repBonus, scandal;
  final double follMult, popMult;
  const ComebackConcept(this.key, this.label, this.hint, this.color,
      {this.qBonus = 0,
      this.repBonus = 0,
      this.scandal = 0,
      this.follMult = 1.0,
      this.popMult = 1.0});
}

const List<ComebackConcept> kComebackConcepts = [
  ComebackConcept(
      'cute', '🎀 Cute', 'Sevimli — fandom & takipçi', AppColors.secondary,
      qBonus: 3, follMult: 1.18),
  ComebackConcept(
      'girlcrush', '🔥 Girl-Crush', 'Güçlü — erişim & itibar', AppColors.bordo,
      qBonus: 4, popMult: 1.22, repBonus: 2),
  ComebackConcept(
      'retro', '🕰️ Retro', 'Nostaljik — itibar & geniş kitle', AppColors.gold,
      qBonus: 5, follMult: 1.06, popMult: 1.06, repBonus: 3),
  ComebackConcept('hype', '⚡ Y2K Hype', 'Patlayıcı — takipçi ama skandal riski',
      AppColors.accentBlue,
      qBonus: 2, follMult: 1.28, popMult: 1.12, scandal: 6),
];

// Mutlak ay/hafta yardımcıları (cooldown ve chart seed için)
int absMonthOf(PlayerCareer c) => (c.currentYear - 1) * 12 + c.currentMonth;
int absWeekOf(PlayerCareer c) => (absMonthOf(c) - 1) * 4 + c.currentWeek;

// Mutlak ayı "5. yıl 2. ay" etiketine çevirir.
String monthYearLabel(int absMonth) {
  if (absMonth < 1) return '$absMonth. ay';
  final y = (absMonth - 1) ~/ 12 + 1;
  final m = (absMonth - 1) % 12 + 1;
  return '$y. yıl $m. ay';
}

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
            t.careerId.equals(career.id) & t.recruitStatus.equals('available')))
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

final coachPoolProvider = FutureProvider.autoDispose<List<Coach>>((ref) async {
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
        ..where((t) => t.careerId.equals(career.id) & t.status.equals('active'))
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

final eligibleSongCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final db = ref.watch(databaseProvider);
  final dash = ref.watch(groupDashboardProvider).value;
  if (dash == null) return 0;
  final songs = await AlbumManager(db).eligibleSongs(dash.group.id);
  return songs.length;
});

final chartProvider = FutureProvider.autoDispose<List<ChartEntry>>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return [];
  return SongManager(db)
      .generateChartEntries(career.id, absMonthOf(career), absWeekOf(career));
});

// Üyeler & İlişkiler ekranı için toplu veri
class MemberRelations {
  final List<
      ({
        PlayerIdol idol,
        GeneratedCharacter char,
        String position,
        int fame
      })> members;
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

  // Yedek havuzu: elenen/yedeğe alınan idoller (reserve) + grupta olmayan aktifler
  final rows = await (db.select(db.playerIdols).join([
    drift.innerJoin(db.generatedCharacters,
        db.generatedCharacters.id.equalsExp(db.playerIdols.characterId)),
  ])
        ..where(db.playerIdols.careerId.equals(career.id) &
            (db.playerIdols.status.equals('active') |
                db.playerIdols.status.equals('reserve'))))
      .get();

  return rows
      .where((r) => !inGroupIds.contains(r.readTable(db.playerIdols).id))
      .map((r) => {
            'idol': r.readTable(db.playerIdols),
            'character': r.readTable(db.generatedCharacters),
          })
      .toList();
});

// ── İNTERAKTİF PROVA (eleme): yetenek seç → şarkı seç → herkesin performansı ──
// Yetenek: 0=Vokal, 1=Dans, 2=Rap
const List<({String label, IconData icon, Color color})> kPracticeSkills = [
  (label: 'Vokal', icon: Icons.mic, color: AppColors.primary),
  (label: 'Dans', icon: Icons.directions_run, color: AppColors.secondary),
  (label: 'Rap', icon: Icons.graphic_eq, color: AppColors.accentBlue),
];

/// İnteraktif prova akışı: yetenek seç → şarkı seç → herkesin performansı.
/// Haftada 1 kez yapılabilir (her prova kalıcı gelişim verir).
Future<void> runInteractivePractice(BuildContext context, WidgetRef ref) async {
  if ((ref.read(usageProvider)[UsageKind.practice] ?? 0) > 0) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Bu hafta prova yapıldı. Haftaya tekrar değerlendir.')));
    return;
  }
  // 1) Yetenek seç (istemeyen "Boş Geç" ile atlayabilir)
  final skill = await showDialog<int>(
    context: context,
    builder: (dctx) => AlertDialog(
      title: const Text('🎯 Bu Hafta Neyi Değerlendirelim?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(kPracticeSkills.length, (i) {
          final s = kPracticeSkills[i];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: s.color),
                icon: Icon(s.icon, size: 18),
                label: Text(s.label),
                onPressed: () => Navigator.pop(dctx, i),
              ),
            ),
          );
        }),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dctx),
          child: const Text('Boş Geç',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
      ],
    ),
  );
  if (skill == null || !context.mounted) return;

  // 2) Şarkı seç (3 rastgele)
  final pool = [..._practiceSongs]..shuffle();
  final options = pool.take(3).toList();
  final song = await showDialog<String>(
    context: context,
    builder: (dctx) => AlertDialog(
      title: Text(
          '🎵 Hangi Şarkıyla Test Edelim? (${kPracticeSkills[skill].label})'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: options
            .map((sg) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(dctx, sg),
                      child: Text(sg),
                    ),
                  ),
                ))
            .toList(),
      ),
    ),
  );
  if (song == null || !context.mounted) return;

  // 3) Performansları hesapla + göster
  final db = ref.read(databaseProvider);
  final career = ref.read(activeCareerProvider).value;
  if (career == null) return;
  await ref.read(usageProvider.notifier).use(UsageKind.practice);
  final results = await TrainingManager(db)
      .evaluatePractice(career.id, skill, song.hashCode);
  ref.invalidate(myInventoryProvider);
  if (!context.mounted) return;
  await showDialog(
    context: context,
    builder: (dctx) => AlertDialog(
      title: Text('📊 "$song" — ${kPracticeSkills[skill].label} Performansı'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380, maxHeight: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < results.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      SizedBox(
                          width: 22,
                          child: Text('${i + 1}.',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold))),
                      CharacterAvatar(
                          imagePath: results[i].image,
                          initial: results[i].name,
                          size: 32,
                          ringGradient:
                              AppTheme.rarityGradient(results[i].rarity),
                          tint: AppTheme.rarityColor(results[i].rarity)
                              .withAlpha(40)),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(results[i].name,
                              overflow: TextOverflow.ellipsis)),
                      Text('${results[i].score}',
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: i == 0
                                  ? AppColors.success
                                  : (i == results.length - 1
                                      ? AppColors.danger
                                      : AppColors.ink))),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dctx), child: const Text('Tamam')),
      ],
    ),
  );
}

const List<String> _practiceSongs = [
  'Gece Yarısı',
  'Kalp Atışı',
  'Neon Rüya',
  'Son Dans',
  'Yıldız Tozu',
  'Fırtına',
  'İlk Aşk',
  'Sahne Işıkları',
  'Geri Dönüş',
  'Cesaret',
];

// ── Sosyal medya gönderileri (DB'de BİRİKİR, her hafta yeni eklenir) ──
final socialPostsProvider =
    FutureProvider.autoDispose<List<SocialPost>>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return [];
  return (db.select(db.socialPosts)
        ..where((t) => t.careerId.equals(career.id))
        ..orderBy([
          (t) => drift.OrderingTerm.desc(t.absWeek),
          (t) => drift.OrderingTerm.desc(t.id)
        ]))
      .get();
});

// Açılan başarımlar (grup ekranı rozetleri)
final achievementsProvider =
    FutureProvider.autoDispose<List<Achievement>>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return [];
  return AchievementManager(db).getForCareer(career.id);
});

// Prestij vergisi çarpanı (takipçi+popülariteyle masraflar artar)
final costMultProvider = Provider.autoDispose<double>((ref) {
  final g = ref.watch(groupDashboardProvider).value?.group;
  if (g == null) return 1.0;
  return GroupManager.costMultiplierFor(g.socialFollowers, g.totalPopularity);
});

// İdol maaş dökümü (grup sekmesi)
final salaryBreakdownProvider = FutureProvider.autoDispose<
    ({
      List<({String name, String rarity, int base, int bonus, int total})> rows,
      double growthMult,
      int total
    })>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) {
    return (
      rows: <({String name, String rarity, int base, int bonus, int total})>[],
      growthMult: 1.0,
      total: 0
    );
  }
  return SongManager(db).idolSalaryBreakdown(career.id);
});

// Mali işlem geçmişi (en yeni ay üstte)
final transactionsProvider =
    FutureProvider.autoDispose<List<Transaction>>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return [];
  return (db.select(db.transactions)
        ..where((t) => t.careerId.equals(career.id))
        ..orderBy([
          (t) => drift.OrderingTerm.desc(t.absMonth),
          (t) => drift.OrderingTerm.desc(t.id)
        ]))
      .get();
});

// Kazanılan ödüller (kategori 'award' olaylar — yıllık + aylık garip ödüller)
final awardsProvider = FutureProvider.autoDispose<List<Event>>((ref) async {
  final db = ref.watch(databaseProvider);
  final career = ref.watch(activeCareerProvider).value;
  if (career == null) return [];
  return (db.select(db.events)
        ..where(
            (t) => t.careerId.equals(career.id) & t.category.equals('award'))
        ..orderBy([(t) => drift.OrderingTerm.desc(t.id)]))
      .get();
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
final eventFeedProvider = FutureProvider.autoDispose<List<Event>>((ref) async {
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
      return 'Eleme: $companyCount → $kElimTarget';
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

// Efekt sesleri aç/kapa (Ayarlar)
final soundEnabledProvider = StateProvider<bool>((ref) => true);
final musicEnabledProvider = StateProvider<bool>((ref) => true);

// Kariyer geçmişi
final careerHistoryProvider =
    FutureProvider.autoDispose<List<CareerHistory>>((ref) async {
  final db = ref.watch(databaseProvider);
  return (db.select(db.careerHistories)
        ..orderBy([(t) => drift.OrderingTerm.desc(t.careerNumber)]))
      .get();
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
        ['Baloo 2'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });

  final soundOn = prefs.getBool('soundEnabled') ?? true;
  final musicOn = prefs.getBool('musicEnabled') ?? true;
  unawaited(GameAudio.I.start(music: musicOn, effects: soundOn));

  runApp(ProviderScope(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      soundEnabledProvider.overrideWith((ref) => soundOn),
      musicEnabledProvider.overrideWith((ref) => musicOn),
    ],
    child: const MyApp(),
  ));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final simple = ref.watch(simpleTextProvider);
    final calm = ref.watch(calmLightsProvider) ?? false;
    // Telefonunda büyük yazı kullananlara sade yazı kendiliğinden açılır.
    final big = MediaQuery.textScalerOf(context).scale(10) >= 13;
    PixelSettings.simpleText = simple ?? big;
    PixelSettings.calmLights = calm;
    return MaterialApp(
      title: 'Girlband Simulator',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(PixelSettings.unit = pixelUnit(context)),
      builder: (context, child) =>
          GameBackground(key: ValueKey(calm), child: child ?? const SizedBox()),
      home: const SplashScreen(),
    );
  }
}

class RootScreen extends ConsumerWidget {
  const RootScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inGame = ref.watch(inGameProvider);
    GameAudio.I.music(inGame ? Music.bina : Music.menu);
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
  if (score >= 90) return (letter: 'S', color: AppColors.bordo);
  if (score >= 80) return (letter: 'A', color: const Color(0xFFD42C54));
  if (score >= 70) return (letter: 'B', color: const Color(0xFFC04A20));
  if (score >= 60) return (letter: 'C', color: const Color(0xFFA06010));
  if (score >= 50) return (letter: 'D', color: const Color(0xFF55608C));
  return (letter: 'F', color: const Color(0xFF6A5C80));
}

// İlişki skorunu etiket + renge çevirir.
({String label, Color color}) relationshipStyle(int score) {
  if (score >= 60) return (label: 'Can dostu', color: AppColors.success);
  if (score >= 30) return (label: 'Yakın', color: AppColors.accentCyan);
  if (score > -30) return (label: 'Nötr', color: AppColors.textTertiary);
  if (score > -60) return (label: 'Gergin', color: AppColors.warning);
  return (label: 'Düşman', color: AppColors.danger);
}

// Bir idolün SADECE mevcut grup arkadaşlarıyla kimyasını yükler
// (elenmiş/ayrılmış eski stajyerler gösterilmez).
Future<List<({String name, int score})>> loadChemistryFor(
    AppDatabase db, int idolId) async {
  // İdolün aktif grubundaki diğer üyelerin id'leri
  final myIdol = await (db.select(db.playerIdols)
        ..where((t) => t.id.equals(idolId)))
      .getSingleOrNull();
  if (myIdol == null) return [];
  final g = await GroupManager(db).getActiveGroup(myIdol.careerId);
  if (g == null) return [];
  final gmRows = await (db.select(db.groupMembers)
        ..where((t) => t.groupId.equals(g.id) & t.leaveMonth.isNull()))
      .get();
  final memberIds =
      gmRows.map((m) => m.idolId).where((id) => id != idolId).toSet();
  if (memberIds.isEmpty) return [];

  final rels = await (db.select(db.chemistryRelations)
        ..where((t) => t.idolAId.equals(idolId) | t.idolBId.equals(idolId)))
      .get();

  final out = <({String name, int score})>[];
  for (final r in rels) {
    final otherId = r.idolAId == idolId ? r.idolBId : r.idolAId;
    if (!memberIds.contains(otherId)) continue; // sadece grup arkadaşları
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

// ─── Grup kurulunca kilitli sekme ──────────────────────────────────────────
Widget _lockedByGroup(String message) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock, size: 56, color: AppColors.textTertiary),
          const SizedBox(height: 16),
          Text(message,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 15, color: AppColors.textTertiary)),
        ],
      ),
    ),
  );
}

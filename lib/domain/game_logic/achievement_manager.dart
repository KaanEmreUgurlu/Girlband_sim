// Öğrenci No: 202313171033
import 'package:drift/drift.dart';
import '../../data/database/app_database.dart';
import 'group_manager.dart';

/// Başarımlar: koşullar sağlanınca kilidi açılır, kariyer başına bir kez.
class AchievementManager {
  final AppDatabase db;
  AchievementManager(this.db);

  // ÇEKİRDEK başarımlar (key, başlık) — "Koleksiyoncu" (ana hedef) bunların
  // TAMAMINI ister. Yeni eklenen bonus başarımlar ana hedefi kilitlemez.
  static const List<(String, String)> coreDefs = [
    ('first_song', 'İlk Single 🎵'),
    ('first_hit', 'İlk Hit — Top 10 🔟'),
    ('mega_hit', 'Mega Hit — #1 🚀'),
    ('first_album', 'İlk Albüm 💿'),
    ('hit_album', 'Hit Albüm 🏅'),
    ('streams_1m', '1 Milyon Stream 🎧'),
    ('chart_domination', 'Listede 3 Hit Aynı Anda 📈'),
    ('followers_100k', '100K Takipçi'),
    ('followers_500k', '500K Takipçi 🌟'),
    ('followers_1m', '1M Takipçi 🔥'),
    ('beat_rival', 'Rakibi Geçtin ⚔️'),
    ('award', 'Yılın Grubu 🏆'),
    ('rich', '100.000₺ Kasa 💰'),
    ('rep_max', 'Efsane İtibar (90+) ✨'),
    ('full_squad', 'Tam Kadro (6) 👯'),
    ('megastar', 'Megastar Düeti 🌟'),
  ];

  // BONUS başarımlar — vitrine eklenir ama ana hedefi (Koleksiyoncu) kilitlemez.
  static const List<(String, String)> bonusDefs = [
    // Toplam stream kilometre taşları (1M çekirdekte; 5M→50M bonus)
    ('streams_5m', '5 Milyon Stream 🎧'),
    ('streams_10m', '10 Milyon Stream 🎧'),
    ('streams_20m', '20 Milyon Stream 🎧'),
    ('streams_30m', '30 Milyon Stream 🎧'),
    ('streams_40m', '40 Milyon Stream 🎧'),
    ('streams_50m', '50 Milyon Stream 👑'),
    // Tek şarkıda stream kilometre taşları
    ('song_1m', 'Tek Şarkı 1M Stream 🔂'),
    ('song_2m', 'Tek Şarkı 2M Stream 🔂'),
    ('song_5m', 'Tek Şarkı 5M Stream 💎'),
    // Liste uzun ömürlülüğü
    ('chart_marathon', '3 Ay Listede 📅'),
    // İşbirlikleri
    ('five_feats', '5 Feat Yaptın 🤝'),
    // Eski "genel başarımlar"dan taşınanlar
    ('tycoon', 'Para Babası: 1.000.000₺ Kasa 💰'),
    ('chart_five', 'Liste İmparatoru: Listede 5 Hit 👑'),
    ('beloved', 'Tapılan Grup: Sadakat 100 💜'),
    ('world_tour', 'Dünya Yıldızı: Dünya Turu ✈️'),
    ('flawless', 'Kusursuz: Kayıpsız Zirve 💎'),
  ];

  // Görüntüleme + titleOf için tüm başarımlar (çekirdek + bonus).
  static const List<(String, String)> defs = [...coreDefs, ...bonusDefs];

  // "Koleksiyoncu"/oyun kazanma için gereken çekirdek anahtar kümesi.
  static final Set<String> coreKeys = coreDefs.map((d) => d.$1).toSet();

  static String titleOf(String key) =>
      defs.firstWhere((d) => d.$1 == key, orElse: () => (key, key)).$2;

  /// Belirli bir kariyer başarımını doğrudan açar (olay-tetiklemeli; koşulla değil).
  Future<void> unlockOne(int careerId, String key, int absMonth) async {
    final existing =
        (await getForCareer(careerId)).map((a) => a.achKey).toSet();
    if (existing.contains(key)) return;
    await db.into(db.achievements).insertOnConflictUpdate(
          AchievementsCompanion.insert(
            careerId: careerId,
            achKey: key,
            title: titleOf(key),
            unlockedAbsMonth: absMonth,
          ),
        );
  }

  Future<List<Achievement>> getForCareer(int careerId) {
    return (db.select(db.achievements)
          ..where((t) => t.careerId.equals(careerId))
          ..orderBy([(t) => OrderingTerm(expression: t.unlockedAbsMonth)]))
        .get();
  }

  /// Koşulları kontrol eder, yeni açılanları kaydeder, açılan BAŞLIKLARı döner.
  Future<List<String>> checkAndUnlock(int careerId, int absMonth) async {
    final existing =
        (await getForCareer(careerId)).map((a) => a.achKey).toSet();

    final unlocked = <String>{};

    final group = await (db.select(db.groups)
          ..where(
              (t) => t.careerId.equals(careerId) & t.status.equals('active'))
          ..limit(1))
        .getSingleOrNull();
    final wallet = await (db.select(db.currencyWallets)
          ..where((t) => t.careerId.equals(careerId)))
        .getSingleOrNull();
    final career = await (db.select(db.playerCareers)
          ..where((t) => t.id.equals(careerId)))
        .getSingleOrNull();

    if (wallet != null && wallet.fanPoints >= 100000) unlocked.add('rich');
    if (wallet != null && wallet.fanPoints >= 1000000) unlocked.add('tycoon');
    if (career != null && career.awardsWon >= 1) unlocked.add('award');

    if (group != null) {
      if (group.socialFollowers >= 100000) unlocked.add('followers_100k');
      if (group.socialFollowers >= 500000) unlocked.add('followers_500k');
      if (group.socialFollowers >= 1000000) unlocked.add('followers_1m');
      if (group.reputation >= 90) unlocked.add('rep_max');

      final songs = await (db.select(db.songs)
            ..where((t) => t.groupId.equals(group.id)))
          .get();
      if (songs.isNotEmpty) unlocked.add('first_song');
      // Toplam stream kilometre taşları
      final totalStreams = songs.fold<int>(0, (s, x) => s + x.totalStreams);
      if (totalStreams >= 1000000) unlocked.add('streams_1m');
      if (totalStreams >= 5000000) unlocked.add('streams_5m');
      if (totalStreams >= 10000000) unlocked.add('streams_10m');
      if (totalStreams >= 20000000) unlocked.add('streams_20m');
      if (totalStreams >= 30000000) unlocked.add('streams_30m');
      if (totalStreams >= 40000000) unlocked.add('streams_40m');
      if (totalStreams >= 50000000) unlocked.add('streams_50m');

      // Tek şarkıda stream kilometre taşları
      final topSongStreams =
          songs.fold<int>(0, (m, x) => x.totalStreams > m ? x.totalStreams : m);
      if (topSongStreams >= 1000000) unlocked.add('song_1m');
      if (topSongStreams >= 2000000) unlocked.add('song_2m');
      if (topSongStreams >= 5000000) unlocked.add('song_5m');

      // 3 ay boyunca listede kalan bir şarkı
      if (songs.any((s) => s.monthsOnChart >= 3)) {
        unlocked.add('chart_marathon');
      }

      // 5 feat (başlığında "feat" geçen şarkı — düet/işbirliği)
      final featCount =
          songs.where((s) => s.title.toLowerCase().contains('feat')).length;
      if (featCount >= 5) unlocked.add('five_feats');

      if (songs.any((s) => (s.peakChartPosition ?? 99) <= 10)) {
        unlocked.add('first_hit');
      }
      if (songs.any((s) => (s.peakChartPosition ?? 99) <= 1)) {
        unlocked.add('mega_hit');
      }
      // Aynı anda listede 3+ hit (top 10)
      final liveHits =
          songs.where((s) => (s.currentChartPosition ?? 99) <= 10).length;
      if (liveHits >= 3) unlocked.add('chart_domination');
      if (liveHits >= 5) unlocked.add('chart_five');
      if (group.fandomLoyalty >= 100) unlocked.add('beloved');

      final albums = await (db.select(db.albums)
            ..where((t) => t.groupId.equals(group.id))
            ..limit(1))
          .get();
      if (albums.isNotEmpty) unlocked.add('first_album');

      // Hit albüm: zirvesi ≤10 olan şarkısı bulunan albüm
      final allAlbums = await (db.select(db.albums)
            ..where((t) => t.groupId.equals(group.id)))
          .get();
      for (final a in allAlbums) {
        final hit = await (db.select(db.songs)
              ..where((t) =>
                  t.albumId.equals(a.id) &
                  t.peakChartPosition.isSmallerOrEqualValue(10))
              ..limit(1))
            .getSingleOrNull();
        if (hit != null) {
          unlocked.add('hit_album');
          break;
        }
      }

      final members = await (db.select(db.groupMembers)
            ..where((t) => t.groupId.equals(group.id) & t.leaveMonth.isNull()))
          .get();
      if (members.length >= 6) unlocked.add('full_squad');

      final rival = await GroupManager(db).rivalStatusAt(absMonth);
      if (rival.popularity > 0 && group.totalPopularity >= rival.popularity) {
        unlocked.add('beat_rival');
        // Zirvede ve şirketten hiç üye ayrılmamış.
        final gone = await (db.select(db.groupMembers).join([
          innerJoin(db.playerIdols,
              db.playerIdols.id.equalsExp(db.groupMembers.idolId)),
        ])
              ..where(db.groupMembers.groupId.equals(group.id) &
                  db.groupMembers.leaveMonth.isNotNull() &
                  db.playerIdols.status.equals('released')))
            .get();
        if (gone.isEmpty) unlocked.add('flawless');
      }
    }

    final newOnes = unlocked.difference(existing);
    final titles = <String>[];
    for (final key in newOnes) {
      final title = titleOf(key);
      titles.add(title);
      await db.into(db.achievements).insertOnConflictUpdate(
            AchievementsCompanion.insert(
              careerId: careerId,
              achKey: key,
              title: title,
              unlockedAbsMonth: absMonth,
            ),
          );
    }
    return titles;
  }
}

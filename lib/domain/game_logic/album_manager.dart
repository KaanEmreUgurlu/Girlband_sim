// Öğrenci No: 202313171033
import 'package:drift/drift.dart';
import '../../data/database/app_database.dart';
import 'group_manager.dart';

/// Albüm sistemi: albüme dahil edilmemiş ("single") şarkıları derleyip albüm
/// yapar. Albüm tek tek single'dan daha büyük popülarite/takipçi getirir ve
/// en iyi parçayı ("title track") listeye geri sokar.
class AlbumManager {
  final AppDatabase db;
  AlbumManager(this.db);

  static const int minTracks = 3;
  static const int productionCost = 5000;

  /// Albüme girmemiş yayınlanmış şarkılar (single'lar).
  Future<List<Song>> eligibleSongs(int groupId) {
    return (db.select(db.songs)
          ..where((t) => t.groupId.equals(groupId) & t.albumId.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.qualityScore)]))
        .get();
  }

  Future<List<Album>> getAlbums(int groupId) {
    return (db.select(db.albums)
          ..where((t) => t.groupId.equals(groupId))
          ..orderBy([(t) => OrderingTerm.desc(t.releaseMonth)]))
        .get();
  }

  /// Albüm çıkarılabilir mi? (yeterli single + bütçe)
  Future<({bool ok, String reason})> canRelease(
      int careerId, int groupId, int cost) async {
    final songs = await eligibleSongs(groupId);
    if (songs.length < minTracks) {
      return (
        ok: false,
        reason:
            'Albüm için en az $minTracks albümsüz şarkı gerekiyor (mevcut: ${songs.length}).'
      );
    }
    final w = await (db.select(db.currencyWallets)
          ..where((t) => t.careerId.equals(careerId)))
        .getSingleOrNull();
    if (w == null || w.fanPoints < cost) {
      return (ok: false, reason: 'Yetersiz bütçe (gerekli: $cost₺).');
    }
    return (ok: true, reason: '');
  }

  /// Tüm albümsüz şarkıları tek albümde toplar ve yayınlar.
  Future<({Album album, int popBoost, int followerGain})> releaseAlbum({
    required int careerId,
    required int groupId,
    required String title,
    required int absMonth,
  }) async {
    final songs = await eligibleSongs(groupId);
    final tracks = songs.length;
    final totalQ = songs.fold<int>(0, (s, x) => s + (x.qualityScore ?? 0));
    final avgQ = tracks == 0 ? 0 : (totalQ / tracks).round();

    // Maliyeti düş
    final w = await (db.select(db.currencyWallets)
          ..where((t) => t.careerId.equals(careerId)))
        .getSingleOrNull();
    if (w != null) {
      await (db.update(db.currencyWallets)
            ..where((t) => t.careerId.equals(careerId)))
          .write(CurrencyWalletsCompanion(
              fanPoints:
                  Value((w.fanPoints - productionCost).clamp(0, 1 << 31))));
    }

    // Boost: parça kalitelerinin toplamı × göreceli çarpan (rakibe yaklaşınca azalır)
    final factor = await GroupManager(db).currentPopGainFactor(careerId);
    final popBoost = (totalQ * 1200 * factor).round();
    final followerGain = totalQ * 350;

    final albumId = await db.into(db.albums).insert(AlbumsCompanion.insert(
          groupId: groupId,
          title: title,
          releaseMonth: absMonth,
          trackCount: tracks,
          avgQuality: avgQ,
          popBoost: Value(popBoost),
        ));

    // Şarkıları albüme bağla
    for (final s in songs) {
      await (db.update(db.songs)..where((t) => t.id.equals(s.id)))
          .write(SongsCompanion(albumId: Value(albumId)));
    }

    // Title track (en kaliteli) listeye geri girer
    if (songs.isNotEmpty) {
      final title0 = songs.first; // kaliteye göre sıralı
      final reentry = (101 - (title0.qualityScore ?? 50)).clamp(1, 40);
      final newPeak = title0.peakChartPosition == null
          ? reentry
          : (reentry < title0.peakChartPosition! ? reentry : title0.peakChartPosition!);
      await (db.update(db.songs)..where((t) => t.id.equals(title0.id))).write(
        SongsCompanion(
          currentChartPosition: Value(reentry),
          peakChartPosition: Value(newPeak),
        ),
      );
    }

    // Gruba popülarite + takipçi
    final g = await (db.select(db.groups)..where((t) => t.id.equals(groupId)))
        .getSingleOrNull();
    if (g != null) {
      await (db.update(db.groups)..where((t) => t.id.equals(groupId))).write(
        GroupsCompanion(
          totalPopularity: Value(g.totalPopularity + popBoost),
          socialFollowers: Value(g.socialFollowers + followerGain),
        ),
      );
    }

    // Akışa kaydet
    await db.into(db.events).insert(EventsCompanion.insert(
          careerId: careerId,
          groupId: Value(groupId),
          eventType: 'album_release',
          category: const Value('pr'),
          title: 'Albüm Çıktı: $title 💿',
          description: Value(
              '$tracks parçalık albüm (ort. kalite $avgQ) yayınlandı! Popülarite +${_fmt(popBoost)}, takipçi +${_fmt(followerGain)}.'),
          monthOccurred: absMonth,
          impactValue: Value(popBoost),
          resolved: const Value(true),
        ));

    final album = (await (db.select(db.albums)..where((t) => t.id.equals(albumId)))
        .getSingleOrNull())!;
    return (album: album, popBoost: popBoost, followerGain: followerGain);
  }

  static String _fmt(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(0)}K';
    return '$n';
  }
}

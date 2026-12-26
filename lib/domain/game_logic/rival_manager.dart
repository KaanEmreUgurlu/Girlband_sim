import 'dart:math';
import 'package:drift/drift.dart';
import '../../data/database/app_database.dart';
import 'event_engine.dart';
import 'group_manager.dart';
import 'ledger.dart';

class RivalDef {
  final String key, name, style, genre;
  final int power; // şarkı kalitesinin tabanı
  final int heat; // sana karşı başlangıç gerginliği
  final double share; // Manifesto erişimine oranı
  final List<String> titles;
  const RivalDef(this.key, this.name, this.style, this.genre, this.power,
      this.heat, this.share, this.titles);
}

/// Şarkı çıkaran, listede yer kapan ve üyene göz diken rakip gruplar.
class RivalManager {
  final AppDatabase db;
  final Random _rng;
  RivalManager(this.db, [Random? rng]) : _rng = rng ?? Random();

  static const int flowerCost = 1500;

  static const List<RivalDef> defs = [
    RivalDef('manifesto', 'Manifesto', 'Her türde güçlü', 'Pop', 78, 40, 1, [
      'Rising Star', 'Supernova', 'Taç', 'Elmas Saat', 'Son Söz', //
      'Adrenalin', 'Yerçekimi', 'Wildfire', 'Manşet', 'Zirve',
    ]),
    RivalDef('neon_kugu', 'Neon Kuğu', 'Dans', 'Dance', 70, 25, .62, [
      'Kanat', 'Parlak Tüy', 'Dans Et Yine', 'Gece Uçuşu', 'Ayna Pisti', //
      'Ritim Kaçağı', 'Lazer', 'Kuğu Gölü 2.0',
    ]),
    RivalDef('gece_sefasi', 'Gece Sefası', 'Balat', 'Ballad', 67, 10, .5, [
      'Yağmur Sonrası', 'Solmayan', 'Mektup', 'Sessiz Balkon', 'Mor Saatler', //
      'Kalbimde Kış', 'Son Tren', 'Yarım Şarkı',
    ]),
    RivalDef('kozmik', 'Kozmik', 'Rap', 'Hip-Hop', 64, 30, .42, [
      'Yörünge', 'Alfa', 'Kara Delik', 'Sıfır G', 'Meteor', //
      'Uzay Tozu', 'Roket Yakıtı', 'Sinyal Yok',
    ]),
  ];
  static RivalDef defOf(String key) =>
      defs.firstWhere((d) => d.key == key, orElse: () => defs.first);

  Future<List<RivalGroup>> all(int careerId) => (db.select(db.rivalGroups)
        ..where((t) => t.careerId.equals(careerId))
        ..orderBy([(t) => OrderingTerm(expression: t.id)]))
      .get();

  /// Rakipleri ilk kez kurar (eski kayıtlarda da çalışır).
  Future<void> ensure(int careerId, int absWeek) async {
    if ((await all(careerId)).isNotEmpty) return;
    for (final d in defs) {
      await db.into(db.rivalGroups).insert(RivalGroupsCompanion.insert(
          careerId: careerId,
          rivalKey: d.key,
          heat: Value(d.heat),
          lastReleaseWeek: Value(absWeek - _rng.nextInt(5))));
      await _insertSong(careerId, d, absWeek, 60 + _rng.nextInt(20) + 12);
    }
  }

  Future<RivalSong> _insertSong(
      int careerId, RivalDef d, int absWeek, int quality) async {
    final used = {
      for (final s in await (db.select(db.rivalSongs)
            ..where(
                (t) => t.careerId.equals(careerId) & t.rivalKey.equals(d.key))
            ..orderBy([(t) => OrderingTerm.desc(t.id)])
            ..limit(d.titles.length - 2))
          .get())
        s.title
    };
    final free = d.titles.where((t) => !used.contains(t)).toList();
    return db.into(db.rivalSongs).insertReturning(RivalSongsCompanion.insert(
        careerId: careerId,
        rivalKey: d.key,
        title: free[_rng.nextInt(free.length)],
        quality: quality,
        releaseWeek: absWeek,
        position: Value((101 - quality).clamp(1, 70))));
  }

  Future<List<RivalSong>> chart(int careerId, {int top = 20}) =>
      (db.select(db.rivalSongs)
            ..where((t) =>
                t.careerId.equals(careerId) &
                t.position.isSmallerOrEqualValue(top))
            ..orderBy([(t) => OrderingTerm(expression: t.position)]))
          .get();

  Future<RivalSong?> latest(int careerId, String key) =>
      (db.select(db.rivalSongs)
            ..where((t) => t.careerId.equals(careerId) & t.rivalKey.equals(key))
            ..orderBy([(t) => OrderingTerm.desc(t.id)])
            ..limit(1))
          .getSingleOrNull();

  /// Rakibin erişimi; Manifesto mevcut hedef eğrisini aynen kullanır.
  Future<int> popularityOf(String key, int absMonth) async =>
      ((await GroupManager(db).rivalStatusAt(absMonth)).popularity *
              defOf(key).share)
          .round();

  /// Haftalık ilerleme. Dönen başlıklar "Bu Hafta" özetine girer.
  Future<List<String>> advanceWeek(
      int careerId, int absWeek, int absMonth) async {
    await ensure(careerId, absWeek);
    final group = await GroupManager(db).getActiveGroup(careerId);
    final headlines = <String>[];

    for (final s in await chart(careerId, top: 100)) {
      final next = s.position! + 3 + _rng.nextInt(4);
      await (db.update(db.rivalSongs)..where((t) => t.id.equals(s.id))).write(
          RivalSongsCompanion(position: Value(next > 100 ? null : next)));
    }

    for (final r in await all(careerId)) {
      final d = defOf(r.rivalKey);
      var heat = r.heat > d.heat ? r.heat - 1 : r.heat;
      var last = r.lastReleaseWeek;
      final due = absWeek - last;
      if (due >= 5 && (due >= 10 || _rng.nextDouble() < .3)) {
        last = absWeek;
        final int q =
            (d.power + min<int>(12, absMonth ~/ 3) + _rng.nextInt(23) - 12)
                .clamp(35, 100);
        final song = await _insertSong(careerId, d, absWeek, q);
        // Aynı ay iki grup birden çıkarsa dinleyici bölünür
        final ours = group == null
            ? null
            : await (db.select(db.songs)
                  ..where((t) =>
                      t.groupId.equals(group.id) &
                      t.releaseMonth.equals(absMonth) &
                      t.currentChartPosition.isSmallerOrEqualValue(60))
                  ..limit(1))
                .getSingleOrNull();
        var text = '${d.name} "${song.title}" ile listeye '
            '#${song.position} sıradan girdi.';
        if (ours != null) {
          heat += 8;
          await (db.update(db.songs)..where((t) => t.id.equals(ours.id))).write(
              SongsCompanion(
                  currentChartPosition: Value(ours.currentChartPosition! + 3)));
          await (db.update(db.rivalSongs)..where((t) => t.id.equals(song.id)))
              .write(RivalSongsCompanion(position: Value(song.position! + 3)));
          text += ' "${ours.title}" ile aynı ayda çıktı, '
              'ikiniz de 3 sıra kaybettiniz.';
          headlines.add('⚔️ ${d.name} seninle aynı ay şarkı çıkardı!');
        }
        if (group != null) {
          await db.into(db.events).insert(EventsCompanion.insert(
              careerId: careerId,
              groupId: Value(group.id),
              eventType: 'rival_release',
              category: const Value('rival'),
              title: '${d.name}: yeni şarkı',
              description: Value(text),
              monthOccurred: absMonth,
              resolved: const Value(true)));
        }
      }
      await (db.update(db.rivalGroups)..where((t) => t.id.equals(r.id))).write(
          RivalGroupsCompanion(
              heat: Value(heat.clamp(0, 100)), lastReleaseWeek: Value(last)));
    }

    if (group != null) {
      final poach = await _maybePoach(careerId, group.id, absMonth);
      if (poach != null) headlines.add(poach);
    }
    return headlines;
  }

  /// Gergin rakip, sadakati düşük üyeye teklif götürür.
  Future<String?> _maybePoach(int careerId, int groupId, int absMonth) async {
    final rivals = await all(careerId)
      ..sort((a, b) => b.heat.compareTo(a.heat));
    final weak = [
      for (final m in await GroupManager(db).membersFull(groupId))
        if (m.idol.loyalty < 40) m
    ]..sort((a, b) => a.idol.loyalty.compareTo(b.idol.loyalty));
    if (weak.isEmpty || rivals.isEmpty) return null;
    if (_rng.nextDouble() >= .02 + rivals.first.heat / 1500) return null;
    final d = defOf(rivals.first.rivalKey);
    final ok = await EventEngine(db).insertPoach(careerId, groupId, absMonth,
        weak.first.idol.id, weak.first.char.name, d.name);
    return ok
        ? '🔔 ${d.name}, ${weak.first.char.name} için teklif yaptı!'
        : null;
  }

  /// Gerginliği azaltan küçük jest.
  Future<({bool ok, String message})> sendFlowers(
      int careerId, String key) async {
    final w = await (db.select(db.currencyWallets)
          ..where((t) => t.careerId.equals(careerId)))
        .getSingleOrNull();
    final r = (await all(careerId)).where((x) => x.rivalKey == key).firstOrNull;
    if (w == null || r == null) {
      return (ok: false, message: 'Rakip bulunamadı.');
    }
    if (r.heat == 0) {
      return (ok: false, message: '${defOf(key).name} ile aran zaten iyi.');
    }
    if (w.fanPoints < flowerCost) {
      return (ok: false, message: 'Yetersiz bütçe (gerekli: $flowerCost₺).');
    }
    await (db.update(db.currencyWallets)..where((t) => t.id.equals(w.id)))
        .write(CurrencyWalletsCompanion(
            fanPoints: Value(w.fanPoints - flowerCost)));
    await Ledger.record(
        db, careerId, 'event', '${defOf(key).name}: çiçek', -flowerCost);
    await (db.update(db.rivalGroups)..where((t) => t.id.equals(r.id)))
        .write(RivalGroupsCompanion(heat: Value(max(0, r.heat - 15))));
    return (
      ok: true,
      message:
          '${defOf(key).name} jestini beğendi. Aranızdaki gerginlik azaldı.'
    );
  }
}

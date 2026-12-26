import '../../data/database/app_database.dart';

/// Hikâye sonunda kazanılan kalıcı özellikler.
enum Perk {
  altinSes('altin_ses', 'Altın Ses', 'Her yeni şarkıya +2 kalite'),
  besteci('besteci', 'Besteci', 'Her yeni şarkıya +3 kalite'),
  huzur('huzur', 'İç Huzuru', 'Her hafta +1 moral'),
  dayanikli('dayanikli', 'Dayanıklı', 'Her hafta 2 daha az yorulur'),
  sahne('sahne', 'Sahne Işığı', 'TV çekiminde iki kat ün kazanır'),
  fanDostu('fan_dostu', 'Fan Dostu', 'Fan buluşmasında +1 fandom sadakati');

  const Perk(this.key, this.label, this.hint);
  final String key;
  final String label;
  final String hint;

  int get songQuality => switch (this) { altinSes => 2, besteci => 3, _ => 0 };
}

class PerkBook {
  final AppDatabase db;
  PerkBook(this.db);

  Future<Map<int, Set<Perk>>> forIdols(Iterable<int> ids) async {
    final out = <int, Set<Perk>>{};
    final rows = await (db.select(db.idolPerks)
          ..where((t) => t.idolId.isIn(ids.toList())))
        .get();
    for (final r in rows) {
      for (final p in Perk.values) {
        if (p.key == r.perkKey) out.putIfAbsent(r.idolId, () => {}).add(p);
      }
    }
    return out;
  }

  Future<void> grant(int idolId, Perk p) =>
      db.into(db.idolPerks).insertOnConflictUpdate(
          IdolPerksCompanion.insert(idolId: idolId, perkKey: p.key));

  /// Gruptaki üyelerin şarkıya kattığı toplam kalite.
  Future<int> songBonus(Iterable<int> idolIds) async => [
        for (final s in (await forIdols(idolIds)).values)
          for (final p in s) p.songQuality
      ].fold<int>(0, (a, b) => a + b);
}

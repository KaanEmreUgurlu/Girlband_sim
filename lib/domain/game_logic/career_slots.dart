import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/database/app_database.dart';
import 'game_clock.dart';

/// Menajer kariyerinin üç kayıt yeri. Seçili kariyer 'active', bekleyenler
/// 'paused' durur; oyunun geri kalanı yalnızca 'active' olanı görür.
class CareerSlots {
  final AppDatabase db;
  final SharedPreferences prefs;
  CareerSlots(this.db, this.prefs);

  static const int count = 3;
  static const _key = 'mgrSlots';

  Future<List<PlayerCareer?>> load() async {
    final open = await (db.select(db.playerCareers)
          ..where((t) => t.status.isIn(['active', 'paused'])))
        .get();
    final byId = {for (final c in open) c.id: c};
    final saved = prefs.getStringList(_key) ?? const <String>[];
    final ids = [
      for (var i = 0; i < count; i++)
        i < saved.length && byId.containsKey(int.tryParse(saved[i]))
            ? int.parse(saved[i])
            : null
    ];
    // Eski sürümün kariyeri (ya da listede olmayan) boş yere yerleşir.
    for (final c in open) {
      final free = ids.indexOf(null);
      if (!ids.contains(c.id) && free >= 0) ids[free] = c.id;
    }
    await _write(ids);
    return [for (final id in ids) id == null ? null : byId[id]];
  }

  Future<void> _write(List<int?> ids) =>
      prefs.setStringList(_key, [for (final id in ids) '${id ?? ''}']);

  Future<void> _pauseAll() =>
      (db.update(db.playerCareers)..where((t) => t.status.equals('active')))
          .write(const PlayerCareersCompanion(status: Value('paused')));

  Future<void> _activate(int id) =>
      (db.update(db.playerCareers)..where((t) => t.id.equals(id)))
          .write(const PlayerCareersCompanion(status: Value('active')));

  Future<void> select(int slot) async {
    final c = (await load())[slot];
    if (c == null) return;
    await db.transaction(() async {
      await _pauseAll();
      await _activate(c.id);
    });
  }

  /// [slot] yerinde yeni kariyer açar; ötekiler yerinde kalır.
  Future<int> start(int slot,
      {required String agencyName,
      required int budget,
      required String difficulty}) async {
    final old = (await load())[slot];
    if (old != null) await remove(slot);
    await _pauseAll();
    final id = await GameClock(db).startNewCareer(
        agencyName: agencyName, budget: budget, difficulty: difficulty);
    final ids = [for (final c in await load()) c?.id];
    // load() yeni kariyeri ilk boş yere koymuş olabilir; istenen yere taşı.
    final at = ids.indexOf(id);
    if (at >= 0) ids[at] = null;
    ids[slot] = id;
    await _write(ids);
    return id;
  }

  /// Kariyeri bitirip Kariyer Geçmişi'ne arşivler.
  Future<void> remove(int slot) async {
    final c = (await load())[slot];
    if (c == null) return;
    await GameClock(db).endCareer(c.id);
    await load();
  }
}

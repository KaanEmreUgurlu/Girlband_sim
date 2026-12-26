import 'package:flutter/services.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:girlband_sim/data/database/app_database.dart';
import 'package:girlband_sim/domain/game_logic/game_clock.dart';
import 'package:girlband_sim/domain/game_logic/group_manager.dart';

AppDatabase openTestDb() => AppDatabase.forTesting(NativeDatabase.memory());

/// Yeni kariyer açar ve ilk 6 adaydan debüt yapmış bir grup kurar.
Future<({int careerId, int groupId, List<int> idolIds})> debutedCareer(
    AppDatabase db,
    {int budget = 50000}) async {
  final careerId = await GameClock(db).startNewCareer(budget: budget);
  final chars = await (db.select(db.generatedCharacters)
        ..where((t) => t.careerId.equals(careerId))
        ..limit(6))
      .get();
  final ids = <int>[];
  for (final c in chars) {
    ids.add(await db.into(db.playerIdols).insert(PlayerIdolsCompanion.insert(
        careerId: careerId, characterId: c.id, recruitedMonth: 1)));
  }
  final groupId = await GroupManager(db).createGroupAuto(
      careerId: careerId, name: 'Test', month: 1, idolIds: ids);
  return (careerId: careerId, groupId: groupId, idolIds: ids);
}

Future<Group> groupOf(AppDatabase db, int id) =>
    (db.select(db.groups)..where((t) => t.id.equals(id))).getSingle();

Future<void> setGroup(AppDatabase db, int id, GroupsCompanion c) =>
    (db.update(db.groups)..where((t) => t.id.equals(id))).write(c);

Future<int> wallet(AppDatabase db, int careerId) async =>
    (await (db.select(db.currencyWallets)
              ..where((t) => t.careerId.equals(careerId)))
            .getSingle())
        .fanPoints;

Future<void> setDate(AppDatabase db, int careerId, int y, int m, int w) =>
    (db.update(db.playerCareers)..where((t) => t.id.equals(careerId))).write(
        PlayerCareersCompanion(
            currentYear: Value(y),
            currentMonth: Value(m),
            currentWeek: Value(w)));

/// Gerçek yazı tiplerini yükler; test yazı tipinin kare harfleri taşma
/// ölçümünü yanıltır.
Future<void> loadGameFonts() async {
  const files = {
    'GirlbandPixel': ['GirlbandPixel'],
    'Baloo2': [
      'Baloo2-Regular',
      'Baloo2-Medium',
      'Baloo2-SemiBold',
      'Baloo2-Bold',
      'Baloo2-ExtraBold'
    ],
  };
  for (final e in files.entries) {
    final loader = FontLoader(e.key);
    for (final f in e.value) {
      loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await loader.load();
  }
}

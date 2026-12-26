import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/domain/game_logic/career_slots.dart';
import 'package:girlband_sim/domain/game_logic/game_clock.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  test('üç menajer kariyeri yan yana yaşar, eski kayıt 1. yere geçer', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = openTestDb();
    addTearDown(db.close);
    final clock = GameClock(db);
    final old = await clock.startNewCareer(agencyName: 'Eski');
    final slots = CareerSlots(db, prefs);
    expect((await slots.load()).map((c) => c?.id), [old, null, null]);

    final third = await slots.start(2,
        agencyName: 'Uc', budget: 20000, difficulty: 'medium');
    expect((await slots.load()).map((c) => c?.id), [old, null, third]);
    expect((await clock.getActiveCareer())!.id, third);
    expect(await db.select(db.careerHistories).get(), isEmpty);

    // Seçilen ilerler, öteki yerinde kalır.
    await slots.select(0);
    await clock.advanceWeek((await clock.getActiveCareer())!);
    final all = await slots.load();
    expect((all[0]!.currentWeek != all[2]!.currentWeek), isTrue);

    await slots.remove(2);
    expect((await slots.load()).map((c) => c?.id), [old, null, null]);
    expect(await db.select(db.careerHistories).get(), hasLength(1));
    expect((await clock.getActiveCareer())!.id, old);
  });
}

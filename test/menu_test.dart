import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/data/database/app_database.dart';
import 'package:girlband_sim/main.dart';
import 'package:girlband_sim/pixel/pixel.dart';
import 'package:girlband_sim/providers/database_provider.dart';
import 'package:girlband_sim/providers/usage_limits.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadGameFonts);

  late AppDatabase db;
  late SharedPreferences prefs;
  setUp(() async {
    // Eski açık tema tercihi kalmış bir kurulum gibi.
    SharedPreferences.setMockInitialValues({'darkTheme': false});
    prefs = await SharedPreferences.getInstance();
    db = openTestDb();
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)));
      await t.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> start(WidgetTester t, {double textScale = 1}) async {
    t.view.physicalSize = const Size(1080, 1920); // 360x640 dp
    t.view.devicePixelRatio = 3;
    t.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(ProviderScope(overrides: [
      databaseProvider.overrideWithValue(db),
      sharedPrefsProvider.overrideWithValue(prefs),
    ], child: const MyApp()));
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    await settle(t);
    await t.pump(const Duration(milliseconds: 500));
  }

  Future<void> tapText(WidgetTester t, String s) async {
    await t.ensureVisible(find.text(s));
    await t.pump();
    await t.tap(find.text(s));
    await settle(t);
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull, reason: s);
  }

  for (final scale in [1.0, 1.5]) {
    testWidgets('menü, ayarlar ve yeni kariyer taşmaz (yazı x$scale)',
        (t) async {
      final c = await t.runAsync(() => debutedCareer(db));
      await t.runAsync(() => (db.update(db.playerCareers)
            ..where((x) => x.id.equals(c!.careerId)))
          .write(const PlayerCareersCompanion(
              agencyName: Value('WWWWWWWWWWWWWWWWWWWWWWWW'))));
      await start(t, textScale: scale);
      expect(t.takeException(), isNull);
      expect(PixelSettings.simpleText, scale >= 1.3);
      expect(find.textContaining('Devam Et'), findsOneWidget);

      await tapText(t, 'Ayarlar');
      final before = PixelSettings.simpleText;
      await tapText(t, 'Sade yazı');
      expect(PixelSettings.simpleText, !before);
      expect(prefs.getBool('simpleText'), !before);
      await tapText(t, 'Sakin ışıklar');
      expect(prefs.getBool('calmLights'), isTrue);
      await tapText(t, 'Tüm Veriyi Sıfırla');
      expect(find.text('Emin misin?'), findsOneWidget);
      await tapText(t, 'Vazgeç');
      await t.tap(find.byTooltip('Geri'));
      await settle(t);
      await t.pump(const Duration(milliseconds: 400));

      await tapText(t, 'Kariyer');
      await tapText(t, 'Menajer Kariyeri');
      // Var olan kariyer 1. yerde; ötekiler boş.
      expect(find.text('2. yer boş'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('ajans_1')));
      await settle(t);
      await tapText(t, 'Vazgeç');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 61));
    });
  }

  testWidgets('seçilen ad ve zorlukla kariyer başlar', (t) async {
    await start(t);
    await tapText(t, 'Kariyer');
    await tapText(t, 'Menajer Kariyeri');
    await t.tap(find.byKey(const ValueKey('ajans_0')));
    await settle(t);
    await t.enterText(find.byType(TextField), 'Neon Ajans');
    await tapText(t, 'Zor: 10.000₺');
    await tapText(t, 'Başla');
    final career =
        await t.runAsync(() => db.select(db.playerCareers).getSingle());
    expect(career!.agencyName, 'Neon Ajans');
    expect(career.difficulty, 'hard');
    expect(await t.runAsync(() => wallet(db, career.id)), 10000);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 61));
  });
}

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/data/database/app_database.dart';
import 'package:girlband_sim/domain/game_logic/game_clock.dart';
import 'package:girlband_sim/main.dart';
import 'package:girlband_sim/providers/career_controller.dart';
import 'package:girlband_sim/providers/database_provider.dart';
import 'package:girlband_sim/providers/usage_limits.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;

  setUpAll(loadGameFonts);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = openTestDb();
  });
  tearDown(() => db.close());

  ProviderContainer container() => ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        sharedPrefsProvider.overrideWithValue(prefs),
      ]);

  test('kullanılan haklar yeniden başlatınca geri gelmez, dönemle sıfırlanır',
      () async {
    final c = await debutedCareer(db);
    final a = container();
    await a.read(activeCareerProvider.future);
    await a.read(usageProvider.notifier).use(UsageKind.pr);
    await a.read(usageProvider.notifier).use(UsageKind.vacation);
    a.dispose();

    final b = container(); // "uygulama yeniden açıldı"
    await b.read(activeCareerProvider.future);
    expect(b.read(usageProvider)[UsageKind.pr], 1);
    expect(b.read(usageProvider)[UsageKind.vacation], 1);

    await setDate(db, c.careerId, 1, 1, 2); // yeni hafta, aynı ay
    b.invalidate(activeCareerProvider);
    await b.read(activeCareerProvider.future);
    expect(b.read(usageProvider)[UsageKind.pr], isNull);
    expect(b.read(usageProvider)[UsageKind.vacation], 1);
    b.dispose();
  });

  test('aynı anda iki "İlerle" tek hafta ilerletir', () async {
    await debutedCareer(db);
    final a = container();
    await a.read(activeCareerProvider.future);
    final n = a.read(activeCareerProvider.notifier);
    final r = await Future.wait([n.nextWeek(), n.nextWeek()]);
    expect(r.where((x) => x != null).length, 1);
    expect(a.read(activeCareerProvider).value!.currentWeek, 2);
    a.dispose();
  });

  // Gerçek (asenkron) veritabanı işleri bitsin, sonra kareleri çiz.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 12; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)));
      await t.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> start(WidgetTester t, (double, double, double) screen) async {
    t.view.physicalSize = Size(screen.$1, screen.$2);
    t.view.devicePixelRatio = screen.$3;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(overrides: [
      databaseProvider.overrideWithValue(db),
      sharedPrefsProvider.overrideWithValue(prefs),
      inGameProvider.overrideWith((ref) => true),
      onboardingShownProvider.overrideWith((ref) => true),
    ], child: const MyApp()));
    await t.pump(const Duration(seconds: 3));
    await settle(t);
    expect(t.takeException(), isNull, reason: 'ana ekran');
  }

  Future<void> stop(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 61));
  }

  /// Ekranı en alta kadar kaydırır; görünmeyen kısımlar da çizilsin.
  Future<void> scrollThrough(WidgetTester t, String where) async {
    final s = find.byType(Scrollable);
    if (s.evaluate().isEmpty) return;
    for (var i = 0; i < 5; i++) {
      await t.drag(s.first, const Offset(0, -500), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 200));
      expect(t.takeException(), isNull, reason: where);
    }
  }

  Future<void> openRoomByTap(WidgetTester t, Room r) async {
    final f = find.byKey(ValueKey('oda_${r.name}'));
    await t.ensureVisible(f);
    await t.pump(const Duration(milliseconds: 300));
    // Odadaki karakterlere değil, üst kenara dokun
    await t.tapAt(t.getTopLeft(f) + const Offset(20, 60));
    await settle(t);
    expect(t.takeException(), isNull, reason: r.label);
  }

  Future<void> back(WidgetTester t) async {
    await t.tap(find.bySemanticsLabel('Geri').first);
    await settle(t);
  }

  const screens = [
    (1080.0, 1920.0, 3.0), // 360×640
    (1080.0, 2220.0, 3.0), // 360×740
    (1081.0, 2402.0, 2.625), // 412×915
  ];
  for (final screen in screens) {
    testWidgets('debüt sonrası bütün odalar taşmadan açılır $screen',
        (t) async {
      final semantics = t.ensureSemantics();
      final c = (await t.runAsync(() => debutedCareer(db)))!;
      await t.runAsync(() => setGroup(
          db,
          c.groupId,
          const GroupsCompanion(
              socialFollowers: Value(1650000),
              totalPopularity: Value(3400000),
              scandalHeat: Value(40))));
      await start(t, screen);
      for (final r in Room.values) {
        await openRoomByTap(t, r);
        expect(find.byType(RoomScreen), findsOneWidget, reason: r.label);
        if (r == Room.ofis) {
          for (final tab in ['İşler', 'Para', 'Rakipler', 'Kararlar']) {
            await t.tap(find.text(tab).first);
            await settle(t);
            await scrollThrough(t, 'Ofis / $tab');
          }
        } else {
          await scrollThrough(t, r.label);
        }
        await back(t);
        expect(find.byType(RoomScreen), findsNothing);
      }

      await t.tap(find.text('Program'));
      await settle(t);
      expect(t.takeException(), isNull);
      await t.tap(find.bySemanticsLabel('Stüdyo').first);
      await settle(t);
      final plans = await t.runAsync(() => db.select(db.weeklyPlans).get());
      expect(plans!.single.activity, 'studyo');
      await scrollThrough(t, 'Program');
      await back(t);

      await t.tap(find.text('Haftayı bitir'));
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.textContaining('2. Hafta'), findsOneWidget);
      semantics.dispose();
      await stop(t);
    });
  }

  testWidgets('seçme ve eleme dönemi: kilitli odalar ve yönlendirme',
      (t) async {
    final semantics = t.ensureSemantics();
    final careerId =
        (await t.runAsync(() => GameClock(db).startNewCareer(budget: 50000)))!;
    await start(t, screens[1]);
    expect(find.text('Seçmelere git'), findsOneWidget);
    await openRoomByTap(t, Room.kafe);
    expect(find.byType(RoomScreen), findsNothing);
    expect(find.textContaining('debütten sonra'), findsOneWidget);
    await openRoomByTap(t, Room.sahne);
    await scrollThrough(t, 'Seçmeler');
    await stop(t);

    await t.runAsync(() async {
      final chars = await (db.select(db.generatedCharacters)
            ..where((x) => x.careerId.equals(careerId))
            ..limit(20))
          .get();
      for (final c in chars) {
        await db.into(db.playerIdols).insert(PlayerIdolsCompanion.insert(
            careerId: careerId, characterId: c.id, recruitedMonth: 1));
      }
      await db
          .update(db.playerCareers)
          .write(const PlayerCareersCompanion(phase: Value('elimination')));
    });
    await start(t, screens[1]);
    for (final r in [Room.sahne, Room.prova, Room.yatakhane, Room.ofis]) {
      await openRoomByTap(t, r);
      expect(find.byType(RoomScreen), findsOneWidget, reason: r.label);
      await scrollThrough(t, r.label);
      await back(t);
    }
    semantics.dispose();
    await stop(t);
  });

  testWidgets('ritim oyunu açılır, çalınır ve sonuç gösterir', (t) async {
    final semantics = t.ensureSemantics();
    final c = (await t.runAsync(() => debutedCareer(db, budget: 500000)))!;
    await t.runAsync(() => setGroup(
        db, c.groupId, const GroupsCompanion(socialFollowers: Value(900000))));
    await start(t, screens[0]);
    await openRoomByTap(t, Room.sahne);
    await t.ensureVisible(find.text('Konser').first);
    await t.tap(find.text('Konser').first);
    await settle(t);
    await t.tap(find.textContaining('Salon').first);
    await settle(t);
    expect(find.byType(RhythmScreen), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.ensureVisible(find.text('Başla'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Başla'));
    await settle(t);
    expect(find.textContaining('Seri'), findsOneWidget);
    await t.tapAt(const Offset(60, 500));
    await t.pump(const Duration(milliseconds: 50));
    expect(t.takeException(), isNull);
    await t.binding.handlePopRoute(); // yarıda bırak: konser yine verilir
    await settle(t);
    expect(find.byType(RhythmScreen), findsNothing);
    final g = await t.runAsync(() => groupOf(db, c.groupId));
    expect(g!.lastConcertMonth, 1);
    semantics.dispose();
    await stop(t);
  });
}

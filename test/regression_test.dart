import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/data/database/app_database.dart';
import 'package:girlband_sim/domain/game_logic/achievement_manager.dart';
import 'package:girlband_sim/domain/game_logic/album_manager.dart';
import 'package:girlband_sim/domain/game_logic/event_engine.dart';
import 'package:girlband_sim/domain/game_logic/game_clock.dart';
import 'package:girlband_sim/domain/game_logic/global_achievement_manager.dart';
import 'package:girlband_sim/domain/game_logic/pr_manager.dart';
import 'package:girlband_sim/domain/game_logic/social_manager.dart';
import 'package:girlband_sim/domain/game_logic/song_manager.dart';
import 'package:girlband_sim/domain/game_logic/training_manager.dart';

import 'helpers.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = openTestDb());
  tearDown(() => db.close());

  Future<int> addEvent(int careerId, int groupId, String type,
      {List<int> idols = const []}) async {
    final id = await db.into(db.events).insert(EventsCompanion.insert(
        careerId: careerId,
        groupId: Value(groupId),
        eventType: type,
        title: type,
        monthOccurred: 1,
        requiresDecision: const Value(true)));
    for (final i in idols) {
      await db
          .into(db.eventAffectedIdols)
          .insert(EventAffectedIdolsCompanion.insert(eventId: id, idolId: i));
    }
    return id;
  }

  test('şarkı skandalı, konseptin itibar/skandal etkisini ezmez', () async {
    final c = await debutedCareer(db);
    // Skandal garantili: nevrotiklik yüksek + şans üst sınırı 0.95 → tekrarla
    const lyric = LyricOption(
        profile: 'Politik',
        description: '',
        qualityBonus: 60,
        driftPerMonth: 1,
        scandalChance: 5,
        icon: Icons.abc,
        color: Colors.red);
    for (var i = 0; i < 40; i++) {
      await setGroup(db, c.groupId,
          const GroupsCompanion(reputation: Value(50), scandalHeat: Value(0)));
      final r = await SongManager(db).releaseSong(
          groupId: c.groupId,
          careerId: c.careerId,
          title: 'T$i',
          genre: 'Pop',
          month: 4,
          absMonth: i + 1,
          groupPower: 60,
          avgChemistry: 50,
          titleQualityBonus: 0,
          lyricOption: lyric,
          hasMusicVideo: false,
          conceptRep: 3,
          conceptScandal: 6);
      if (!r.scandalTriggered) continue;
      final g = await groupOf(db, c.groupId);
      expect(g.scandalHeat, 36);
      expect(g.reputation, 43);
      return;
    }
    fail('skandal hiç tetiklenmedi');
  });

  test('tartışmalı sponsor hem anlaşma hem tepki sadakat cezasını uygular',
      () async {
    final c = await debutedCareer(db);
    final volt = PRManager.sponsorPool.first; // sadakat -6, tepki -5
    await PRManager(db).signSponsorOffer(c.careerId, 1, volt, 1000);
    expect((await groupOf(db, c.groupId)).fandomLoyalty, 50 - 6 - 5);
  });

  test('prova değerlendirmesi potansiyel tavanını aşırmaz', () async {
    final c = await debutedCareer(db);
    for (var i = 0; i < 60; i++) {
      await TrainingManager(db).evaluatePractice(c.careerId, i % 3, i);
    }
    for (final id in c.idolIds) {
      final idol = await (db.select(db.playerIdols)
            ..where((t) => t.id.equals(id)))
          .getSingle();
      final ch = await (db.select(db.generatedCharacters)
            ..where((t) => t.id.equals(idol.characterId)))
          .getSingle();
      expect(ch.vocalSkill + idol.vocalBonus,
          lessThanOrEqualTo(ch.vocalPotential));
      expect(ch.rapSkill + idol.rapBonus, lessThanOrEqualTo(ch.rapPotential));
    }
  });

  test('Hanedan başarımı tam 3. kariyer bitince açılır', () async {
    for (var i = 0; i < 3; i++) {
      final id = await GameClock(db).startNewCareer();
      await GameClock(db).endCareer(id);
    }
    expect(
        await GlobalAchievementManager(db).unlockedKeys(), contains('dynasty'));
  });

  test('aynı kariyeri iki kez arşivlemek çökmez', () async {
    final id = await GameClock(db).startNewCareer();
    await GameClock(db).endCareer(id);
    await GameClock(db).endCareer(id);
    expect((await db.select(db.careerHistories).get()).length, 1);
  });

  test('yedeğe almak "Kusursuz Kariyer"i bozmaz', () async {
    final c = await debutedCareer(db);
    await setGroup(
        db, c.groupId, const GroupsCompanion(totalPopularity: Value(90000000)));
    final gm = GameClock(db);
    await (db.update(db.groupMembers)
          ..where((t) => t.idolId.equals(c.idolIds.first)))
        .write(const GroupMembersCompanion(leaveMonth: Value(2)));
    await (db.update(db.playerIdols)
          ..where((t) => t.id.equals(c.idolIds.first)))
        .write(const PlayerIdolsCompanion(status: Value('reserve')));
    await gm.endCareer(c.careerId);
    expect(await GlobalAchievementManager(db).unlockedKeys(),
        contains('flawless'));
  });

  test('ana hedef, Koleksiyoncu daha önce açılmış olsa da kutlanır (bir kez)',
      () async {
    final c = await debutedCareer(db);
    await GlobalAchievementManager(db).unlock('completionist');
    for (final d in AchievementManager.coreDefs) {
      await AchievementManager(db).unlockOne(c.careerId, d.$1, 1);
    }
    final clock = GameClock(db);
    final r1 = await clock.advanceWeek((await clock.getActiveCareer())!);
    expect(r1.careerGoalReached, isTrue);
    final r2 = await clock.advanceWeek((await clock.getActiveCareer())!);
    expect(r2.careerGoalReached, isFalse);
  });

  test('yılbaşında çıkan Rodez olayı doğru mutlak ayı kaydeder', () async {
    final c = await debutedCareer(db);
    await setGroup(
        db, c.groupId, const GroupsCompanion(socialFollowers: Value(60000)));
    await setDate(db, c.careerId, 1, 12, 4);
    final clock = GameClock(db);
    await clock.advanceWeek((await clock.getActiveCareer())!);
    expect((await groupOf(db, c.groupId)).lastRodezMonth, 13);
  });

  test('olaylar mutlak ay ile kaydedilir', () async {
    final c = await debutedCareer(db);
    await setDate(db, c.careerId, 2, 3, 4);
    final clock = GameClock(db);
    await clock.advanceWeek((await clock.getActiveCareer())!);
    final news = await (db.select(db.events)
          ..where((t) => t.eventType.equals('news_auto')))
        .getSingle();
    expect(news.monthOccurred, 16);
  });

  test('parası yetmeyen karar uygulanmaz, olay beklemede kalır', () async {
    final c = await debutedCareer(db, budget: 100);
    final ev = await addEvent(c.careerId, c.groupId, 'morale_quit_threat',
        idols: [c.idolIds.first]);
    final res = await EventEngine(db).resolveEvent(ev, 0);
    expect(res.ok, isFalse);
    expect(await wallet(db, c.careerId), 100);
    final row =
        await (db.select(db.events)..where((t) => t.id.equals(ev))).getSingle();
    expect(row.resolved, isFalse);
  });

  test('karar sonucu, oyuncuya gerçek sonucu döndürür', () async {
    final c = await debutedCareer(db);
    final ev = await addEvent(c.careerId, c.groupId, 'rival_battle',
        idols: [c.idolIds.first]);
    final res = await EventEngine(db).resolveEvent(ev, 0);
    expect(res.ok, isTrue);
    expect(res.outcome, matches(RegExp('ZAFER|Mağlubiyet')));
  });

  test('megastar düeti reddedilirse ana hedef kilitlenmez, sonra tekrar gelir',
      () async {
    final c = await debutedCareer(db);
    await setGroup(
        db, c.groupId, const GroupsCompanion(socialFollowers: Value(2500000)));
    final ev = await addEvent(c.careerId, c.groupId, 'megastar_duet');
    await EventEngine(db).resolveEvent(ev, 1); // reddet
    final e = EventEngine(db);
    Future<int> count() async => (await (db.select(db.events)
              ..where((t) => t.eventType.equals('megastar_duet')))
            .get())
        .length;
    await e.generateWeeklyEvents(c.careerId, 3, false);
    expect(await count(), 1, reason: 'hemen tekrar gelmemeli');
    // Araya giren rastgele kararlar teklifi engellemesin
    await db
        .update(db.events)
        .write(const EventsCompanion(resolved: Value(true)));
    await e.generateWeeklyEvents(c.careerId, 7, false);
    expect(await count(), 2, reason: '6 ay sonra tekrar gelmeli');
  });

  test('aynı kariyerde adayların isimleri tekrar etmez', () async {
    final id = await GameClock(db).startNewCareer();
    final chars = await (db.select(db.generatedCharacters)
          ..where((t) => t.careerId.equals(id)))
        .get();
    expect(chars.map((c) => c.name).toSet().length, chars.length);
  });

  test('sıfırlama genel başarımları da siler', () async {
    await GlobalAchievementManager(db).unlock('tycoon');
    await db.resetAllData();
    expect(await GlobalAchievementManager(db).unlockedKeys(), isEmpty);
  });

  test('albüm önizlemesindeki erişim gerçek sonuçla aynıdır', () async {
    final c = await debutedCareer(db);
    await setGroup(
        db, c.groupId, const GroupsCompanion(totalPopularity: Value(2000000)));
    final ids = <int>[];
    for (var i = 0; i < 3; i++) {
      ids.add(await db.into(db.songs).insert(SongsCompanion.insert(
          groupId: c.groupId,
          title: 'S$i',
          releaseMonth: 1,
          qualityScore: const Value(80))));
    }
    final am = AlbumManager(db);
    final q = await am.quote(c.careerId, c.groupId, ids, 'standart');
    final r = await am.releaseAlbum(
        careerId: c.careerId,
        groupId: c.groupId,
        title: 'A',
        absMonth: 1,
        songIds: ids,
        concept: 'standart');
    expect(q.popBoost, r.popBoost);
  });

  test('kullanıcı adı Türkçe İ harfini bozmaz', () {
    expect(SocialManager.handleFor('İpek Işık'), '@ipek_isik');
  });
}

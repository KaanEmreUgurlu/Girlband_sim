import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/data/database/app_database.dart';
import 'package:girlband_sim/domain/game_logic/event_engine.dart';
import 'package:girlband_sim/domain/game_logic/game_clock.dart';
import 'package:girlband_sim/domain/game_logic/perks.dart';
import 'package:girlband_sim/domain/game_logic/program_manager.dart';
import 'package:girlband_sim/audio/concert_chart.dart';
import 'package:girlband_sim/domain/game_logic/concert_manager.dart';
import 'package:girlband_sim/domain/game_logic/rhythm.dart';
import 'package:girlband_sim/domain/game_logic/rival_manager.dart';
import 'package:girlband_sim/domain/game_logic/song_manager.dart';
import 'package:girlband_sim/domain/game_logic/story_catalog.dart';
import 'package:girlband_sim/domain/game_logic/story_manager.dart';

import 'helpers.dart';

void main() {
  test('sürüm 1 kaydı kayıpsız açılır ve oynanmaya devam eder', () async {
    final dir = Directory.systemTemp.createTempSync('gb');
    final f = File('test/fixtures/kayit_v1.sqlite')
        .copySync('${dir.path}/kayit.sqlite');
    final db = AppDatabase.forTesting(NativeDatabase(f));
    addTearDown(() async {
      await db.close();
      dir.deleteSync(recursive: true);
    });
    final career = (await GameClock(db).getActiveCareer())!;
    expect((career.currentMonth, career.currentWeek), (3, 2));
    final g = await db.select(db.groups).getSingle();
    expect(g.groupName, 'Test');
    expect(await db.select(db.playerIdols).get(), hasLength(6));
    await GameClock(db).advanceWeek(career);
    expect(await db.select(db.rivalGroups).get(), hasLength(4));
  });

  group('haftalık program', () {
    late AppDatabase db;
    late ({int careerId, int groupId, List<int> idolIds}) c;
    setUp(() async {
      db = openTestDb();
      c = await debutedCareer(db);
    });
    tearDown(() => db.close());

    Future<PlayerIdol> idol(int id) =>
        (db.select(db.playerIdols)..where((t) => t.id.equals(id))).getSingle();

    test('herkes provadaysa ek etki yoktur', () async {
      final before = await db.select(db.playerIdols).get();
      final g = await groupOf(db, c.groupId);
      expect(await ProgramManager(db).applyWeek(c.careerId), isEmpty);
      expect(await db.select(db.playerIdols).get(), before);
      expect(await groupOf(db, c.groupId), g);
    });

    test('provada olmayan üye eğitilmez, dinlenen toparlanır', () async {
      await db
          .update(db.coaches)
          .write(const CoachesCompanion(isHired: Value(true)));
      await db.update(db.playerIdols).write(
          const PlayerIdolsCompanion(fatigue: Value(70), mood: Value(60)));
      final a = c.idolIds[0], b = c.idolIds[1];
      expect(await ProgramManager(db).restTired(c.careerId), 6);
      await ProgramManager(db).assign(c.careerId, [b], Activity.practice);
      await GameClock(db).advanceWeek((await GameClock(db).getActiveCareer())!);
      final rested = await idol(a), trained = await idol(b);
      expect(rested.vocalBonus + rested.danceBonus + rested.rapBonus, 0);
      expect(rested.fatigue, lessThan(55));
      expect(trained.vocalBonus + trained.danceBonus + trained.rapBonus,
          greaterThan(0));
    });

    test('stüdyo puanı birikir, sınırı aşmaz, şarkıda bir kez harcanır',
        () async {
      final pm = ProgramManager(db);
      await pm.assign(c.careerId, c.idolIds, Activity.studio);
      for (var i = 0; i < 4; i++) {
        await pm.applyWeek(c.careerId);
      }
      expect(await pm.studioPoints(c.careerId), 12);
      final songs = SongManager(db);
      final o = await songs.generateSelectionOptions(
          careerId: c.careerId, groupPower: 60, avgChem: 10);
      await songs.releaseSong(
          groupId: c.groupId,
          careerId: c.careerId,
          title: 'S',
          genre: 'Pop',
          month: 1,
          absMonth: 1,
          groupPower: 60,
          avgChemistry: 10,
          titleQualityBonus: 0,
          lyricOption: o.lyrics.first,
          hasMusicVideo: false);
      expect(await pm.studioPoints(c.careerId), 0);
    });

    test('TV ün ve takipçi, kafe sadakat getirir', () async {
      final g = await groupOf(db, c.groupId);
      final pm = ProgramManager(db);
      await pm.assign(c.careerId, [c.idolIds[0]], Activity.tv);
      await pm.assign(c.careerId, [c.idolIds[1]], Activity.fan);
      await pm.applyWeek(c.careerId);
      final g2 = await groupOf(db, c.groupId);
      expect((await idol(c.idolIds[0])).popularityBonus, 1);
      expect(g2.socialFollowers, greaterThan(g.socialFollowers));
      expect(g2.fandomLoyalty, g.fandomLoyalty + 1);
    });
  });

  group('rakipler', () {
    test('düzenli şarkı çıkarır ve listeye girer', () async {
      final db = openTestDb();
      addTearDown(db.close);
      final c = await debutedCareer(db);
      final rm = RivalManager(db, Random(1));
      for (var w = 1; w <= 48; w++) {
        await rm.advanceWeek(c.careerId, w, (w - 1) ~/ 4 + 1);
      }
      final songs = await db.select(db.rivalSongs).get();
      for (final d in RivalManager.defs) {
        expect(songs.where((s) => s.rivalKey == d.key).length,
            inInclusiveRange(4, 10));
      }
      expect(
          songs.every((s) => s.position == null || s.position! >= 1), isTrue);
      final chart =
          await SongManager(db).generateChartEntries(c.careerId, 12, 48);
      expect(chart, hasLength(20));
      expect(chart.map((e) => e.rank).toSet(), hasLength(20));
    });

    test('aynı ay çıkan şarkı ikisini de geriletir', () async {
      final db = openTestDb();
      addTearDown(db.close);
      final c = await debutedCareer(db);
      final rm = RivalManager(db, Random(2));
      await rm.ensure(c.careerId, 1);
      await db
          .update(db.rivalGroups)
          .write(const RivalGroupsCompanion(lastReleaseWeek: Value(-20)));
      final id = await db.into(db.songs).insert(SongsCompanion.insert(
          groupId: c.groupId,
          title: 'Bizim',
          releaseMonth: 1,
          currentChartPosition: const Value(5)));
      final h = await rm.advanceWeek(c.careerId, 2, 1);
      expect(h.where((x) => x.contains('aynı ay')), hasLength(4));
      final s = await (db.select(db.songs)..where((t) => t.id.equals(id)))
          .getSingle();
      expect(s.currentChartPosition, 5 + 4 * 3);
    });

    test(
        'sadakati düşük üyeye teklif gelir, karar verilebilir; çiçek yatıştırır',
        () async {
      final db = openTestDb();
      addTearDown(db.close);
      final c = await debutedCareer(db);
      await db
          .update(db.playerIdols)
          .write(const PlayerIdolsCompanion(loyalty: Value(10)));
      final rm = RivalManager(db, Random(3));
      Event? ev;
      for (var w = 1; w < 200 && ev == null; w++) {
        await rm.advanceWeek(c.careerId, w, 1);
        ev = await (db.select(db.events)
              ..where((t) => t.eventType.equals('company_poach')))
            .getSingleOrNull();
      }
      expect(ev, isNotNull);
      expect(await EventEngine(db).renderedChoicesForEvent(ev!), hasLength(3));
      expect((await EventEngine(db).resolveEvent(ev.id, 1)).ok, isTrue);

      final before = (await rm.all(c.careerId)).first.heat;
      expect((await rm.sendFlowers(c.careerId, 'manifesto')).ok, isTrue);
      expect((await rm.all(c.careerId)).first.heat, max(0, before - 15));
    });
  });

  group('hikâyeler', () {
    test('katalog tutarlı: her düğümde bedava yol, geçerli bağlantı', () {
      expect(kStories, hasLength(8));
      for (final s in kStories) {
        final reached = {s.nodes.keys.first};
        for (final n in s.nodes.entries) {
          expect(n.value.choices.length, inInclusiveRange(2, 3));
          expect(n.value.choices.any((c) => c.effect.money >= 0), isTrue,
              reason: '${s.key}/${n.key}');
          for (final c in n.value.choices) {
            if (c.next == null) {
              expect(c.perk, isNotNull, reason: '${s.key}/${n.key}');
            } else {
              expect(s.nodes.keys, contains(c.next));
              reached.add(c.next!);
            }
            if (!s.pair) {
              expect('${c.label}${c.outcome}', isNot(contains('{other}')));
            }
          }
        }
        expect(reached, s.nodes.keys.toSet());
      }
    });

    for (final story in kStories) {
      test('${story.key}: her seçim yolu sonuna kadar oynanır', () async {
        for (var path = 0; path < 6; path++) {
          final db = openTestDb();
          final c = await debutedCareer(db);
          final arc = await db.into(db.storyArcs).insertReturning(
              StoryArcsCompanion.insert(
                  careerId: c.careerId,
                  storyKey: story.key,
                  idolId: c.idolIds[0],
                  partnerId: Value(story.pair ? c.idolIds[1] : null),
                  node: '1',
                  nextWeek: 1));
          final sm = StoryManager(db);
          for (var step = 0; step < 3; step++) {
            final m = 1 + step * 2;
            await setDate(db, c.careerId, 1, m, 1);
            expect(await sm.advanceWeek(c.careerId, (m - 1) * 4 + 1, m),
                isNotNull);
            final ev = await (db.select(db.events)
                  ..where((t) =>
                      t.requiresDecision.equals(true) &
                      t.resolved.equals(false)))
                .getSingle();
            final engine = EventEngine(db);
            final ch = await engine.renderedChoicesForEvent(ev);
            for (final x in [
              ev.title,
              ev.description!,
              ...ch.map((e) => e.label + e.outcome)
            ]) {
              expect(x, isNot(contains('{')));
            }
            final r = await engine.resolveEvent(
                ev.id, (path + step * (path ~/ 3)) % ch.length);
            expect(r.ok, isTrue);
          }
          final done = await (db.select(db.storyArcs)
                ..where((t) => t.id.equals(arc.id)))
              .getSingle();
          expect(done.status, 'done');
          final perks = await PerkBook(db).forIdols([c.idolIds[0]]);
          expect(perks[c.idolIds[0]], hasLength(1));
          await db.close();
        }
      });
    }

    test('kendiliğinden başlar; üye ayrılırsa kapanır', () async {
      final db = openTestDb();
      addTearDown(db.close);
      final c = await debutedCareer(db);
      final sm = StoryManager(db, Random(4));
      String? first;
      var week = 5;
      for (; week < 80 && first == null; week++) {
        first = await sm.advanceWeek(c.careerId, week, 2);
      }
      expect(first, isNotNull);
      final arc = (await sm.active(c.careerId))!;
      await db
          .update(db.events)
          .write(const EventsCompanion(resolved: Value(true)));
      await (db.update(db.groupMembers)
            ..where((t) => t.idolId.equals(arc.idolId)))
          .write(const GroupMembersCompanion(leaveMonth: Value(2)));
      await sm.advanceWeek(c.careerId, week + 5, 3);
      expect(await sm.active(c.careerId), isNull);
    });
  });

  group('ritim oyunu', () {
    test('notalar sıralı, çalınabilir ve zorlukla artar', () {
      var last = 0;
      for (final n in kConcertNotes) {
        expect(n.$1, greaterThan(last));
        expect(n.$1, lessThan(kConcertMs - 300));
        last = n.$1;
      }
      final c = [
        for (final l in RhythmLevel.values)
          RhythmJudge(l, kConcertNotes).notes.length
      ];
      expect(c[0], greaterThan(20));
      expect(c[1], greaterThan(c[0]));
      expect(c[2], greaterThan(c[1]));
    });

    test('kusursuz, iyi, kaçan ve hiç oynamama', () {
      final j = RhythmJudge(RhythmLevel.zor, kConcertNotes);
      for (final n in j.notes) {
        expect(j.hit(n.lane, n.ms + 20), Verdict.perfect);
      }
      expect(j.bonus, closeTo(.15, 1e-9));
      expect(j.stars, 3);

      final k =
          RhythmJudge(RhythmLevel.kolay, const [(1000, 0, 1), (2000, 1, 1)]);
      expect(k.hit(0, 500), isNull); // erken dokunma ceza değil
      expect(k.hit(1, 1000), isNull); // yanlış şerit
      expect(k.hit(0, 1120), Verdict.good);
      expect(k.sweep(2500), 1);
      expect(k.combo, 0);
      expect(k.bestCombo, 1);
      expect(RhythmJudge(RhythmLevel.kolay, kConcertNotes).bonus, 0);
    });

    test('konser: ön kontrol bir şey yazmaz, katkı yalnızca hasılata eklenir',
        () async {
      Future<int> play(double bonus) async {
        final db = openTestDb();
        final c = await debutedCareer(db, budget: 500000);
        await setGroup(db, c.groupId,
            const GroupsCompanion(socialFollowers: Value(900000)));
        final m = ConcertManager(db);
        final before = await wallet(db, c.careerId);
        expect(
            (await m.holdConcert(c.careerId, 1, dryRun: true)).success, isTrue);
        expect(await wallet(db, c.careerId), before);
        final r = await m.holdConcert(c.careerId, 1, bonus: bonus);
        expect(r.success, isTrue);
        expect((await m.holdConcert(c.careerId, 1)).success, isFalse);
        final gain = await wallet(db, c.careerId) - before;
        await db.close();
        return gain;
      }

      final plain = await play(0),
          best = await play(.15),
          cheat = await play(9);
      expect(best, greaterThan(plain));
      expect(cheat, best);
    });
  });
}

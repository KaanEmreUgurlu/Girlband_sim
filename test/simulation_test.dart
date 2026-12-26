import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/data/database/app_database.dart';
import 'package:girlband_sim/domain/game_logic/album_manager.dart';
import 'package:girlband_sim/domain/game_logic/concert_manager.dart';
import 'package:girlband_sim/domain/game_logic/event_engine.dart';
import 'package:girlband_sim/domain/game_logic/game_clock.dart';
import 'package:girlband_sim/domain/game_logic/group_manager.dart';
import 'package:girlband_sim/domain/game_logic/pr_manager.dart';
import 'package:girlband_sim/domain/game_logic/song_manager.dart';
import 'package:girlband_sim/domain/game_logic/training_manager.dart';

import 'helpers.dart';

/// Basit bir "oyuncu" yıllarca oynar; hiçbir adım çökmemeli ve değerler
/// geçerli aralıkta kalmalı.
void main() {
  for (var run = 0; run < 6; run++) {
    test('4 yıllık kariyer sorunsuz işler (oyuncu $run)', () async {
      final db = openTestDb();
      addTearDown(db.close);
      final rng = Random(run);
      final c = await debutedCareer(db);
      final clock = GameClock(db);
      final songs = SongManager(db);
      final pr = PRManager(db);
      final coaches = await db.select(db.coaches).get();
      for (final d in ['vocal', 'dance', 'rap']) {
        final id = coaches.firstWhere((x) => x.discipline == d).id;
        await (db.update(db.coaches)..where((t) => t.id.equals(id)))
            .write(const CoachesCompanion(isHired: Value(true)));
      }

      var weeks = 0;
      for (; weeks < 4 * 48; weeks++) {
        final career = await clock.getActiveCareer();
        if (career == null) break; // grup dağıldı
        final abs = (career.currentYear - 1) * 12 + career.currentMonth;

        final pending = await (db.select(db.events)
              ..where((t) =>
                  t.requiresDecision.equals(true) & t.resolved.equals(false)))
            .get();
        for (final ev in pending) {
          final e = EventEngine(db);
          final n = e.choicesFor(ev.eventType).length;
          final first = rng.nextInt(n);
          var ok = false;
          for (var k = 0; k < n && !ok; k++) {
            ok = (await e.resolveEvent(ev.id, (first + k) % n)).ok;
          }
          expect(ok, isTrue, reason: '${ev.eventType} kilitlendi');
        }
        final g = await GroupManager(db).getActiveGroup(c.careerId);
        if (g == null) break;

        final gate = await songs.canRelease(c.careerId, abs, 3000);
        if (gate.ok) {
          final power = 50 + rng.nextInt(30);
          final o = await songs.generateSelectionOptions(
              careerId: c.careerId, groupPower: power, avgChem: 20);
          await songs.releaseSong(
              groupId: g.id,
              careerId: c.careerId,
              title: 'S$weeks',
              genre: 'Pop',
              month: career.currentMonth,
              absMonth: abs,
              groupPower: power,
              avgChemistry: 20,
              titleQualityBonus: 5,
              lyricOption: o.lyrics[rng.nextInt(o.lyrics.length)],
              hasMusicVideo: false);
        }
        final camp = PRManager.campaigns[rng.nextInt(7)];
        await pr.runCampaign(c.careerId, abs, camp);
        if ((await pr.canGetSponsor(c.careerId)).ok) {
          final o = (await pr.generateSponsorOffers(c.careerId)).first;
          await pr.signSponsorOffer(c.careerId, abs, o.offer, o.income);
        }
        if (career.currentWeek == 1) {
          await TrainingManager(db).giveVacation(c.careerId);
          await ConcertManager(db).holdConcert(c.careerId, abs);
          final am = AlbumManager(db);
          final ids = (await am.eligibleSongs(g.id)).map((s) => s.id).toList();
          if (ids.length >= 4 &&
              (await am.canRelease(c.careerId, g.id, ids)).ok) {
            await am.releaseAlbum(
                careerId: c.careerId,
                groupId: g.id,
                title: 'A$weeks',
                absMonth: abs,
                songIds: ids,
                concept: 'standart');
          }
        }
        final now = await clock.getActiveCareer();
        if (now != null) await clock.advanceWeek(now);
      }

      final g = await groupOf(db, c.groupId);
      final events = await db.select(db.events).get();
      final career = await db.select(db.playerCareers).getSingle();
      final lastAbs = (career.currentYear - 1) * 12 + career.currentMonth;
      printOnFailure('hafta=$weeks');
      // ignore: avoid_print
      print('oyuncu $run: ${weeks ~/ 4} ay, ${career.status}, '
          'takipçi ${g.socialFollowers}, erişim ${g.totalPopularity}, '
          'kasa ${await wallet(db, c.careerId)}');
      expect(await wallet(db, c.careerId), greaterThanOrEqualTo(0));
      expect(g.reputation, inInclusiveRange(0, 100));
      expect(g.scandalHeat, inInclusiveRange(0, 100));
      expect(events.every((e) => e.monthOccurred <= lastAbs), isTrue);
      final rows = await db.select(db.playerIdols).join([
        innerJoin(db.generatedCharacters,
            db.generatedCharacters.id.equalsExp(db.playerIdols.characterId))
      ]).get();
      for (final r in rows) {
        final i = r.readTable(db.playerIdols);
        final ch = r.readTable(db.generatedCharacters);
        expect(
            ch.vocalSkill + i.vocalBonus, lessThanOrEqualTo(ch.vocalPotential));
      }
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}

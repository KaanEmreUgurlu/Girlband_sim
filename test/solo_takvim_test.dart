import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/domain/solo/solo_game.dart';
import 'package:girlband_sim/domain/solo/solo_state.dart';

SoloGame _new([int seed = 1]) => SoloGame.start(
    name: 'Deniz',
    portrait: 9,
    strength: Skill.vokal,
    weakness: Weakness.sahne,
    rng: Random(seed))
  ..s.flags.add('takvim')
  ..s.event = null;

void _week(SoloGame g) {
  g.s
    ..event = null
    ..pending = []
    ..evaluationDue = false
    ..money = 50000
    ..energy = 100;
  g.endWeek();
}

void main() {
  test('her ajansın tek seçme günü vardır', () {
    final g = _new();
    final kozmik = agencyOf('kozmik');
    expect(g.auditionBlocked(kozmik), 'Seçme 7. haftada.');
    while (g.seasonWeek < 7) {
      _week(g);
    }
    g.s
      ..event = null
      ..energy = 100;
    expect(g.auditionBlocked(kozmik), isNull);
    g.audition(kozmik, 0, 0);
    expect(g.s.phase, SoloPhase.hazirlik);
    expect(g.auditionBlocked(kozmik), 'Bu sezonluk kapı kapandı.');
  });

  test('12 hafta dolunca ikinci sezon, o da dolunca son', () {
    final g = _new();
    for (var i = 0; i < 12; i++) {
      _week(g);
    }
    expect((g.seasonNo, g.seasonWeek), (2, 1));
    g.s.event = null;
    expect(g.auditionBlocked(agencyOf('kozmik')), 'Seçme 7. haftada.');
    for (var i = 0; i < 12; i++) {
      _week(g);
    }
    expect((g.s.phase, g.s.ending), (SoloPhase.son, Ending.veda));
  });

  test('kamp 8 haftadır: 4, 6 ve 8. haftada eleme', () {
    final g = _new()..s.skills = {for (final k in Skill.values) k: 99};
    while (g.seasonWeek < 7) {
      _week(g);
    }
    g.s
      ..event = null
      ..energy = 100;
    expect(g.audition(agencyOf('kozmik'), 1, 3).passed, isTrue);
    final evals = <int>[];
    for (var i = 0; i < 8 && g.trainee; i++) {
      _week(g);
      if (g.s.evaluationDue) {
        evals.add(g.s.traineeWeek);
        g.s.skills = {for (final k in Skill.values) k: 99};
        for (final p in g.s.peers) {
          p.score = 30;
        }
        g.s.event = null;
        g.evaluate(1);
      }
    }
    expect(evals, [4, 6, 8]);
    expect(g.career, isTrue);
  });

  test('sahne yalnızca takvimdeki haftada ve bir kez', () {
    final g = _new();
    expect(g.stageNow, isNull);
    _week(g);
    _week(g);
    g.s
      ..event = null
      ..energy = 100;
    expect(g.stageNow, 'gosteri');
    final charm = g.s.charm;
    g.stage(1);
    expect(g.s.charm, greaterThan(charm));
    expect(g.stagePoints, 2);
    expect(g.stageNow, isNull);
  });

  test('aynı ders üst üste az verir, eski kayıtta değişmez', () {
    final g = _new();
    expect(g.lessonFreshness(Skill.dans), 1);
    expect(g.lessonFreshness(Skill.dans), lessThan(.8));
    expect(g.lessonFreshness(Skill.rap), 1);
    g.s.flags.remove('takvim');
    expect(g.lessonFreshness(Skill.rap), 1);
  });
}

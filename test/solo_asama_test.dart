import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/domain/solo/solo_course.dart';
import 'package:girlband_sim/domain/solo/solo_events.dart';
import 'package:girlband_sim/domain/solo/solo_game.dart';
import 'package:girlband_sim/domain/solo/solo_state.dart';

SoloGame _new(int seed, {String course = 'dans'}) => SoloGame.start(
    name: 'Deniz',
    portrait: 9,
    strength: Skill.vokal,
    weakness: Weakness.sahne,
    course: course,
    rng: Random(seed));

void _week(SoloGame g) {
  g.s
    ..event = null
    ..pending = []
    ..evaluationDue = false
    ..energy = 100;
  g.endWeek();
}

void main() {
  test('kursiyerken akış boş, takipçi paylaşımla az artar', () {
    for (var seed = 0; seed < 30; seed++) {
      final g = _new(seed);
      for (var w = 0; w < 10; w++) {
        _week(g);
      }
      expect(g.s.posts, isEmpty);
      final before = g.s.fans;
      g.share(ShareKind.selfie);
      expect(g.s.fans - before, lessThanOrEqualTo(30));
      expect(g.s.posts.map((p) => p.kind).toSet(), {'ben'});
    }
  });

  test('stajyerken ünlü muamelesi yok', () {
    for (var seed = 0; seed < 40; seed++) {
      final g = _new(seed)..s.event = null;
      g.s.skills = {for (final k in Skill.values) k: 95};
      expect(g.audition(kAgencies.first, 1, 3).passed, isTrue);
      for (var w = 0; w < 3; w++) {
        _week(g);
      }
      for (final p in g.s.posts) {
        expect(p.kind, isNot(anyOf('basin', 'rakip')), reason: p.text);
        expect(p.text, isNot(matches('Komşular|televizyon|Grup|şarkı aynı')),
            reason: p.text);
        for (final o in g.repliesFor(p)) {
          expect(o.label, isNot(matches('Doğum gün|şarkıdan')), reason: p.text);
        }
      }
    }
  });

  test('yeni çıkış yapana stadyum ve marka hikâyesi gelmez', () {
    expect(kMinFans.keys.every((k) => soloEventOf(k) != null), isTrue);
  });

  test('üç kursun çizimleri yerinde', () {
    for (final c in kCourses.keys) {
      final v = _new(1, course: c).venue('prova');
      expect(File('assets/pixel/oda_${v.room}.png').existsSync(), isTrue);
      expect(File('assets/pixel/bina_${v.front}.png').existsSync(), isTrue);
    }
  });

  test('her kursun adı ve her oyunda farklı tanışma', () {
    final texts = <String>{};
    for (var seed = 0; seed < 60; seed++) {
      final g = _new(seed, course: 'rap');
      expect(g.event!.choices.length, 2);
      expect(g.courseName, 'Yeraltı Rap Atölyesi');
      expect(g.venue('prova').name, 'Yeraltı Rap Atölyesi');
      expect((g.venue('prova').room, g.venue('prova').front),
          ('prova_mahalle_rap', 'kurs_rap'));
      final text = g.fill(g.event!.text);
      expect(text, contains(g.s.friend));
      expect(text, contains(g.courseName));
      expect(text, isNot(contains('Karşı dairede')));
      texts.add(g.event!.key);
      g.choose(0);
      expect(g.event, isNull);
    }
    expect(texts.length, greaterThanOrEqualTo(4));
  });
}

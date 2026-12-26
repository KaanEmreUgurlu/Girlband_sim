import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/domain/solo/solo_career_events.dart';
import 'package:girlband_sim/domain/solo/solo_foe_events.dart';
import 'package:girlband_sim/domain/solo/solo_game.dart';
import 'package:girlband_sim/domain/solo/solo_road_events.dart';
import 'package:girlband_sim/domain/solo/solo_state.dart';

import 'solo_hayat_test.dart' show pro, song;

void main() {
  test('turne yılda bir gelir; büyüdükçe yeni rotalar açılır', () {
    final g = pro()..s.songs = [song('A', 3), song('B', 3), song('C', 3)];
    final at = <int>[];
    for (var i = 0; i < 70; i++) {
      g.s
        ..event = null
        ..pending = []
        ..offer = null;
      g.endWeek();
      if (g.s.pending.contains('turne')) at.add(g.s.turn);
    }
    expect(at, [14, 38, 62]);
    g.s.last['yildiz'] = 1;
    expect(g.routes().map((r) => r.key), isNot(contains('dunya')));
    g.s
      ..fans = 2000000
      ..last['yildiz'] = 5;
    expect(g.routes(), hasLength(3));
    expect(g.routes().last.key, 'dunya');
  });

  test('ses harcanır, yorgun ses gece ortasında gidebilir', () {
    final g = pro()..s.pending = ['turne'];
    g.startTour(routeOf('anadolu'));
    expect(g.s.tour!.road, isNotNull);
    g.s.tour!.road = null;
    expect(g.voiceRisk(SingMode.tam), 0);
    expect(g.nightOdds(SingMode.tam), greaterThan(g.nightOdds(SingMode.olcu)));
    final before = g.s.tour!.voice;
    g.playNight(SingMode.olcu);
    expect(g.s.tour!.voice, lessThan(before));
    g.s.tour!
      ..road = null
      ..voice = 10;
    expect(g.voiceRisk(SingMode.tam), greaterThan(.5));
    expect(g.voiceRisk(SingMode.seyirci), lessThan(g.voiceRisk(SingMode.tam)));
  });

  test('bütün turneler biter, yarıda kaydedilip açılabilir', () {
    for (final r in kRoutes) {
      for (var seed = 0; seed < 12; seed++) {
        final base = pro()..s.pending = ['turne'];
        var g = SoloGame(SoloState.decode(base.s.encode())!, Random(seed));
        final rnd = Random(seed);
        g.startTour(r);
        var nights = 0;
        while (g.s.tour != null) {
          final text = g.s.encode();
          expect(SoloState.decode(text)!.encode(), text);
          final c = roadOf(g.s.tour!.road)!.choices;
          final x = g.roadChoice(rnd.nextInt(c.length)) ??
              g.roadChoice(c.indexWhere((x) => x.fx.money >= 0));
          expect(x!.text, isNot(contains('{')));
          g.playNight(SingMode.values[rnd.nextInt(3)], g.lastNight ? .6 : -1);
          nights++;
          if (g.tourOver) {
            expect(g.endTour().effects, isNot(matches(RegExp(r'\d{4}'))));
          }
        }
        expect(nights, r.cities.length);
        expect(g.s.pending, isEmpty);
        expect(g.s.slots, 0);
        expect(g.s.last['turne_sayisi'], 1);
      }
    }
  });

  test('her yol olayında bedava seçenek vardır; solistin yolu grupsuzdur', () {
    for (final e in kRoad) {
      expect(e.choices.where((c) => c.fx.money >= 0), isNotEmpty,
          reason: e.key);
      if (!e.band) {
        final all = e.text + e.choices.map((c) => c.label + c.outcome).join();
        expect(all, isNot(contains('{mate')), reason: e.key);
      }
    }
    expect(kRoad.where((e) => !e.band).length, greaterThanOrEqualTo(6));
  });

  test('ezeli rakip grubunda değildir ve hikâyesi sırayla gelir', () {
    final g = pro();
    expect(g.s.foe, isNotNull);
    expect(g.s.mates.map((p) => p.name), isNot(contains(g.s.rival)));
    expect(g.s.foe!.group, isNot(g.s.group));
    g.s.flags.add('hafif'); // yanıtsız bırakılan kayıp olayı araya girmesin
    final seen = <String>[];
    while (g.s.turn < 140) {
      g.s
        ..event = null
        ..pending = []
        ..offer = null
        ..money = 9000
        ..rel['rival'] = 80;
      g.endWeek();
      if (g.s.event?.startsWith('ezeli_') ?? false) seen.add(g.s.event!);
    }
    expect(seen, [for (var i = 1; i <= 7; i++) 'ezeli_$i', 'ezeli_son_dost']);
    expect({for (final e in kFoeStory) e.key}, containsAll(seen));
  });

  test('rakip aynı grupta debüt ederse rakiplik başkasına geçer', () {
    final g = pro();
    // Eski kayıt: rakip grupta, ezeli rakip daha yok
    g.s
      ..foe = null
      ..rival = g.s.mates.firstWhere((p) => p.name != g.s.friend).name
      ..rel['rival'] = 60
      ..event = null
      ..pending = [];
    final old = g.s.rival;
    g.endWeek();
    expect(g.s.rival, isNot(old));
    expect(g.s.mates.map((p) => p.name), isNot(contains(g.s.rival)));
    expect(relationOf(g.s, keyOf(g.s, old)), greaterThanOrEqualTo(50));
  });

  test('aynı gece çıkan şarkı skoru değiştirir ve listede görünür', () {
    final g = pro()..s.songs = [song('A', 3)];
    g.s.pending = ['sahne'];
    final r = g.release(.8);
    final f = g.s.foe!;
    expect(f.mine + f.hers, 1);
    expect(f.mine == 1, r.position < f.songs.single.position);
    f.songs = [FoeSong('Yine Ben', 2, g.s.turn)];
    expect(g.chart().where((e) => e.artist.contains(g.s.rival)), hasLength(1));
  });

  test('meydan okuma: iyi oyun şansı artırır, el uzatmak arayı düzeltir', () {
    final g = pro()..s.pending = ['kapisma'];
    expect(g.foeOdds(Skill.vokal, .9), greaterThan(g.foeOdds(Skill.vokal, .2)));
    final strong = g.s.foe!.strength;
    for (final k in Skill.values) {
      expect(g.foeSkill(k), lessThanOrEqualTo(g.foeSkill(strong)));
    }
    final rel = relationOf(g.s, 'rival');
    g.faceOff(null);
    expect(relationOf(g.s, 'rival'), rel + 14);
    expect(g.s.foe!.mine + g.s.foe!.hers, 0);
    g.s.pending = ['kapisma'];
    g.faceOff(Skill.dans, .8);
    expect(g.s.foe!.mine + g.s.foe!.hers, 1);
    expect(g.s.pending, isEmpty);
  });

  test('1.6.0 kaydı açılır, rakip ilk dönemde belirir', () {
    final m = jsonDecode(pro().s.encode()) as Map<String, dynamic>
      ..remove('tour')
      ..remove('foe');
    final g = SoloGame(SoloState.decode(jsonEncode(m))!);
    expect(g.s.foe, isNull);
    g.s
      ..event = null
      ..pending = [];
    g.endWeek();
    expect(g.s.foe, isNotNull);
  });
}

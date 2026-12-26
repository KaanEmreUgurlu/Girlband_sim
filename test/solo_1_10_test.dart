import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/domain/solo/mini_games.dart';
import 'package:girlband_sim/domain/solo/solo_events.dart';
import 'package:girlband_sim/domain/solo/solo_game.dart';
import 'package:girlband_sim/domain/solo/solo_state.dart';

void main() {
  group('düello olayı', () {
    SoloGame at() => SoloGame.start(
        name: 'Deniz',
        portrait: 1,
        strength: Skill.dans,
        weakness: Weakness.sahne,
        rng: Random(1));

    test('sonucu düello belirler', () {
      final key = kSoloEvents.firstWhere((e) => e.choices.any((c) => c.duel)).key;
      expect((at()..s.event = key).choose(0, duel: .8)!.text,
          contains('sen aldın'));
      expect((at()..s.event = key).choose(0, duel: .2)!.text,
          contains('seni geçti'));
    });
  });

  group('dans düellosu', () {
    // Işığı takip eder, sıra ondayken çıkan oka doğru yönde kaydırır.
    DuelGame play(double rival, {bool dance = true}) {
      final g = DuelGame(Random(3), rival: rival);
      while (!g.done) {
        final (x, y) = g.spot(g.ms);
        g.aim(x, y);
        g.step(16);
        if (dance && g.arrow != null) g.swipe(g.arrow!);
      }
      return g;
    }

    test('iyi dans eden kazanır, duran kaybeder', () {
      expect(play(.5).score, greaterThan(.5));
      expect(play(.5, dance: false).score, lessThan(.5));
    });

    test('güçlü rakip skoru düşürür', () {
      expect(play(.95).score, lessThan(play(.2).score));
    });

    test('ok yalnız sıra sende ve ışıktayken çıkar, yanlış yön saymaz', () {
      final g = DuelGame(Random(1), rival: .5);
      expect(g.myTurn, isFalse); // önce rakip
      expect(g.arrow, isNull);
      while (!g.myTurn || g.arrow == null) {
        final (x, y) = g.spot(g.ms);
        g.aim(x, y);
        g.step(16);
      }
      final before = g.meter;
      expect(g.swipe((g.arrow! + 1) % 4), isFalse);
      expect(g.meter, lessThan(before));
      expect(g.arrow, isNull); // o ok yandı
    });
  });

  group('giderler', () {
    test('takipçi arttıkça büyür, beş katta durur', () {
      final g = SoloGame.start(
          name: 'Deniz',
          portrait: 1,
          strength: Skill.dans,
          weakness: Weakness.sahne);
      g.s.fans = 0;
      expect(g.priced(900), 900);
      g.s.fans = 450000;
      expect(g.priced(900), 1800);
      expect(g.hairPrice, 400); // hazırlıkta 200 idi
      g.s.fans = 10000000;
      expect(g.priced(900), 4500);
    });
  });

  SoloGame fresh([int seed = 1]) => SoloGame.start(
      name: 'Deniz',
      portrait: 1,
      strength: Skill.dans,
      weakness: Weakness.sahne,
      rng: Random(seed))
    ..s.event = null;

  group('yatırım', () {
    SoloGame rich() => fresh()
      ..s.phase = SoloPhase.kariyer
      ..s.money = 500000;

    test('alınca para düşer, satınca bir kısmı döner, borçta alınmaz', () {
      final g = rich();
      final price = g.venturePrice(Venture.ev);
      expect(g.invest(Venture.ev), isTrue);
      expect(g.s.money, 500000 - price);
      expect(g.invest(Venture.ev), isFalse);
      g.sell(Venture.ev);
      expect(g.s.money, 500000 - price + price * 7 ~/ 10);
      g.s.money = -10;
      expect(g.investBlocked(Venture.ev), isNotNull);
    });

    test('dönem sonunda kazandırır ya da zarar ettirir, kayıtta kalır', () {
      final g = rich()..invest(Venture.mekan);
      final results = <int>{};
      for (var i = 0; i < 60; i++) {
        final before = g.s.money;
        g.ventureTurn([]);
        results.add((g.s.money - before).sign);
      }
      expect(results, {1, -1});
      expect(SoloState.decode(g.s.encode())!.ventures, g.s.ventures);
    });
  });

  group('sağlık', () {
    test('yorgun çalışmak yıpratır, dinlenmek toparlar', () {
      final g = fresh()..s.energy = 30;
      g.act(SoloAction.dans);
      expect(g.s.health, lessThan(100));
      final low = g.s.health;
      g.act(SoloAction.dinlen);
      expect(g.s.health, greaterThan(low));
    });

    test('hasta dersi kapatır, sahne puanını düşürür, iyileşir', () {
      final g = fresh()..fallIll(Ailment.sakatlik);
      expect(g.blocked(SoloAction.dans), contains('Sakatlık'));
      expect(g.blocked(SoloAction.vokal), isNull);
      expect(g.hurtShow(1), closeTo(.6, .001));
      expect(g.hurtShow(-1), -1);
      for (var i = 0; i < 10; i++) {
        g.healthTurn([]);
      }
      expect(g.s.ailment, isNull);
      expect(g.hurtShow(1), 1);
    });

    test('dinlenmeyi seçince sahne bekleyen işten düşer', () {
      final g = fresh()
        ..s.phase = SoloPhase.kariyer
        ..s.pending = ['konser']
        ..fallIll(Ailment.ses);
      g.restStage('konser');
      expect(g.s.pending, isEmpty);
    });

    test('eski kayıt sağlıklı açılır', () {
      final j = jsonDecode(fresh().s.encode()) as Map<String, dynamic>
        ..remove('health')
        ..remove('ailment')
        ..remove('sick')
        ..remove('ventures');
      final s = SoloState.decode(jsonEncode(j))!;
      expect((s.health, s.ailment), (100, null));
      expect(s.ventures, isEmpty);
    });
  });
}

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/domain/solo/solo_career_events.dart';
import 'package:girlband_sim/domain/solo/solo_events.dart';
import 'package:girlband_sim/domain/solo/solo_game.dart';
import 'package:girlband_sim/domain/solo/solo_home.dart';
import 'package:girlband_sim/domain/solo/solo_house_events.dart';
import 'package:girlband_sim/domain/solo/solo_state.dart';
import 'package:girlband_sim/domain/solo/solo_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

SoloGame band([int seed = 1]) {
  final g = SoloGame.start(
      name: 'Deniz',
      portrait: 9,
      strength: Skill.dans,
      weakness: Weakness.sahne,
      rng: Random(seed))
    ..choose(0);
  g.s.skills = {for (final k in Skill.values) k: 95};
  g.audition(kAgencies.first, 1, 6);
  for (final p in g.s.peers) {
    p.score = 40;
  }
  for (final p in g.s.peers.skip(4)) {
    p.out = true;
  }
  g.s
    ..event = null
    ..traineeWeek = 12;
  g.evaluate(1);
  return g..choose(0);
}

void calm(SoloGame g) => g.s
  ..event = null
  ..pending = []
  ..slots = 3
  ..energy = 100;

void main() {
  bool asset(String n) => File('assets/pixel/$n.png').existsSync();

  test('her durumda gidilen yerin iç çizimi, cephesi ve sokağı var', () {
    for (final star in [1, 2, 3, 4, 5]) {
      for (final path in SoloPath.values) {
        final g = band();
        g.s
          ..path = path
          ..last['yildiz'] = star;
        for (var turn = 0; turn < 12; turn++) {
          g.s
            ..turn = turn
            ..last['mekan'] = turn;
          for (final p in ['prova', 'studyo', 'kafe', 'sahne', 'ofis', 'ev']) {
            final v = g.venue(p);
            if (!g.inHouse || p != 'ev') {
              expect(asset('oda_${v.room}'), isTrue, reason: v.room);
            }
            expect(asset('bina_${v.front}'), isTrue, reason: v.front);
            expect(asset('sokak_${v.street}'), isTrue);
          }
        }
      }
    }
    for (final phase in [SoloPhase.hazirlik, SoloPhase.stajyer]) {
      for (final a in [null, for (final a in kAgencies) a.key]) {
        final g = SoloGame.start(
            name: 'A',
            portrait: 1,
            strength: Skill.rap,
            weakness: Weakness.sahne);
        g.s
          ..phase = phase
          ..agency = a;
        for (final p in [
          'prova',
          'studyo',
          'kafe',
          'yatakhane',
          'sahne',
          'ev'
        ]) {
          final v = g.venue(p);
          expect(asset('oda_${v.room}') && asset('bina_${v.front}'), isTrue,
              reason: '$phase $p ${v.room} ${v.front}');
        }
      }
    }
    for (var i = 0; i < kHomes.length; i++) {
      expect(asset('oda_ev$i') && asset('bina_ev$i'), isTrue);
    }
    for (final r in HouseRoom.values) {
      for (var l = 0; l < 3; l++) {
        expect(asset('oda_grup_${r.name}$l') && asset('bina_grup$l'), isTrue);
      }
    }
  });

  test('buluşmalar her seferinde başka mekânda, iş hep aynı kafede', () {
    final g = band();
    final seen = <String>{};
    String? before;
    for (var i = 0; i < 10; i++) {
      calm(g);
      g.act(SoloAction.grup);
      final now = g.venue('kafe').room;
      expect(now, isNot(before));
      before = now;
      seen.add(now);
    }
    expect(seen, hasLength(5));
    calm(g);
    g.s.fans = 100;
    g.act(SoloAction.is_);
    expect(g.venue('kafe').room, 'kafe_neon');
  });

  test('grup evi: debütle gelir, kira almaz, büyür; taşınınca kira başlar', () {
    final g = band();
    expect(g.inHouse, isTrue);
    expect(g.rent, 0);
    expect(g.houseLevel, 0);
    g.s.last['yildiz'] = 5;
    expect(g.houseLevel, 2);
    g.s.money = 5;
    final home = g.s.home;
    expect(g.moveTo(home), isTrue); // kendi evine dönmek parasız
    expect((g.inHouse, g.s.money), (false, 5));
    expect(g.rent, kHomes[home].rent);
    expect(g.moveTo(home), isFalse);
    g.moveToHouse();
    expect(g.inHouse, isTrue);
    g.s.path = SoloPath.solo;
    expect(g.inHouse, isFalse);
  });

  test('kariyer bitince tarih yıl olarak kalır', () {
    final g = band()..s.turn = 110;
    final before = g.dateLabel;
    g.quit();
    expect(g.s.ending, isNotNull);
    expect(g.dateLabel, before);
  });

  test('evde an: dönemde bir kez, hak harcamaz, metni eksiksiz', () {
    for (final r in HouseRoom.values) {
      final g = band(r.index);
      final texts = <String>{};
      for (var i = 0; i < 12; i++) {
        calm(g);
        g.s.used.clear();
        final m = g.houseMoment(r)!;
        expect(m.text, isNot(contains('{')));
        expect(g.s.slots, 3);
        expect(g.houseMoment(r), isNull);
        texts.add(m.text.length.toString());
      }
      expect(texts.length, greaterThan(2));
    }
    expect(kHouseEvents.every((e) => soloEventOf(e.key) != null), isTrue);
  });

  test('sır: ipuçları gelir; doğru tahmin yakınlaştırır, yanlış uzaklaştırır',
      () {
    for (final k in kSecretKinds) {
      final g = band();
      calm(g);
      final who = g.s.mates.first.name;
      final x = Secret(who, k.key, 3, clues: 1);
      g.s.secrets = [x];
      expect(g.confront(x, k.key), isNull); // tek ipucu yetmez
      x.clues = 2;
      expect(g.theories(x), hasLength(3));
      expect(g.theories(x).map((t) => t.key), contains(k.key));
      expect(g.theories(x).first.key, g.theories(x).first.key);
      final key = who == g.s.friend ? 'friend' : 'p:$who';
      int rel() => relationOf(g.s, key);
      final before = rel();
      final wrong = g.theories(x).firstWhere((t) => t.key != k.key);
      final bad = g.confront(x, wrong.key)!;
      expect(bad.right, isFalse);
      expect(rel(), lessThan(before));
      expect(g.confront(x, k.key), isNull); // aynı dönemde bir kez
      g.s.used.clear();
      final low = rel();
      final ok = g.confront(x, k.key)!;
      expect(ok.right, isTrue);
      expect(ok.text, isNot(contains('{')));
      expect(ok.effects, isNot(contains('kisi')));
      expect(rel(), greaterThan(low));
      expect(g.secret, isNull);
      expect(g.s.album.last.key, 'sir_${k.key}');
    }
  });

  test('sorulmayan sır patlar, iki yanlış kapıyı kapatır', () {
    final g = band();
    final x = Secret(g.s.mates.first.name, 'borc', 1, clues: 3);
    g.s
      ..secrets = [x]
      ..turn = 12;
    calm(g);
    final notes = g.endWeek();
    expect(x.state, 'patladi');
    expect(notes.join(), contains('icra'));
    final y = Secret(g.s.mates.last.name, 'aile', 12, clues: 3);
    g.s.secrets = [x, y];
    for (var i = 0; i < 2; i++) {
      calm(g);
      g.s.used.clear();
      g.confront(y, g.theories(y).firstWhere((t) => t.key != 'aile').key);
    }
    expect(y.state, 'kapandi');
  });

  test('kariyerde sırlar kendiliğinden doğar', () {
    var found = 0, clues = 0;
    for (var i = 0; i < 20; i++) {
      final g = band(i);
      for (var w = 0; w < 60; w++) {
        calm(g);
        g.endWeek();
      }
      found += g.s.secrets.length;
      clues += g.s.secrets.fold(0, (a, x) => a + x.clues);
      expect(SoloState.decode(g.s.encode())!.encode(), g.s.encode());
    }
    // ignore: avoid_print
    print('60 dönemde ortalama sır ${found / 20}, ipucu ${clues / 20}');
    expect(found / 20, inInclusiveRange(1, 4));
  });

  test(
      'depo: eski kayıt birinci yerde, kart bir kez yazılır, sıfırlama temizler',
      () async {
    SharedPreferences.setMockInitialValues({'soloSave': band().s.encode()});
    final p = await SharedPreferences.getInstance();
    expect(SoloStore(p).slot, 0);
    expect(SoloStore(p).load()!.name, 'Deniz');
    final two = SoloStore(p, 2);
    await two.save(band(2).s);
    await two.select();
    expect(SoloStore(p).slot, 2);
    final s = two.load()!
      ..ending = Ending.efsane
      ..motto = 'Hiç durma';
    await two.finish(s);
    await two.finish(s);
    expect(two.cards(), hasLength(1));
    expect(two.cards().first.motto, 'Hiç durma');
    expect(two.cards().first.album.map((m) => m.key), contains('debut'));
    expect(SoloStore(p).slot, 0); // dolu olan yere döner
    await p.setStringList(
        'soloCards', ['{bozuk', ...p.getStringList('soloCards')!]);
    expect(two.cards(), hasLength(1));
    await SoloStore(p).clear();
    expect(p.getKeys(), isEmpty);
  });

  test('1.8.0 kaydı açılır: sır ve albüm boş, ev eskisi gibi', () {
    final g = band();
    final j = jsonDecode(g.s.encode()) as Map<String, dynamic>
      ..remove('secrets')
      ..remove('album');
    (j['flags'] as List).remove('grup_evi');
    final s = SoloState.decode(jsonEncode(j))!;
    expect([...s.secrets, ...s.album], isEmpty);
    expect(SoloGame(s).inHouse, isFalse);
    expect(SoloGame(s).hasHouse, isTrue);
  });
}

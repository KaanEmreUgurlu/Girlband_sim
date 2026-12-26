import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/domain/solo/solo_career_events.dart';
import 'package:girlband_sim/domain/solo/solo_game.dart';
import 'package:girlband_sim/domain/solo/solo_lyrics.dart';
import 'package:girlband_sim/domain/solo/solo_messages.dart';
import 'package:girlband_sim/domain/solo/solo_state.dart';

import 'solo_hayat_test.dart' show pro, song;

void main() {
  test('herkesin sabit yeri var, yeteneği yerine uyar ve değişmez', () {
    final g = pro();
    final places = {g.myPart, for (final p in g.s.mates) g.partOf(p)};
    expect(places, {...SongPart.values, null});
    for (final p in g.s.mates) {
      final own = g.partOf(p);
      if (own == null) continue;
      for (final x in SongPart.values) {
        if (x != own) {
          expect(g.mateSkill(p, own), greaterThan(g.mateSkill(p, x)));
        }
      }
    }
    final mine = g.myPart;
    g.s.skills = {for (final k in Skill.values) k: k == mine.skill ? 10 : 90};
    expect(g.myPart, mine);
  });

  test('parça tartışması dört beş şarkıda bir gelir, arada bölümler sabit', () {
    final g = pro();
    final fights = <int>[];
    for (var i = 0; i < 400 && g.s.turn < 140; i++) {
      g.s
        ..event = null
        ..offer = null
        ..energy = 100;
      while (g.s.pending.isNotEmpty) {
        switch (g.s.pending.first) {
          case 'yazim':
            final t = g.trend;
            g.writeSong(t, kStyles.first, 0, 0, g.titles(t).first);
          case 'parca':
            fights.add(g.s.songs.length);
            g.fightForPart(g.myPart, Tactic.ikna);
          case 'sahne':
            for (final l in g.s.draft!.lines) {
              expect(l.singer, isNotEmpty);
            }
            if (!fights.contains(g.s.songs.length)) {
              final mine =
                  g.s.draft!.lines.firstWhere((l) => l.part == g.myPart.name);
              expect(mine.singer, 'Deniz');
            }
            g.release(.6);
          default:
            g.s.pending.removeAt(0);
        }
      }
      g.endWeek();
    }
    expect(fights.first, greaterThanOrEqualTo(4));
    for (var i = 1; i < fights.length; i++) {
      expect(fights[i] - fights[i - 1], inInclusiveRange(4, 5));
    }
    expect(fights.length, greaterThan(2));
  });

  SoloGame withExtra(int seed) {
    final g = pro(seed);
    g.writeSong(g.trend, kStyles.first, 0, 0, 'Deneme');
    g.s.turn = 3;
    g.askExtra();
    expect(g.s.pending, ['ek']);
    final x = SongPart.values
        .firstWhere((p) => p != g.myPart && p != SongPart.merkez);
    g.s.song = 60;
    expect(g.fightForPart(x, Tactic.beste).won, isTrue);
    expect(g.extraPart, x);
    return g;
  }

  test('ek bölüm: iyi sahne patlatır, kötü sahne batırır, geçmek nötrdür', () {
    final before = pro(4).s.fans;
    final a = withExtra(4), b = withExtra(4), c = withExtra(4);
    a.release(.95);
    b.release(.1);
    c.release(-1);
    expect([a, b, c].map((g) => g.s.last['ek_sonuc']), [1, 2, 3]);
    expect(a.s.fans, greaterThan(before + 9000));
    expect(b.s.fans, lessThan(c.s.fans));
    expect(a.s.posts.where((p) => p.text.contains('Deniz')).length,
        greaterThan(2));
    expect(a.s.flags.any((f) => f.startsWith('cokyonlu:')), isTrue);
    expect(a.extraPart, isNull);
    // Aynı şarkı için ikinci istek olmaz.
    final d = withExtra(5);
    expect(d.extraBlocked(), contains('zaten'));
  });

  test('sahneleri şirket getirir; büyük grup kulübe çıkmaz', () {
    for (final (fans, no, some) in [
      (3000, {'arena', 'stadyum', 'avrupa', 'marka'}, 3),
      (90000, {'kulup', 'meydan'}, 3),
      (1100000, {'kulup', 'meydan', 'okul', 'salon', 'festival'}, 3),
    ]) {
      for (var t = 7; t < 144; t += 8) {
        final g = pro()
          ..s.fans = fans
          ..s.last.remove('yildiz')
          ..s.turn = t;
        final l = g.gigs();
        expect(l, hasLength(some));
        expect(l.map((x) => x.kind.key).toSet().intersection(no), isEmpty);
        expect(l.map((x) => x.title), g.gigs().map((x) => x.title));
        for (final x in l) {
          expect(g.gigOdds(x), inInclusiveRange(.08, .96));
          expect(g.gigOdds(x, 1), greaterThanOrEqualTo(g.gigOdds(x, 0)));
        }
      }
    }
    expect(pro().showBlocked(), contains('şirket'));
  });

  test('konser zorunlu gelir ve iyi performans daha çok doldurur', () {
    final g = pro()..s.songs = [song('A', 3), song('B', 9)];
    g.s.turn = 6;
    g.endWeek();
    expect(g.s.pending, contains('konser'));
    var good = 0, bad = 0;
    for (var i = 0; i < 200; i++) {
      final a = pro(i), b = pro(i);
      if (a.playGig(a.gigs().last, 1).full) good++;
      if (b.playGig(b.gigs().last, 0).full) bad++;
    }
    expect(good, greaterThan(bad + 30));
  });

  test('mesajlar: hepsi tutarlı, cevap etkiler, cevapsız kalan kırılır', () {
    expect(kMessages.map((m) => m.key).toSet(), hasLength(kMessages.length));
    for (final m in kMessages) {
      expect(m.replies.length, inInclusiveRange(2, 3), reason: m.key);
      expect(m.replies.any((r) => r.fx.money >= 0), isTrue, reason: m.key);
      for (final r in m.replies) {
        if (r.next != null) {
          expect(messageOf(r.next!)!.follow, isTrue, reason: r.next);
        }
      }
    }
    final g = pro();
    Post ask(String key, String name) =>
        Post(key, name, messageOf(key)!.text, g.s.week, 0);
    g.s
      ..rel['anne'] = 50
      ..chats = [ask('anne_ziyaret', 'Annen')];
    g.replyChat(g.s.chats.first, 0);
    expect(relationOf(g.s, 'anne'), 58);
    expect(g.replyChat(g.s.chats.first, 1), isNull); // bir kez
    g.endWeek();
    expect(g.s.chats.first.kind, 'anne_geldi');
    g.s
      ..event = null
      ..pending = []
      ..chats = [ask('menajer_plan', 'Menajer')];
    final trust = relationOf(g.s, 'menajer');
    g.endWeek();
    g.s
      ..event = null
      ..pending = [];
    g.endWeek();
    expect(g.s.chats.last.reply, -2);
    expect(relationOf(g.s, 'menajer'), lessThan(trust));
  });

  test('kişilik seçimlerle belirir ve oyunu değiştirir', () {
    final g = pro();
    expect(g.persona, isNull);
    final trust = g.trust;
    g.s.traits = {'sadik': 12, 'asi': 3};
    expect(g.persona, Persona.sadik);
    expect(g.trust, greaterThan(trust));
    g.s.traits = {'asi': 12};
    expect(g.persona, Persona.asi);
    expect(g.trust, lessThan(trust));
    g.s.traits = {'asi': 12, 'sadik': 11};
    expect(g.persona, isNull);
    final h = pro();
    final odds = h.partChance(h.myPart, Tactic.ikna);
    h.s.traits = {'hirsli': 12};
    expect(h.partChance(h.myPart, Tactic.ikna), greaterThanOrEqualTo(odds));
  });

  test('1.5.0 kaydı açılır: yer, telefon ve kişilik baştan başlar', () {
    final g = pro()..s.songs = [song('A', 3)];
    final m = jsonDecode(g.s.encode()) as Map<String, dynamic>
      ..remove('chats')
      ..remove('traits');
    (m['last'] as Map).remove('yer');
    final h = SoloGame(SoloState.decode(jsonEncode(m))!);
    expect(h.s.chats, isEmpty);
    expect(h.persona, isNull);
    h.endWeek();
    expect(h.s.last['yer'], h.myPart.index);
    final text = h.s.encode();
    expect(SoloState.decode(text)!.encode(), text);
  });
}

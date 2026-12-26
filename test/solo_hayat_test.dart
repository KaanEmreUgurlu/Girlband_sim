import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/domain/solo/mini_games.dart';
import 'package:girlband_sim/domain/solo/solo_career_events.dart';
import 'package:girlband_sim/domain/solo/solo_events.dart';
import 'package:girlband_sim/domain/solo/solo_game.dart';
import 'package:girlband_sim/domain/solo/solo_home.dart';
import 'package:girlband_sim/domain/solo/solo_lyrics.dart';
import 'package:girlband_sim/domain/solo/solo_people.dart';
import 'package:girlband_sim/domain/solo/solo_state.dart';

SoloGame pro([int seed = 1]) {
  final g = SoloGame.start(
      name: 'Deniz',
      portrait: 9,
      strength: Skill.vokal,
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
  g.choose(0);
  g.s
    ..event = null
    ..pending = []
    ..slots = 3
    ..energy = 100
    ..image = 60
    ..fans = 60000;
  return g;
}

SongRecord song(String t, int pos, {String theme = 'ask', int drift = 3}) =>
    SongRecord(t, pos, 0, 30, theme: theme, drift: drift);

void main() {
  test('şarkı: yaz, bölümü kap, kaydet, çıkar; sözler ve söyleyenler kalır',
      () {
    final g = pro();
    g.s.pending = ['yazim'];
    final t = g.trend;
    g.writeSong(t, styleOf('duygusal'), 1, 0, g.titles(t).first);
    final title = g.s.draft!.title;
    expect(g.s.draft!.lines.map((l) => l.part),
        ['merkez', 'nakarat', 'rap', 'dans']);
    expect(g.s.draft!.lines.first.text, t.verse[1]);
    final r = g.fightForPart(SongPart.nakarat, Tactic.paylas);
    for (final l in g.s.draft!.lines) {
      expect(l.singer, isNotEmpty);
    }
    expect(g.s.draft!.lines.any((l) => l.singer.contains('Deniz')), isTrue,
        reason: '${r.won}');
    expect(g.record(1), 100);
    final rec = g.release(.8);
    expect((rec.title, rec.theme, rec.lines.length), (title, t.key, 4));
    expect(g.s.draft, isNull);
    // Kayıttan sonra da sözler durur
    final back = SoloState.decode(g.s.encode())!;
    expect(back.songs.last.lines.last.singer, rec.lines.last.singer);
  });

  test('gündem, tarz ve iyi kayıt şarkıyı yükseltir', () {
    double avg(bool good) {
      var sum = 0;
      for (var i = 0; i < 150; i++) {
        final g = pro(i);
        g.s.skills = {for (final k in Skill.values) k: 88};
        g.writeSong(good ? g.trend : g.themes.last,
            styleOf(good ? 'duygusal' : 'viral'), 0, 0, 'X');
        g.record(good ? 1 : 0);
        sum += g.release(.5).position;
      }
      return sum / 150;
    }

    expect(avg(true) + 4, lessThan(avg(false)));
  });

  test('liste: şarkı zamanla düşer, 15 sıra tekildir', () {
    final g = pro();
    g.s
      ..songs = [song('A', 2), song('B', 2)]
      ..turn = 1;
    final c = g.chart();
    expect(c.map((e) => e.pos), [for (var i = 1; i <= 15; i++) i]);
    expect(c.where((e) => e.mine).map((e) => e.title).toSet(), {'A', 'B'});
    g.s.turn = 60;
    expect(g.positionNow(g.s.songs.first), isNull);
  });

  SongRecord demo(SoloGame g, String t, {double p = 1}) {
    g.s
      ..slots = 3
      ..energy = 100;
    final th = g.trend;
    return g.recordVault(g.compose(th, kStyles.first, 0, 0, t).draft, p);
  }

  test('albüm: çıkmamış kayıt ister, kayıtlar albümle ilk kez duyulur', () {
    final g = pro();
    g.s.songs = [song('A', 3), song('B', 9), song('C', 20), song('D', 5)];
    expect(
        g.albumBlocked(g.singles, AlbumConcept.standart), contains('çıkmamış'));
    demo(g, 'E');
    demo(g, 'F');
    expect(g.s.songs, hasLength(4)); // listeye çıkmaz
    expect(g.chart().any((e) => e.title == 'E'), isFalse);
    expect(g.titles(g.trend), isNot(contains('E')));
    final t = g.albumPool;
    expect(t, hasLength(6));
    expect(g.albumBlocked(t, AlbumConcept.canli), contains('konser'));
    expect(g.albumBlocked(t, AlbumConcept.hikaye), isNull);
    final back = SoloState.decode(g.s.encode())!;
    expect(back.vault.map((x) => x.title), ['E', 'F']);
    final fans = g.s.fans;
    final a = g.releaseAlbum(t, 'İlk', AlbumConcept.hikaye, 2, 'A');
    expect(a.sales, greaterThan(0));
    expect(a.position, inInclusiveRange(1, 40));
    expect(g.s.fans, greaterThan(fans));
    expect(g.s.vault, isEmpty);
    expect(g.s.songs.map((x) => x.title), containsAll(['E', 'F']));
    expect(g.albumPool, isEmpty);
    demo(g, 'G');
    expect(
        g.albumBlocked(g.albumPool, AlbumConcept.standart), contains('bekle'));
  });

  test('sızan kayıt sürprizini yitirir ya da hemen tekli olur', () {
    final g = pro();
    demo(g, 'E');
    demo(g, 'F');
    g.s
      ..demo = 'E'
      ..event = 'kayit_sizinti';
    expect(g.fill(g.event!.text), contains('"E"'));
    g.choose(1);
    expect(g.leaked(g.s.vault.first), isTrue);
    g.s
      ..demo = 'F'
      ..event = 'kayit_sizinti';
    g.choose(0);
    expect(g.s.vault.single.title, 'E');
    expect(g.s.songs.last.title, 'F');
  });

  test('gruptayken son söz menajerin, soloda senin', () {
    var yes = 0;
    for (var i = 0; i < 200; i++) {
      final g = pro(1)..s.turn = i;
      g.s.rel['menajer'] = 40;
      if (g.decideConcept(AlbumConcept.canli) == AlbumConcept.canli) yes++;
      expect(g.decideConcept(AlbumConcept.canli),
          g.decideConcept(AlbumConcept.canli)); // ısrar işe yaramaz
    }
    expect(yes, inInclusiveRange(60, 160));
    final g = pro();
    final money = g.s.money;
    g.propose(kCampaigns.first);
    expect(g.s.money, money); // parayı ajans öder
    expect(g.propose(kCampaigns.first).ok, isFalse);
    g.s.path = SoloPath.solo;
    expect(g.decideConcept(AlbumConcept.canli), AlbumConcept.canli);
    expect(g.hookOdds(g.trend), 1);
  });

  test('yalnız beş yakın soğur; yer değiştirince biri çıkar', () {
    final g = pro(3);
    for (final c in kContacts.take(6)) {
      g.s.circle = [...g.s.circle, c.name];
      g.s.rel['c:${c.name}'] = 50;
    }
    final near = g.closeKeys();
    expect(near, hasLength(5));
    expect(near.first, 'anne');
    final far =
        'c:${kContacts.map((c) => c.name).firstWhere((n) => !near.contains('c:$n'))}';
    g.s.event = null;
    for (var i = 0; i < 5; i++) {
      g.s
        ..event = null
        ..pending = [];
      final before = relationOf(g.s, far);
      g.endWeek();
      expect(relationOf(g.s, far), before);
    }
    g.bringClose(far);
    expect(g.closeKeys(), hasLength(5));
    expect(g.closeKeys(), contains(far));
    expect(g.closeKeys(), contains('anne'));
  });

  test('araç: alınır, seçilir, kayıttan döner; minibüs dördüncü yıldızda', () {
    final g = pro();
    expect(g.ride, Ride.yuru);
    g.s.money = 70000;
    expect(g.takeRide(Ride.motor), isTrue);
    expect(g.takeRide(Ride.araba), isTrue);
    expect((g.ride, g.s.money), (Ride.araba, 7000));
    expect(g.takeRide(Ride.motor), isFalse); // zaten senin, yalnız seçilir
    expect((g.ride, g.s.money), (Ride.motor, 7000));
    expect(SoloGame(SoloState.decode(g.s.encode())!).ride, Ride.motor);
    expect(g.rideBlocked(Ride.minibus), isNotNull);
    g.s.last['yildiz'] = 4;
    expect(g.rideBlocked(Ride.minibus), isNull);
  });

  test('yıldız seviyesi törenle yükselir, düşmez, gelir ve gider büyür', () {
    final g = pro();
    expect(g.star, 1);
    final low = g.monthlyPay;
    g.endWeek();
    expect(g.s.pending, contains('yildiz'));
    g.starSeen();
    expect(g.star, 2); // 60.000'in biraz altına inmişti
    g.s
      ..fans = 1050000
      ..pending = []
      ..event = null;
    g.endWeek();
    expect(g.star, 5);
    g.s.fans = 60000;
    expect(g.star, 5);
    expect(g.monthlyPay, greaterThan(low));
    g.s
      ..turn = 1
      ..pending = []
      ..event = null;
    g.endWeek();
    expect(g.s.bill.any((l) => l.startsWith('Vergi (%25)|-')), isTrue);
    expect(g.s.bill, contains('Ekip ve yaşam|-15000'));
  });

  group('teklifler', () {
    SoloGame offered(String kind, String from, [int seed = 1]) {
      final g = pro(seed);
      g.s
        ..offer = '$kind|$from|10000'
        ..pending = ['transfer'];
      return g;
    }

    test('başka grup: yeni dört üye, kırılan hayranlar, oyun sürer', () {
      final g = offered('grup', 'Neon Kuğu');
      final team = g.s.group;
      g.s
        ..turn = 12
        ..songs = [song('A', 3)]
        ..vault = [song('B', 3)];
      final old = {for (final p in g.s.mates) p.name};
      final love = relationOf(g.s, 'hayran'), fans = g.s.fans;
      expect(g.answerOffer(0).good, isTrue);
      expect(
          (g.s.group, g.s.agency, g.s.offer), ('Neon Kuğu', 'neon_kugu', null));
      expect(g.s.mates, hasLength(4));
      expect(g.s.mates.any((p) => old.contains(p.name)), isFalse);
      expect(
          {g.s.portrait, for (final p in g.s.mates) p.portrait}, hasLength(5));
      expect(g.albumPool, isEmpty); // eski şarkılar eski grubun
      expect(g.artistOf(g.s.songs.first), team);
      expect(relationOf(g.s, 'hayran'), lessThan(love));
      expect(g.s.fans, lessThan(fans));
      for (var i = 0; i < 8; i++) {
        g.s
          ..event = null
          ..pending = [];
        g.endWeek();
      }
      expect(g.release(.5).position, inInclusiveRange(1, 50));
    });
    test('solo menajer: kararlar sana geçer', () {
      final g = offered('solo', 'Cem Aral');
      expect(g.scoutLine('Cem Aral'), contains('kapıya'));
      g.answerOffer(0);
      expect((g.boss, g.s.pending.isEmpty), (true, true));
    });
    test('koz ve ret kadroyu bozmaz', () {
      for (final i in [1, 2]) {
        final g = offered('solo', 'Cem Aral', i);
        g.answerOffer(i);
        expect((g.s.path, g.s.offer), (SoloPath.grup, null));
      }
    });
    test('aday ve stajyerken de gelir', () {
      final kinds = <String>{};
      for (var i = 0; i < 300; i++) {
        final g = SoloGame.start(
            name: 'Deniz',
            portrait: 9,
            strength: Skill.dans,
            weakness: Weakness.sahne,
            rng: Random(i))
          ..choose(0);
        g.s.skills = {for (final k in Skill.values) k: 90};
        if (i.isEven) g.audition(kAgencies.first, 1, 6);
        if (i.isOdd) g.s.week = 14;
        for (var w = 0; w < 6 && g.s.offer == null; w++) {
          g.s
            ..event = null
            ..evaluationDue = false;
          g.endWeek();
        }
        final o = g.offer;
        if (o == null) continue;
        kinds.add('${g.s.phase.name}:${o.kind}');
        g.answerOffer(0);
        expect(g.trainee, o.kind == 'davet');
        if (g.career) {
          expect(g.s.mates, hasLength(4));
          expect(g.boss, o.kind == 'solo');
          expect(SoloState.decode(g.s.encode()), isNotNull);
        }
      }
      expect(kinds, {'hazirlik:davet', 'stajyer:solo', 'stajyer:grup'});
    });
  });

  test('grupça linç dört dönem sürer ve takipçi götürür', () {
    final g = pro();
    g.s
      ..event = 'linc_gec'
      ..who = g.s.mates.first.name;
    g.choose(1);
    expect(g.backlashLeft, 4);
    final fans = g.s.fans;
    final notes = g.endWeek();
    expect(notes.join(), contains('Linç sürüyor'));
    expect(g.s.fans, lessThan(fans));
    for (var i = 0; i < 4; i++) {
      g.s
        ..event = null
        ..pending = [];
      g.endWeek();
    }
    expect(g.backlashLeft, 0);
    // Konserdeki kıvılcım olaya dönüşür, bir kez.
    g.s
      ..event = null
      ..pending = []
      ..last['kivilcim'] = g.s.turn;
    g.endWeek();
    if (g.s.event?.startsWith('linc_') ?? false) {
      expect(g.s.last.containsKey('kivilcim'), isFalse);
    }
  });

  test('1.4.0 kaydı açılır ve sürer', () {
    final g = pro();
    final m = jsonDecode(g.s.encode()) as Map<String, dynamic>;
    for (final k in const ['close', 'vault', 'ride', 'offer', 'demo']) {
      m.remove(k);
    }
    (m['last'] as Map).remove('yildiz');
    (m['flags'] as List).add('al:araba');
    final h = SoloGame(SoloState.decode(jsonEncode(m))!, Random(2));
    expect((h.ride, h.star), (Ride.araba, 2));
    h.endWeek();
    expect(h.s.pending, isNot(contains('yildiz')));
    expect(h.s.close, hasLength(5));
  });

  test('akış: yorum gelir, cevap bir kez ve sınırlı verilir', () {
    final g = pro();
    for (var i = 0; i < 12 && g.s.ending == null; i++) {
      g.s
        ..event = null
        ..pending = [];
      g.endWeek();
    }
    expect(g.s.posts, isNotEmpty);
    expect(g.s.posts.length, lessThanOrEqualTo(36));
    for (final p in g.s.posts) {
      expect(p.text, isNot(contains('{')));
    }
    g.s.used.clear();
    final open = g.s.posts
        .where((p) => p.reply < 0 && g.repliesFor(p).isNotEmpty)
        .toList();
    for (final p in open.take(4)) {
      g.answer(p, 0);
      expect(p.answer, isNotEmpty);
      expect(g.answer(p, 0), isNull);
    }
    expect(g.repliesLeft, 0);
    final fresh = Post('hayran', 'a', 'b', 1, 1);
    expect(g.answer(fresh, 0), contains('yeterince'));
    expect(fresh.reply, -1);
    g.share(ShareKind.selfie);
    expect(g.shareBlocked(ShareKind.selfie), isNotNull);
    expect(g.s.posts.any((p) => p.kind == 'ben'), isTrue);
  });

  test('aşk teklifle başlar, ilgilenilmezse biter', () {
    final g = pro();
    expect(g.s.love, 0);
    g.s
      ..star = 'Rüzgâr'
      ..pending = ['teklif'];
    g.answerCrush(false);
    expect((g.s.love, g.s.partner), (0, null));
    expect(g.s.circle, contains('Rüzgâr'));
    g.s
      ..star = 'Mavi'
      ..pending = ['teklif'];
    g.answerCrush(true);
    expect((g.s.love, g.s.partner), (1, 'Mavi'));
    final start = relationOf(g.s, 'c:Mavi');
    for (var i = 0; i < 4; i++) {
      g.s
        ..event = null
        ..pending = [];
      g.endWeek();
    }
    expect(relationOf(g.s, 'c:Mavi'), lessThan(start - 12));
    g.s
      ..event = 'ask_ayrilik'
      ..pending = [];
    g.choose(0);
    expect((g.s.love, g.s.partner), (0, null));
  });

  test('üyeyle görüşülmezse ilişki düşer, görüşülürse korunur', () {
    int after(bool meet) {
      final g = pro(3);
      final name = g.s.mates.first.name, key = keyOf(g.s, name);
      g.s.rel[key] = 60;
      if (key == 'friend') g.s.bond = 60;
      for (var i = 0; i < 6; i++) {
        g.s
          ..event = null
          ..pending = [];
        if (meet) {
          g.meet(g.bonds().firstWhere((b) => b.name == name), gift: false);
        }
        g.endWeek();
      }
      return relationOf(g.s, key);
    }

    expect(after(false), lessThan(52));
    expect(after(true), greaterThan(60));
  });

  test('ünlü çevre eski dosta duvar örer; kapı açılınca kalkar', () {
    final g = pro();
    for (final c in kContacts.take(3)) {
      g.s.circle = [...g.s.circle, c.name];
      g.s.rel['c:${c.name}'] = 50;
    }
    g.s.friend = 'Eski Dost';
    expect(g.walled, isTrue);
    final b = g.bonds().firstWhere((b) => b.name == 'Eski Dost');
    expect(g.meetSlots(b), 2);
    g.s.flags.add('kapi_acik');
    expect(g.meetSlots(b), 1);
  });

  test('annenin kaybı: beşte bir, tek sefer, geri gelmez; ayar kapatır', () {
    var hit = 0, mild = 0;
    for (var i = 0; i < 200; i++) {
      for (final off in [false, true]) {
        final g = pro(i);
        g.s.turn = 28;
        if (off) g.s.flags.add('hafif');
        for (var k = 0; k < 114 && g.s.ending == null; k++) {
          g.s
            ..event = null
            ..pending = [];
          g.endWeek();
          if (g.s.event == 'anne_kayip') {
            off ? mild++ : hit++;
            g.choose(0);
            expect(g.s.flags, contains('anne_yok'));
            expect(g.bonds().any((b) => b.key == 'anne'), isFalse);
            expect(g.griefLeft, greaterThan(0));
            expect(g.themes.first.key, 'anne');
            g.s
              ..event = null
              ..pending = []
              ..mood = 100;
            g.endWeek();
            expect(g.s.mood, lessThanOrEqualTo(55));
          }
        }
      }
    }
    expect(hit, inInclusiveRange(25, 55));
    expect(mild, 0);
  });

  test('marka, koç ve ay sonu hesabı tutar', () {
    final g = pro();
    final b = g.offers.firstWhere((b) => g.dealBlocked(b) == null);
    expect(g.sign(b), isTrue);
    g.toggleCoach(kCoaches.first);
    g.s.turn = 1;
    final before = g.s.money;
    g.endWeek();
    final sum = g.s.bill
        .map((l) => int.parse(l.split('|')[1]))
        .fold(0, (a, v) => a + v);
    expect(g.s.bill.any((l) => l.startsWith(b.name)), isTrue);
    // Kiranın yarısı önceki tura aittir; başarım primi ayrıca gelir.
    final rent = kHomes[g.s.home].rent;
    final prize = g.s.badges.length * 500;
    expect(g.s.money - before, sum + (g.inHouse ? 0 : rent) + prize);
    // İmaj çökünce marka gider
    g.s
      ..image = 0
      ..turn = 3
      ..event = null
      ..pending = [];
    g.endWeek();
    expect(g.s.deals, isEmpty);
  });

  test('1.3.0 kaydı açılır ve oyun sürer', () {
    final g = pro();
    final m = jsonDecode(g.s.encode()) as Map<String, dynamic>;
    for (final k in const [
      'love', 'partner', 'circle', 'star', 'posts', 'draft', 'albums', //
      'deals', 'coaches', 'badges', 'bill', 'caffeine'
    ]) {
      m.remove(k);
    }
    final s = SoloState.decode(jsonEncode(m))!;
    final h = SoloGame(s, Random(2));
    s
      ..turn = 4 // şarkı döngüsünün ortası, taslak yok
      ..pending = [];
    h.endWeek();
    if (s.pending.contains('sahne')) h.release(.5);
    expect(s.songs, hasLength(1));
  });

  test('her olay metninin yer tutucuları dolar, adı geçen yüzler vardır', () {
    final g = pro();
    g.s
      ..partner = 'Mavi'
      ..love = 2
      ..star = 'Pelin'
      ..who = g.s.mates.first.name
      ..who2 = g.s.mates.last.name;
    for (final e in [...kSoloEvents, ...kCareerEvents]) {
      final all = [
        e.title, e.text, //
        for (final c in e.choices) ...[c.label, c.outcome, c.bad ?? '']
      ].join(' ');
      expect(g.fill(all), isNot(contains('{')), reason: e.key);
    }
    for (final id in [motherPortrait, for (final c in kContacts) c.portrait]) {
      expect(File('assets/portraits/$id.png').existsSync(), isTrue);
    }
    expect(kContacts.map((c) => c.name).toSet(), hasLength(kContacts.length));
  });

  group('mini oyunlar', () {
    test('sahne akışı: ışığı izleyen kazanır, duran kaybeder', () {
      for (var i = 0; i < 30; i++) {
        final f = FlowGame(Random(i)), z = FlowGame(Random(i));
        while (!f.done) {
          // İnsan gibi 220 ms geriden gelir.
          final (x, y) = f.spot(0, max(0, f.ms - 220));
          f
            ..aim(x, y)
            ..step(16);
          z.step(16);
          final all = {for (var k = 0; k < 5; k++) f.spot(k, f.ms)};
          expect(all, hasLength(5));
        }
        expect(f.score, greaterThan(.7), reason: 'tohum $i');
        expect(z.score, lessThan(.5));
      }
    });
    test('nota avı: takip eden kazanır, basmayan kaybeder', () {
      double run(bool Function(VoiceGame) hold, int seed) {
        final v = VoiceGame(Random(seed));
        while (!v.done) {
          v.step(16, hold(v));
        }
        return v.score;
      }

      for (var i = 0; i < 30; i++) {
        expect(run((v) => v.pitch < v.target(v.ms + 220), i), greaterThan(.75),
            reason: 'tohum $i');
        expect(run((_) => false, i), lessThan(.5));
      }
    });
    test('koreografi: doğru dizi ilerletir, iki hata bitirir', () {
      final d = DanceGame(Random(1));
      while (!d.done) {
        expect(d.press(d.steps[d.entered]), isTrue);
      }
      expect(d.score, 1);
      final e = DanceGame(Random(1));
      expect(e.press((e.steps[0] + 1) % 4), isFalse);
      expect(e.done, isFalse);
      e.press((e.steps[0] + 1) % 4);
      expect((e.done, e.score), (true, 0));
    });
    test('kafiye: hızlı doğru tam puan, boş geçmek sıfır', () {
      final r = RhymeGame(Random(4));
      while (!r.done) {
        r.pick(r.deck[r.index].right, 0);
      }
      expect(r.score, closeTo(1, .001));
      final z = RhymeGame(Random(4));
      while (!z.done) {
        z.pick(null, RhymeGame.timeMs);
      }
      expect(z.score, 0);
    });
  });
}

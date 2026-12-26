import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/domain/solo/solo_career_events.dart';
import 'package:girlband_sim/domain/solo/solo_cast_events.dart';
import 'package:girlband_sim/domain/solo/solo_game.dart';
import 'package:girlband_sim/domain/solo/solo_jury.dart';
import 'package:girlband_sim/domain/solo/solo_lyrics.dart';
import 'package:girlband_sim/domain/solo/solo_state.dart';
import 'package:girlband_sim/pixel/gorunus.dart';
import 'package:girlband_sim/pixel/gorunus_veri.dart';

SoloGame fresh([int seed = 1]) => SoloGame.start(
    name: 'Deniz',
    portrait: 7,
    strength: Skill.dans,
    weakness: Weakness.sahne,
    rng: Random(seed))
  ..choose(0);

SoloGame pro([int seed = 1, void Function(SoloGame)? before]) {
  final g = fresh(seed);
  before?.call(g);
  g.s.skills = {for (final k in Skill.values) k: 95};
  g.audition(kAgencies.first, 1, 6);
  for (final p in g.s.peers) {
    p.score = 40;
  }
  g.s
    ..event = null
    ..traineeWeek = 12;
  for (final p in g.s.peers.skip(4)) {
    p.out = true;
  }
  g
    ..evaluate(1)
    ..choose(0);
  g.s
    ..fans = 50000
    ..money = 50000;
  return g;
}

void main() {
  test('geçmiş: ad çakışmaz, beşten fazla olmaz, yarışan aday olur', () {
    final g = fresh();
    expect(g.addPerson('kurs', g.s.friend, 30), isFalse);
    expect(g.addPerson('kurs', 'Deniz', 30), isFalse);
    expect(g.addPerson('kurs', '  ', 30), isFalse);
    expect(g.addPerson('kurs', ' Pelinsu ', 30, joins: true), isTrue);
    expect(g.addPerson('kurs', 'Başka', 31), isFalse);
    expect(g.addPerson('cocukluk', 'Pelinsu', 31), isFalse);
    expect(g.addPerson('hoca', 'Nermin Hoca', 31, joins: true), isTrue);
    expect(personOf(g.s, 'hoca')!.joins, isFalse);
    for (final (i, t) in ['cocukluk', 'eski', 'gizli'].indexed) {
      expect(g.addPerson(t, g.freeName(), 40 + i, joins: true), isTrue);
    }
    expect(g.addPerson('kardes', g.freeName(), 41), isFalse);
    expect(g.s.cast.map((p) => p.name).toSet(), hasLength(5));
    expect(relationOf(g.s, keyOf(g.s, 'Pelinsu')), tieOf('kurs').start);
    g.s.skills = {for (final k in Skill.values) k: 95};
    expect(g.audition(kAgencies.first, 1, 6).passed, isTrue);
    expect(g.s.peers, hasLength(9));
    expect(g.s.peers.map((p) => p.name).toSet(), hasLength(9));
    expect(g.s.peers.map((p) => p.portrait).toSet(), hasLength(9));
    expect(g.s.peers.where((p) => p.name == 'Pelinsu'), hasLength(1));
    // Aynı kişi ilişkilerde bir kez görünür.
    final keys = g.bonds().map((b) => b.key).toList();
    expect(keys.toSet(), hasLength(keys.length));
  });

  test('geçmişten kopya kişi: grup arkadaşı sevgili olunca bir kez görünür',
      () {
    final g = pro(2, (g) => g.addPerson('gizli', 'Aras', 33, joins: true));
    g.s
      ..mates[0] = Peer('Aras', 33, 60)
      ..event = 'k_gizli_3'
      ..kisi = 'Aras';
    while (g.s.love == 0) {
      g.s.event = 'k_gizli_3';
      g.choose(0);
    }
    expect((g.s.partner, g.s.love), ('Aras', 2));
    final keys = g.bonds().map((b) => b.key).toList();
    expect(keys.toSet(), hasLength(keys.length));
  });

  test('ayrılık, barışma ve kapanan defter', () {
    final g = pro(3);
    g.s
      ..love = 2
      ..partner = 'Rüzgâr'
      ..rel['c:Rüzgâr'] = 80;
    expect(g.leavePartner(), isNotNull);
    expect((g.s.love, g.s.partner, g.s.ex), (0, null, 'Rüzgâr'));
    expect(relationOf(g.s, 'c:Rüzgâr'), 40);
    for (var i = 0; i < 60 && g.s.love == 0; i++) {
      g.s
        ..slots = 3
        ..used.clear();
      expect(g.tryReunite(), isNotNull);
    }
    expect((g.s.love, g.s.partner, g.s.ex), (2, 'Rüzgâr', null));
    expect(g.tryReunite(), isNull);
    g.s.event = 'ex_ucuncu';
    g.choose(2);
    expect((g.s.love, g.s.ex), (0, null));
  });

  test('sağlıksız ilişki: her adımda çıkış var, hafif hikâyede hiç yok', () {
    for (final e in kCareerEvents.where((e) => e.key.startsWith('tk_'))) {
      if (const {'tk_sonra', 'tk_donus'}.contains(e.key)) continue;
      expect(e.choices.any((c) => c.flag == 'ayril_son'), isTrue,
          reason: e.key);
    }
    final g = pro(4);
    g.s
      ..love = 2
      ..partner = 'Bora'
      ..flags.add('toksik:Bora')
      ..event = 'tk_telefon';
    g.choose(1);
    expect(g.s.last['toksik_n'], 1);
    g.s.event = 'tk_mudahale';
    g.choose(0);
    expect((g.s.love, g.s.ex), (0, null));
    expect(g.s.last.containsKey('toksik_cikis'), isTrue);

    for (var seed = 0; seed < 30; seed++) {
      final h = pro(seed);
      h.s
        ..flags.add('hafif')
        ..love = 1
        ..partner = 'Bora'
        ..event = 'sevgili';
      final i = h.event!.choices.indexWhere((c) => c.flag == 'sevgili');
      if (i >= 0) h.choose(i);
      expect(h.s.flags.any((f) => f.startsWith('toksik:')), isFalse);
    }
  });

  test('gardırop: ödeme, tarz, bozuk kayıt ve sahne kostümü', () {
    final g = fresh();
    g.s.money = 100;
    final other = kOutfits.firstWhere((o) => !g.wardrobe.contains(o.key));
    expect(g.wear(other), isFalse);
    g.s.money = 20000;
    expect(g.wear(other, color: 'neon'), isTrue);
    expect(g.s.money, 20000 - other.price);
    expect((g.look.outfit, g.look.color), (other.key, 'neon'));
    expect(g.wear(other), isTrue); // dolaptaki bedava
    expect(g.s.money, 20000 - other.price);
    expect(g.pickStage(kOutfits.last).ok, isFalse);
    g.wear(kOutfits.last);
    expect(g.pickStage(kOutfits.last).ok, isTrue);
    expect(g.stageBonus, greaterThanOrEqualTo(2));
    expect(g.stageLook.hair, g.look.hair);
    final fans = g.s.fans;
    expect(g.cutHair('kut', 'pembe'), isNotNull);
    expect(g.s.fans, greaterThan(fans));
    expect(g.cutHair('kut', 'pembe'), isNull);
    g.s.look = ['bozuk'];
    expect(g.look, Look.ofFace(7));
  });

  test('görünüş tablosu her yüz ve seçenek için geçerli', () {
    expect(kFaceLooks, hasLength(60));
    for (final l in kFaceLooks) {
      expect(Look.parse(l), isNotNull, reason: '$l');
    }
    expect(kHairNames.keys.toSet(), kHairStyles.toSet());
    expect(kHairColorNames.keys.toSet(), kHairInk.keys.toSet());
    expect(kClothNames.keys.toSet(), kClothInk.keys.toSet());
    expect(kAccessoryNames.keys.toSet(), {'', ...kAccessoryKeys});
    expect(kOutfits.map((o) => o.key).toSet(), kOutfitKeys.toSet());
  });

  test('görünüş boyanır: portre ve küçük karakter doğru boyda ve dolu',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final img = await LookStore.paint(
        7, Look.ofFace(7).copy(hair: 'puf', hairColor: 'mavi'));
    expect((img.portrait.width, img.portrait.height), (320, 64));
    expect((img.mini.width, img.mini.height), (784, 60));
    final px = (await img.portrait.toByteData())!.buffer.asUint8List();
    final blue = kHairInk['mavi']![2];
    var hits = 0, marks = 0;
    for (var i = 0; i < px.length; i += 4) {
      if (px[i + 3] == 0) continue;
      final c = px[i] << 16 | px[i + 1] << 8 | px[i + 2];
      if (c == blue) hits++;
      if (px[i] < 6 && px[i + 1] < 5 && px[i + 2] == 7) marks++;
    }
    expect(hits, greaterThan(300));
    expect(marks, 0); // boyanmamış işaret pikseli kalmaz
  });

  test('klip: iyi klip şarkıyı yükseltir, izlenme büyür, para bütçeden düşer',
      () {
    final g = pro(5);
    g.s
      ..path = SoloPath.solo
      ..songs = [const SongRecord('Işık', 12, 0, 45, theme: 'gece')]
      ..pending = ['klip'];
    final money = g.s.money, price = g.priced(kClipBudgets.last.price);
    final place = kClipPlaces.first;
    expect(place.themes, contains('gece'));
    final r = g.shootClip(place, ClipConcept.dans, kClipBudgets.last, false, 1);
    expect(r.good, isTrue);
    expect(g.s.money, money - price);
    expect(g.s.songs.last.position, lessThan(12));
    expect(g.s.pending, isEmpty);
    final v = r.clip.views;
    g.endWeek();
    expect(g.s.clips.single.views, greaterThan(v));
    expect(g.clipIncome, greaterThan(0));
    for (final t in kThemes) {
      expect(kClipPlaces.any((p) => p.themes.contains(t.key)), isTrue,
          reason: t.key);
    }
  });

  test('yaş, okul ve düğün', () {
    final g = pro(6);
    expect(g.age, 19);
    for (final b in Birthday.values) {
      g.s.pending = ['dogum'];
      expect(g.celebrate(b).text, startsWith('${g.age} yaşındasın'));
    }
    expect(g.age, 23);
    g.s.flags.add('okul');
    for (var i = 0; i < 60 && g.student; i++) {
      g.s
        ..energy = 100
        ..pending = ['sinav'];
      g.takeExam(Exam.calis);
    }
    expect(g.s.flags, contains('mezun'));
    final h = pro(7)..s.flags.add('okul');
    for (var i = 0; i < 4; i++) {
      h.takeExam(Exam.birak);
    }
    expect((h.student, h.s.flags.contains('mezun')), (false, false));

    g.s
      ..love = 3
      ..partner = 'Rüzgâr'
      ..pending = ['dugun'];
    g.marry(Wedding.ertele);
    expect(g.s.love, 3);
    g.marry(Wedding.gizli);
    expect((g.s.love, g.s.flags.contains('gizli_evli')), (4, true));
    expect(g.bonds().firstWhere((b) => b.name == 'Rüzgâr').role, 'Eşin');
    g.leavePartner();
    expect((g.s.love, g.s.flags.contains('gizli_evli')), (0, false));
  });

  test('hayran kulübü: ad denetimi, üç kişilik sıra, bekleme süresi', () {
    final g = pro(8);
    expect(g.fanMeetBlocked(), isNotNull);
    expect(g.foundClub(' ', 0), isFalse);
    expect(g.foundClub('x' * 19, 0), isFalse);
    expect(g.foundClub('Ön Sıra', 2), isTrue);
    final met = <String>{};
    for (var round = 0; round < 5; round++) {
      g.s
        ..slots = 3
        ..energy = 90
        ..turn += 6;
      expect(g.fanMeetBlocked(), isNull);
      g.startFanMeet();
      expect(g.s.fanLine.toSet(), hasLength(3));
      met.addAll(g.s.fanLine);
      expect(g.answerFan(0).over, isFalse);
      expect(g.answerFan(1).over, isFalse);
      expect(g.answerFan(0).over, isTrue);
      expect(g.s.pending, isEmpty);
      expect(g.fanMeetBlocked(), contains('bekle'));
    }
    expect(met.length, greaterThan(9));
  });

  test('yeni alanlar kayda girer, eski kayıt onlarsız açılır', () {
    final g = pro(9, (g) => g.addPerson('kardes', 'Aras', 33, joins: true));
    g
      ..foundClub('Ön Sıra', 2)
      ..note('Merhaba')
      ..wear(kOutfits.last);
    g.s
      ..ex = 'Bora'
      ..clips = [SongClip('Işık', 'cati', 2, 70, 900)];
    final text = g.s.encode();
    final s = SoloState.decode(text)!;
    expect(s.encode(), text);
    expect((s.cast.single.name, s.club, s.clips.single.views),
        ('Aras', 'Ön Sıra', 900));
    var old = text;
    for (final k in [
      'cast', 'origin', 'level', 'motto', 'diary', 'kisi', 'ex', 'look', //
      'stage', 'owned', 'clips', 'club', 'clubColor', 'birth', 'fanLine',
      'fanSeen'
    ]) {
      expect(old, contains('"$k":'));
      old = old.replaceFirst('"$k":', '"_$k":');
    }
    final o = SoloState.decode(old)!;
    expect(
        (o.cast.length, o.club, o.level, o.birth), (0, null, Level.kolay, 4));
    expect(SoloGame(o).look, Look.ofFace(7));
  });

  test('jüri: kadro dolar, sezon biter, iyi eğitim daha yukarı çıkarır', () {
    JuryState end(int seed, bool good) {
      final old = pro(1).s;
      final g = JuryGame.retire(old, Random(seed));
      expect(g.s.line, hasLength(JuryGame.lineSize));
      while (g.s.stage == JuryStage.secme) {
        final r = g.now;
        if (good) {
          g.ask();
          g.judge(r.power > 42);
        } else {
          g.judge(false); // hep hayır: sonunda zorunlu kadro
        }
        expect(JuryState.decode(g.s.encode())!.encode(), g.s.encode());
      }
      expect(g.s.team, hasLength(JuryGame.teamSize));
      while (g.s.stage == JuryStage.egitim) {
        if (g.event != null) g.choose(0);
        while (good && g.s.slots > 0) {
          final r = g.s.team.reduce((a, b) => a.power < b.power ? a : b);
          r.mood < 45 ? g.talk(r) : g.teach(r, r.best);
        }
        g.endWeek();
      }
      g.debut('Deneme');
      expect((g.s.season, g.s.stage), (2, JuryStage.secme));
      return g.s;
    }

    double avg(bool good) =>
        [for (var i = 0; i < 80; i++) end(i, good).bands.single.position]
            .reduce((a, b) => a + b) /
        80;
    final a = avg(true), b = avg(false);
    // ignore: avoid_print
    print('çalışan jüri ortalama $a, boş veren $b');
    expect(a, lessThan(b - 8));
    expect(a, inInclusiveRange(4, 25));
  });
}

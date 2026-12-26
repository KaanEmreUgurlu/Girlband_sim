import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/domain/game_logic/game_clock.dart';
import 'package:girlband_sim/domain/solo/solo_events.dart';
import 'package:girlband_sim/domain/solo/solo_career_events.dart';
import 'package:girlband_sim/domain/solo/solo_cast_events.dart';
import 'package:girlband_sim/domain/solo/solo_game.dart';
import 'package:girlband_sim/domain/solo/solo_home.dart';
import 'package:girlband_sim/domain/solo/solo_lyrics.dart';
import 'package:girlband_sim/domain/solo/solo_messages.dart';
import 'package:girlband_sim/domain/solo/solo_road_events.dart';
import 'package:girlband_sim/domain/solo/solo_state.dart';
import 'package:girlband_sim/domain/solo/solo_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

SoloGame newGame(int seed, {Skill k = Skill.vokal, Weakness? w}) =>
    SoloGame.start(
        name: 'Deniz',
        portrait: 7,
        strength: k,
        weakness: w ?? Weakness.values[seed % 4],
        rng: Random(seed));

/// Makul bir oyuncu: güçlü yönünü çalışır, yorulunca dinlenir.
/// [smart] değilse her şeyi rastgele yapar.
SoloGame play(int seed,
    {required bool smart,
    Level level = Level.kolay,
    int maxWeeks = 80,
    bool career = false,
    double perf = .7}) {
  final g = newGame(seed, k: Skill.values[seed % 3]);
  g.s.level = level;
  // Her oyunun kendi geçmişi olsun.
  for (var i = 0; i < seed % 6; i++) {
    final t = kTies[(seed + i * 3) % kTies.length];
    g.addPerson(t.key, g.freeName(), 20 + (seed + i * 7) % 40,
        joins: (seed + i).isEven);
  }
  final r = Random(seed * 7 + 1);
  final target = kAgencies.firstWhere((a) => a.weights[g.s.strength]! >= .7);
  var steps = 0;
  while (g.s.phase.index < (career ? 3 : 2) && g.s.week < maxWeeks) {
    // Takılan oyun testi sonsuza dek bekletmesin.
    if (++steps > 20000) {
      fail('takıldı: tohum $seed ${g.s.phase} ${g.s.event} ${g.s.pending} '
          'hafta ${g.s.week} tur ${g.s.turn} değerlendirme ${g.s.evaluationDue}');
    }
    if (g.event != null) {
      final ok = [
        for (final (i, c) in g.event!.choices.indexed)
          if (g.canChoose(c) && c.ending == null) i
      ];
      g.choose(ok[smart && (!g.career || r.nextInt(10) < 5)
          ? 0
          : r.nextInt(ok.length)]);
      continue;
    }
    if (g.s.pending.isNotEmpty) {
      switch (g.s.pending.first) {
        case 'duello':
          g.duel(smart ? perf : r.nextDouble() * .5);
        case 'parca':
          final t = smart
              ? (g.s.song >= 40 ? Tactic.beste : Tactic.ikna)
              : g.tactics[r.nextInt(g.tactics.length)];
          g.fightForPart(g.myPart, t);
        case 'yazim':
          final t = smart ? g.trend : g.themes[r.nextInt(g.themes.length)];
          g.writeSong(t, kStyles[r.nextInt(kStyles.length)], r.nextInt(3),
              r.nextInt(3), g.titles(t).first);
        case 'kayit':
          g.record(smart ? perf : r.nextDouble() * .5);
        case 'teklif':
          g.answerCrush(r.nextInt(3) > 0);
        case 'yeni_kisi':
          g.meetContact(r.nextInt(4) > 0);
        case 'konsept':
          g.pickConcept(g.s.best);
        case 'sahne':
          g.release(smart ? perf : r.nextDouble() * .5);
        case 'ek':
          final want = SongPart.values.firstWhere((x) => x != g.myPart);
          g.fightForPart(want, g.tactics[r.nextInt(g.tactics.length)]);
        case 'konser':
          final l = g.gigs();
          g.playGig(smart ? l.first : l[r.nextInt(l.length)],
              smart ? perf : r.nextDouble() * .5);
        case 'turne':
          final l = g.routes();
          if (g.s.tour == null) {
            g.startTour(l[smart ? l.length - 1 : r.nextInt(l.length)]);
          } else if (g.s.tour!.road != null) {
            final c = roadOf(g.s.tour!.road)!.choices;
            // Planlı oyuncu sesini kollar.
            var pick = r.nextInt(c.length);
            if (smart) {
              for (var i = 0; i < c.length; i++) {
                if (c[i].voice > c[pick].voice && g.s.money > 2000) pick = i;
              }
            }
            if (g.roadChoice(pick) == null) {
              g.roadChoice(c.indexWhere((x) => x.fx.money >= 0));
            }
          } else {
            final m = smart
                ? (SingMode.values.toList()
                      ..sort((a, b) => (g.nightOdds(b) - g.voiceRisk(b) * 2)
                          .compareTo(g.nightOdds(a) - g.voiceRisk(a) * 2)))
                    .first
                : SingMode.values[r.nextInt(3)];
            g.playNight(
                m, g.lastNight ? (smart ? perf : r.nextDouble() * .5) : -1);
            if (g.tourOver) g.endTour();
          }
        case 'kapisma':
          final k = Skill.values
              .reduce((a, b) => g.foeOdds(b) > g.foeOdds(a) ? b : a);
          g.faceOff(
              r.nextInt(4) == 0 ? null : k, smart ? perf : r.nextDouble() * .5);
        case 'klip':
          final idea = g.clipIdeas[r.nextInt(3)];
          final can = kClipBudgets.where((b) => b.price * 3 < g.s.money);
          if (g.boss && can.isEmpty) {
            g.skipClip();
          } else {
            g.shootClip(idea.$1, idea.$2, g.boss ? can.last : g.companyBudget,
                r.nextBool(), smart ? perf : r.nextDouble() * .5);
          }
        case 'kulup':
          g.foundClub(g.clubNames[r.nextInt(3)], r.nextInt(6));
        case 'bulusma':
          g.answerFan(r.nextInt(2));
        case 'dogum':
          final b = Birthday.values[r.nextInt(4)];
          g.celebrate(g.birthdayBlocked(b) == null ? b : Birthday.aile);
        case 'sinav':
          g.takeExam(smart ? Exam.calis : Exam.values[r.nextInt(3)]);
        case 'dugun':
          final w = Wedding.values[r.nextInt(4)];
          g.marry(g.weddingBlocked(w) == null ? w : Wedding.ertele);
        case 'yildiz':
          g.starSeen();
        case 'transfer':
          // Planlı oyuncu grubunda kalır, bazen kozunu oynar.
          g.answerOffer(
              smart ? (seed % 5 == 0 ? 0 : 1 + r.nextInt(2)) : r.nextInt(3));
        case 'odul':
          g.awardNight();
        case 'sozlesme':
          g.signContract(smart ? 1 : r.nextInt(3));
      }
      continue;
    }
    if (g.s.evaluationDue) {
      g.evaluate(smart ? perf : r.nextDouble() * .5);
      continue;
    }
    final t = smart ? target : kAgencies[r.nextInt(4)];
    if (g.auditionBlocked(t) == null &&
        (smart
            ? const {'Olabilir', 'Hazırsın'}.contains(g.chanceLabel(t))
            : r.nextInt(6) == 0)) {
      g.audition(t, smart ? perf : r.nextDouble() * .5, smart ? 4 : 2);
      continue;
    }
    if (g.career) {
      // Yalnız kalan ilişkilere bak, albüm çıkar, konser ver, anlaş.
      if (smart && g.s.slots > 0) {
        final low = g.bonds().where((b) =>
            b.portrait != null &&
            b.value < 45 &&
            g.gapOf(b.key) >= 3 &&
            g.meetBlocked(b, gift: false) == null);
        if (low.isNotEmpty && r.nextInt(3) == 0) {
          g.meet(low.first, gift: false);
          continue;
        }
        final love = g.bonds().where((b) =>
            g.s.partner != null &&
            b.name == g.s.partner &&
            b.value < 92 &&
            g.gapOf(b.key) >= 1 &&
            g.meetBlocked(b, gift: false) == null);
        if (seed % 3 > 0 && love.isNotEmpty) {
          g.meet(love.first, gift: false);
          continue;
        }
        final one = g.albumPool.take(7).toList();
        if (g.vaultBlocked() == null &&
            g.s.vault.where((x) => x.solo == g.boss).length < 3 &&
            g.s.energy > 45 &&
            r.nextInt(3) == 0) {
          final t = g.trend;
          final c = g.compose(t, kStyles.first, 0, 0, g.titles(t).first);
          g.recordVault(c.draft, perf);
          continue;
        }
        if (g.albumBlocked(one, AlbumConcept.standart) == null) {
          g.releaseAlbum(one, g.albumTitles(one).first, AlbumConcept.standart,
              0, one.first.title);
          continue;
        }
        if (g.showBlocked() == null) {
          g.playGig(g.gigs().last, .7);
          continue;
        }
      }
      for (final c in g.s.chats.where((c) => c.reply == -1).toList()) {
        // Ara sıra cevap unutulur.
        if (r.nextInt(4) > 0) {
          g.replyChat(c, r.nextInt(messageOf(c.kind)!.replies.length));
        }
      }
      if (g.extraBlocked() == null && r.nextInt(6) == 0) {
        g.askExtra();
        continue;
      }
      if (g.s.ex != null && r.nextInt(8) == 0) g.tryReunite();
      if (g.fanMeetBlocked() == null && r.nextInt(4) == 0) {
        g.startFanMeet();
        continue;
      }
      if (smart && g.s.money > 9000 && !g.inStyle && r.nextInt(6) == 0) {
        g.wear(kOutfits.firstWhere((o) => o.tag == g.season));
      }
      if (r.nextInt(30) == 0) g.cutHair('kut', 'pembe');
      for (final b in g.offers) {
        if (g.dealBlocked(b) == null) g.sign(b);
      }
      if (!smart && r.nextInt(3) == 0) {
        g.treat(kTreats.firstWhere((t) => t.key == 'icecek'));
      }
      final open =
          g.s.posts.where((p) => p.reply < 0 && g.repliesFor(p).isNotEmpty);
      if (open.isNotEmpty && g.repliesLeft > 0) {
        g.answer(open.first, r.nextInt(g.repliesFor(open.first).length));
      }
    }
    if (g.s.slots > 0) {
      SoloAction a;
      if (!smart) {
        a = g.actions[r.nextInt(g.actions.length)];
      } else if (g.s.energy < 35) {
        a = SoloAction.dinlen;
      } else if (!g.trainee && g.s.money < 600) {
        a = SoloAction.is_;
      } else if (g.s.mood < 35) {
        a = g.s.money >= 100 ? SoloAction.arkadas : SoloAction.dinlen;
      } else if (g.career && g.s.slots < 3) {
        a = g.actions[(g.s.turn + g.s.slots) % g.actions.length];
      } else {
        a = SoloAction.values.byName(g.s.strength.name);
      }
      if (g.blocked(a) == null) {
        g.act(a);
        if (g.s.home < 4 &&
            // Çift tohumlar grup evinde kalır
            (!g.inHouse || seed.isOdd) &&
            g.s.money > kHomes[g.s.home + 1].deposit * 2) {
          g.moveTo(g.s.home + 1);
        }
        continue;
      }
    }
    g.endWeek();
  }
  return g;
}

void main() {
  test('olay kataloğu: bedava seçenek, eksiksiz metin, benzersiz anahtar', () {
    expect(kAllSoloEvents.map((e) => e.key).toSet(),
        hasLength(kAllSoloEvents.length));
    final g = newGame(1);
    for (final e in kAllSoloEvents) {
      expect(e.choices.length, inInclusiveRange(2, 3), reason: e.key);
      expect(e.choices.any((c) => c.fx.money >= 0 && c.ending == null), isTrue,
          reason: e.key);
      for (final t in [
        e.title,
        e.text,
        for (final c in e.choices) c.label + c.outcome + (c.bad ?? '')
      ]) {
        expect(g.fill(t), isNot(contains('{')), reason: e.key);
      }
      for (final c in e.choices) {
        expect(c.chance < 1, c.bad != null && c.badFx != null, reason: e.key);
      }
    }
  });

  test('kayıt eksiksiz geri yüklenir, bozuk kayıt oyunu düşürmez', () {
    for (var seed = 0; seed < 12; seed++) {
      final g = play(seed, smart: seed.isEven, maxWeeks: 14);
      final text = g.s.encode();
      expect(SoloState.decode(text)!.encode(), text);
    }
    expect(SoloState.decode(null), isNull);
    expect(SoloState.decode('{bozuk'), isNull);
    expect(SoloState.decode('{"v":1}'), isNull);
  });

  test('sınırlar: boş hak, enerji, para ve bekleyen olay işi durdurur', () {
    final g = newGame(2, w: Weakness.parasiz);
    expect(g.blocked(SoloAction.dinlen), contains('olaya')); // başlangıç
    expect(g.endWeek(), isEmpty);
    g.choose(0);
    expect(g.blocked(SoloAction.vokal), contains('Paran'));
    g.s.energy = 3;
    expect(g.blocked(SoloAction.is_), contains('yorgun'));
    g.act(SoloAction.dinlen);
    g.act(SoloAction.dinlen);
    g.act(SoloAction.dinlen);
    expect(g.blocked(SoloAction.dinlen), contains('doldu'));
    final before = g.s.encode();
    g.act(SoloAction.dinlen);
    expect(g.s.encode(), before);
  });

  test('seçme: kaybedince bekleme süresi, kazanınca stajyerlik', () {
    final g = newGame(3)..choose(0);
    final a = kAgencies.last;
    expect(g.audition(a, 0, 0).passed, isFalse);
    expect(g.s.phase, SoloPhase.hazirlik);
    expect(g.auditionBlocked(a), contains('hafta'));
    g.s
      ..slots = 3
      ..energy = 100
      ..skills = {for (final k in Skill.values) k: 80};
    expect(g.audition(kAgencies.first, .8, 5).passed, isTrue);
    expect(g.s.phase, SoloPhase.stajyer);
    expect(g.s.peers, hasLength(9));
    expect(g.s.peers.map((p) => p.name).toSet(), hasLength(9));
  });

  test('stajyerlik: 10 > 8 > 6 > 5, elenmek oyunu bitirmez', () {
    final g = newGame(4)..choose(0);
    g.s.skills = {for (final k in Skill.values) k: 95};
    g.audition(kAgencies.first, 1, 6);
    for (final left in [7, 5, 0]) {
      while (!g.s.evaluationDue) {
        if (g.event != null) g.choose(0);
        if (g.s.offer != null) g.answerOffer(2);
        g.endWeek();
      }
      g.s.lead = 50;
      final r = g.evaluate(1);
      expect(r.passed, isTrue);
      expect(g.s.peers.where((p) => !p.out), hasLength(left));
    }
    expect(g.s.role!.debut, isTrue);
    expect(g.s.phase, SoloPhase.kariyer);
    expect(g.s.mates, hasLength(4));

    final h = newGame(5)..choose(0);
    h.s.skills = {for (final k in Skill.values) k: 80};
    h.audition(kAgencies.first, 1, 6);
    h.s
      ..skills = {for (final k in Skill.values) k: 5}
      ..evaluationDue = true
      ..traineeWeek = 4;
    final r = h.evaluate(0);
    expect(r.passed, isFalse);
    if (r.duel) {
      expect(h.blocked(SoloAction.dinlen), isNotNull);
      expect(h.duel(0).passed, isFalse);
    }
    expect(h.s.phase, SoloPhase.hazirlik);
    expect(h.s.eliminations, 1);
  });

  test('her debüt sonu ulaşılabilir ve metni dolu', () {
    Ending finish(void Function(SoloState) f) {
      final g = newGame(6)..choose(0);
      g.s.skills = {for (final k in Skill.values) k: 90};
      g.audition(kAgencies.first, 1, 6);
      f(g.s);
      g.s
        ..evaluationDue = true
        ..traineeWeek = 12;
      g.evaluate(1);
      expect(g.endingTextOf(g.s.role!), isNot(contains('{')));
      return g.s.role!;
    }

    expect({
      finish((s) => s.fans = 9000),
      finish((s) => s.song = 60),
      finish((s) => s.lead = 60),
      finish((s) => s.skills[Skill.vokal] = 99),
      finish((s) => s.skills[Skill.dans] = 99),
      finish((s) => s.skills[Skill.rap] = 99),
    }, Ending.values.where((e) => e.debut).toSet());
  });

  test('denge: çalışan oyuncu genelde debüt eder, rastgele oynayan nadiren',
      () {
    const n = 300;
    final smart = [for (var i = 0; i < n; i++) play(i, smart: true)];
    final wild = [for (var i = 0; i < n; i++) play(i, smart: false)];
    double rate(List<SoloGame> l) =>
        l.where((g) => g.s.role?.debut ?? false).length / n;
    final done = smart.where((g) => g.s.role != null).toList();
    final weeks = done.map((g) => g.s.week).toList()..sort();
    final first =
        smart.where((g) => g.s.eliminations == 0 && g.s.auditions == 1);
    // ignore: avoid_print
    print('çalışan ${rate(smart)}, rastgele ${rate(wild)}, '
        'ortanca ${weeks[weeks.length ~/ 2]} hafta (${weeks.first}-${weeks.last}), '
        'ilk denemede ${first.length / n}, '
        'eleme ort. ${smart.map((g) => g.s.eliminations).reduce((a, b) => a + b) / n}');
    expect(rate(smart), greaterThan(.7));
    expect(rate(wild), lessThan(.35));
    expect(weeks[weeks.length ~/ 2], inInclusiveRange(14, 40));
  });

  test('zorluk: kolaydan zora debüt şansı düşer ama kapanmaz', () {
    const n = 200;
    double rate(Level l) =>
        [for (var i = 0; i < n; i++) play(i, smart: true, level: l)]
            .where((g) =>
                (g.s.role?.debut ?? false) &&
                g.s.eliminations == 0 &&
                g.s.auditions == 1)
            .length /
        n;
    final r = [for (final l in Level.values) rate(l)];
    // ignore: avoid_print
    print('çalışan ilk denemede kolay/normal/zor: $r');
    expect(r[0], greaterThan(.85));
    expect(r[1], inInclusiveRange(.45, .85));
    expect(r[2], inInclusiveRange(.12, .5));
  });

  test('debüt eden aday menajer seçmelerine bir kişilik yerde katılır',
      () async {
    SharedPreferences.setMockInitialValues({});
    final store = SoloStore(await SharedPreferences.getInstance());
    final db = openTestDb();
    addTearDown(db.close);
    expect(await store.joinAuditions(db, await GameClock(db).startNewCareer()),
        isNull);
    final g = newGame(6);
    g.s
      ..phase = SoloPhase.kariyer
      ..role = Ending.lider;
    await store.save(g.s);
    await store.debuted(g.s);
    expect(store.load(), isNotNull);
    g.quit();
    await store.finish(g.s);
    expect(store.load(), isNull);
    expect(store.endings(), {Ending.lider, Ending.sakin});
    final id = await GameClock(db).startNewCareer();
    final count = (await db.select(db.generatedCharacters).get())
        .where((c) => c.careerId == id)
        .length;
    expect(await store.joinAuditions(db, id), 'Deniz');
    final roster = (await db.select(db.generatedCharacters).get())
        .where((c) => c.careerId == id)
        .toList();
    expect(roster, hasLength(count));
    expect(roster.where((c) => c.name == 'Deniz'), hasLength(1));
    expect(
        roster.where((c) => c.imagePath == 'assets/idols/7.png'), hasLength(1));
    expect(roster.map((c) => c.name).toSet(), hasLength(count));
  });

  test('borçluyken bütün ücretsiz işler yapılabilir', () {
    final g = newGame(8)..choose(0);
    for (final a in [
      SoloAction.is_,
      SoloAction.sosyal,
      SoloAction.evde,
      SoloAction.dinlen
    ]) {
      g.s
        ..money = -900
        ..energy = 100
        ..slots = 3;
      expect(g.blocked(a), isNull, reason: a.label);
    }
    expect(g.blocked(SoloAction.vokal), contains('Paran'));
    final before = g.s.money;
    g.act(SoloAction.is_);
    expect(g.s.money, before + 750);
  });

  test('kariyer dengesi: yıllar sürer, sonlar çeşitlenir, kayıt bozulmaz', () {
    const n = 200;
    final runs = [
      for (var i = 0; i < n; i++)
        play(i, smart: true, maxWeeks: 400, career: true)
    ];
    // ignore: avoid_print
    void show(String t) => print(t);
    final ends = <Ending, int>{};
    final paths = <SoloPath, int>{};
    for (final g in runs) {
      expect(g.s.phase, SoloPhase.son);
      expect(SoloState.decode(g.s.encode())!.encode(), g.s.encode());
      ends[g.s.ending!] = (ends[g.s.ending!] ?? 0) + 1;
      paths[g.s.path] = (paths[g.s.path] ?? 0) + 1;
      expect(g.endingText(), isNot(contains('{')));
    }
    int med(num Function(SoloState) f) =>
        ((runs.map((g) => f(g.s)).toList()..sort())[n ~/ 2]).round();
    int pos(SoloState s, int from, int to) {
      final l = s.songs.sublist(from, to).map((x) => x.position);
      return l.reduce((a, b) => a + b) ~/ l.length;
    }

    show('sonlar $ends yollar $paths');
    show('yıldız ${[
      for (var i = 1; i <= 5; i++) runs.where((g) => g.star == i).length
    ]} transfer ${runs.where((g) => g.s.last.containsKey('transfer')).length} '
        'linç ${runs.where((g) => g.s.last.keys.any((k) => k.startsWith('linc_'))).length} '
        'sızıntı ${runs.where((g) => g.s.last.containsKey('kayit_sizinti')).length}');
    // Annenin kaybı beş oyundan birinde
    expect(runs.where((g) => g.s.flags.contains('anne_yok')).length,
        inInclusiveRange(n * .12, n * .28));
    show(
        'albüm ${med((s) => s.albums.length)} satış ${med((s) => s.albums.fold(0, (t, a) => max(t, a.sales)))} '
        'çevre ${med((s) => s.circle.length)} aşk ${runs.where((g) => g.s.love > 0).length} nişan ${runs.where((g) => g.s.love == 3).length} '
        'anne kaybı ${runs.where((g) => g.s.flags.contains('anne_yok')).length} başarım ${med((s) => s.badges.length)} '
        'konser ${med((s) => s.last['konser_sayisi'] ?? 0)} kayıt boyu ${med((s) => s.encode().length)}');
    show(
        'turne ${med((s) => s.last['turne_sayisi'] ?? 0)} dolu gece ${med((s) => s.last['dolu_gece'] ?? 0)} '
        'ezeli skor ${med((s) => s.foe!.mine)}-${med((s) => s.foe!.hers)} takipçisi ${med((s) => s.foe!.fans)} '
        'arası ${med((s) => s.rel['rival'] ?? 15)} dost ${runs.where((g) => g.s.flags.contains('ezeli_dost')).length} '
        'bölüm ${med((s) => s.last['ezeli_bolum'] ?? 0)}');
    show('takipçi ${med((s) => s.fans)} para ${med((s) => s.money)} '
        'ev ${med((s) => s.home)} ödül ${med((s) => s.awards.length)} '
        'uyum ${med((s) => harmonyOf(s))} imaj ${med((s) => s.image)} '
        'ilk 3 şarkı ${med((s) => pos(s, 0, 3))} son 3 ${med((s) => pos(s, s.songs.length - 3, s.songs.length))} '
        'bir numara ${med((s) => s.songs.where((x) => x.position == 1).length)}');
    expect(ends.length, greaterThanOrEqualTo(3));
    expect(med((s) => pos(s, 0, 3)), inInclusiveRange(12, 40));
    expect(med((s) => pos(s, s.songs.length - 3, s.songs.length)),
        inInclusiveRange(1, 15));
  });

  test('kariyer olayları hep çözülebilir ve çeşitli', () {
    final seen = <String>{};
    var lovers = 0, toxic = 0;
    for (var i = 0; i < 400; i++) {
      final g = play(i, smart: i.isEven, maxWeeks: 400, career: true);
      seen.addAll(g.s.last.keys);
      if (g.s.flags.any((f) => f.startsWith('tanidik:'))) lovers++;
      if (g.s.flags.any((f) => f.startsWith('toksik:'))) toxic++;
    }
    final missing = [
      for (final e in kCareerEvents)
        if (!seen.contains(e.key)) e.key
    ];
    // ignore: avoid_print
    print('hiç çıkmayan: $missing · sevgilisi olan $lovers, sağlıksız $toxic');
    // Nadir koşullu olaylar botla denk gelmeyebilir; koşulları sağlanınca
    // çıkabildikleri ayrıca denetlenir.
    final g = play(4, smart: true, maxWeeks: 200, career: true);
    SoloState at(void Function(SoloState) f) {
      final s = SoloState.decode(g.s.encode())!
        ..phase = SoloPhase.kariyer
        ..ending = null
        ..path = SoloPath.grup
        ..turn = 60
        ..love = 0
        ..partner = null;
      f(s);
      return s;
    }

    final rare = {
      'linc_playback': at((s) => s.last['kivilcim'] = 59),
      'mate_ayriliyor': at((s) {
        for (final p in s.mates) {
          s.rel[keyOf(s, p.name)] = 5;
        }
      }),
      'ex_rakip': at((s) => s
        ..ex = 'Bora'
        ..last['ayrilik'] = 40),
      'tk_donus': at((s) => s
        ..ex = 'Bora'
        ..flags.add('toksik:Bora')
        ..last['ayrilik'] = 40),
      'aile_gizli': at((s) => s
        ..love = 4
        ..partner = 'Bora'
        ..flags.add('gizli_evli')),
    };
    for (final e in rare.entries) {
      expect(soloEventOf(e.key)!.when(e.value), isTrue, reason: e.key);
    }
    expect(missing.where((k) => !rare.containsKey(k)).length,
        lessThanOrEqualTo(3));
  });

  test('gruptan ayrılıp geri dönmek ve üye değişimi', () {
    final g = play(4, smart: true, maxWeeks: 200, career: true);
    final h = SoloGame(SoloState.decode(g.s.encode())!, Random(1));
    h.s
      ..phase = SoloPhase.kariyer
      ..ending = null
      ..path = SoloPath.grup
      ..turn = 30
      ..fans = 40000
      ..event = 'solo_teklif'
      ..who = h.s.mates.first.name;
    h.choose(1);
    expect(h.s.path, SoloPath.solo);
    h.s.event = 'geri_don';
    h.choose(0);
    expect(h.s.path, SoloPath.grup);
    final old = h.s.mates.map((p) => p.name).toSet();
    h.s
      ..who = h.s.mates[1].name
      ..event = 'mate_ayriliyor';
    h.choose(0);
    expect(h.s.mates, hasLength(4));
    expect(h.s.mates.map((p) => p.name).toSet().difference(old), hasLength(1));
  });

  test('ev, eşya ve jest: para düşer, iki kez alınamaz', () {
    final g = newGame(9)..choose(0);
    g.s.money = 10000;
    expect(g.moveTo(2), isTrue);
    expect(g.s.money, 4000);
    final cat = kHomeItems.firstWhere((i) => i.key == 'kedi');
    expect(g.buyItem(cat), isTrue);
    expect(g.buyItem(cat), isFalse);
    final mom = g.bonds().first;
    g.meet(mom, gift: true);
    expect(relationOf(g.s, 'anne'), mom.value + 7);
    expect(g.meetBlocked(mom, gift: true), isNotNull);
    g.s
      ..money = -1300
      ..event = null;
    g.endWeek();
    expect(g.s.home, 1); // ödeyemeyince küçülür
  });

  test('1.2.0 kaydı açılır ve sürer', () {
    final g = newGame(10)..choose(0);
    final j = jsonDecode(g.s.encode()) as Map<String, dynamic>;
    for (final k in ['rel', 'mates', 'group', 'home', 'items', 'pending']) {
      j.remove(k);
    }
    final s = SoloState.decode(jsonEncode(j))!;
    expect(s.items, contains('poster'));
    expect(SoloGame(s).endWeek(), isNotEmpty);
  });
}

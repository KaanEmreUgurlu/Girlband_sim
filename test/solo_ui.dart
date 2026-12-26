import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:girlband_sim/data/database/app_database.dart';
import 'package:girlband_sim/domain/solo/solo_career_events.dart';
import 'package:girlband_sim/domain/solo/solo_cast_events.dart';
import 'package:girlband_sim/domain/solo/solo_jury.dart';
import 'package:girlband_sim/pixel/gorunus.dart';
import 'package:girlband_sim/domain/solo/solo_events.dart';
import 'package:girlband_sim/domain/solo/solo_game.dart';
import 'package:girlband_sim/domain/solo/solo_lyrics.dart';
import 'package:girlband_sim/domain/solo/solo_messages.dart';
import 'package:girlband_sim/domain/solo/solo_people.dart';
import 'package:girlband_sim/domain/solo/solo_road_events.dart';
import 'package:girlband_sim/domain/solo/solo_state.dart';
import 'package:girlband_sim/domain/solo/solo_store.dart';
import 'package:girlband_sim/main.dart';
import 'package:girlband_sim/providers/database_provider.dart';
import 'package:girlband_sim/providers/usage_limits.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// Aday ekran testlerinin ortak kurulumu. Boyutlar ayrı dosyalarda, böylece
/// aynı anda çalışırlar.
void soloUiTests({Size? size, double scale = 1}) {
  setUpAll(loadGameFonts);

  late AppDatabase db;
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = openTestDb();
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await t.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> start(WidgetTester t,
      {Size size = const Size(360, 640), double scale = 1}) async {
    t.view.physicalSize = size * 3;
    t.view.devicePixelRatio = 3;
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(ProviderScope(overrides: [
      databaseProvider.overrideWithValue(db),
      sharedPrefsProvider.overrideWithValue(prefs),
    ], child: const MyApp()));
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    await settle(t);
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    // Açık klavye odağı sayfayı alana geri kaydırmasın.
    FocusManager.instance.primaryFocus?.unfocus();
    if (find.byType(EditableText).evaluate().isNotEmpty) {
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
    }
    await t.ensureVisible(f.first);
    await t.pump(const Duration(milliseconds: 300));
    await t.ensureVisible(f.first);
    await t.pump();
    await t.tap(f.first);
    await settle(t);
    expect(t.takeException(), isNull, reason: '$f');
  }

  Future<void> tapText(WidgetTester t, String s) =>
      tap(t, find.textContaining(s));

  Future<void> openIdol(WidgetTester t) async {
    await tap(t, find.text('Kariyer'));
    await tap(t, find.byKey(const ValueKey('mod_idol')));
  }

  // Kurstaki tanışma her oyunda değişir.
  SoloEvent meeting() => soloEventOf(SoloStore(prefs).load()!.event!)!;

  Future<void> skipFilm(WidgetTester t) async {
    for (var i = 0; i < 5; i++) {
      if (find.byType(SoloCutscene).evaluate().isEmpty) return;
      await t.tapAt(const Offset(150, 300));
      await settle(t);
    }
    expect(find.byType(SoloCutscene), findsNothing);
  }

  SoloGame ready({SoloPhase? phase}) {
    final g = SoloGame.start(
        name: 'WWWWWWWWWWWW',
        portrait: 9,
        strength: Skill.dans,
        weakness: Weakness.sahne)
      ..choose(0);
    g.s.skills = {for (final k in Skill.values) k: 95};
    if (phase == SoloPhase.stajyer) {
      g.audition(kAgencies.first, 1, 6);
      g.s.event = null;
    }
    if (phase == SoloPhase.kariyer) {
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
      g.evaluate(1);
      g
        ..choose(0)
        ..s.fans = 50000;
    }
    return g;
  }

  if (size != null) {
    testWidgets('bütün aday ekranları sığar ($size x$scale)', (t) async {
      final store = SoloStore(prefs);
      await start(t, size: size, scale: scale);
      Future<void> open(SoloGame g, [String? then, String? tab]) async {
        await store.save(g.s);
        ProviderScope.containerOf(t.element(find.byType(RootScreen)))
            .invalidate(soloSaveProvider);
        await settle(t);
        await tapText(t, 'Devam Et: WWWW');
        if (then != null) await tapText(t, then);
        if (tab != null) await tapText(t, tab);
        Navigator.of(t.element(find.byType(SoloScreen))).pop();
        await settle(t);
        expect(t.takeException(), isNull);
      }

      await open(ready(), 'Seçmeler');
      await open(ready(phase: SoloPhase.stajyer), 'Sıralama');
      for (final p in ['prova', 'studyo', 'kafe', 'yatakhane', 'sahne']) {
        await open(ready(phase: SoloPhase.stajyer)..s.lastPlace = p);
      }
      for (final e in kSoloEvents) {
        await open(ready(phase: SoloPhase.stajyer)..s.event = e.key);
      }
      SoloGame pro() => ready(phase: SoloPhase.kariyer);
      SoloGame rich() {
        final g = pro();
        g.writeSong(g.trend, kStyles.first, 0, 0, 'Uzun İsimli Bir Şarkı');
        g.s
          ..love = 2
          ..partner = 'Rüzgâr'
          ..star = 'Pelin'
          ..circle = [for (final c in kContacts) c.name]
          ..songs = [
            for (var i = 0; i < 6; i++)
              SongRecord('Gece Yarısı Işıkları $i', i * 3 + 1, 0, 30,
                  theme: 'ask', lines: g.s.draft!.lines)
          ]
          ..posts = [
            for (final k in kReplies.keys)
              Post(k, 'yıldıztozu', 'Uzun bir yorum, birkaç satıra yayılır.', 1,
                  123456)
          ];
        g.s.flags.add('anne_yok');
        for (final t in kTies.take(5)) {
          g.addPerson(t.key, 'WWWWWWWW${t.key.length}${t.key[0]}', 30);
        }
        g.s
          ..club = 'WWWWWWWWWWWWWWWWWW'
          ..ex = g.s.cast.first.name;
        g.s
          ..traits = {'asi': 20}
          ..chats = [
            for (final m in kMessages)
              Post(m.key, 'Uzun isimli bir kişi', m.text, g.s.week, 0,
                  portrait: 12)
          ];
        g.releaseAlbum(g.singles.take(3).toList(), 'Sadece WWWWWWWWWWWW',
            AlbumConcept.standart, 1, g.s.songs.first.title);
        g.s
          ..turn = 12
          ..vault = [
            for (var i = 0; i < 3; i++)
              SongRecord('Çıkmamış Uzun Kayıt $i', 9, 0, 22, theme: 'ask')
          ];
        g.s.flags.addAll({'al:motor', 'al:araba', 'okul'});
        g.s
          ..fanLine = ['nine', 'yakin', 'rakip']
          ..clips = [SongClip('Uzun Bir Klip Adı', 'cati', 3, 80, 123456)];
        g.sign(g.offers.last);
        return g;
      }

      // Mekânlar, grup evi, sır ve albüm
      for (final (fans, star) in [(500, 1), (60000, 3), (2000000, 5)]) {
        final g = rich()..s.fans = fans;
        g.s.last['yildiz'] = star;
        g.s
          ..secrets = [
            Secret(g.s.mates.first.name, 'sizdiran', 11, clues: 3),
            Secret(g.s.friend, 'yazar', 2, clues: 3, state: 'cozuldu')
          ]
          ..album = [
            for (final (i, r) in [
              'ev5', 'grup_salon2', 'sahne_stadyum', 'kafe_sahil', 'park' //
            ].indexed)
              Moment('m$i', 'WWWWWWWWWWWW ile uzun başlık', '3. Yıl · Ocak', r,
                  const [1, 2, 0, 3, 4])
          ];
        await open(g, 'Evim');
        await open(g, 'Evim', 'Alışveriş');
        await open(g, 'İlişkiler', 'Yüzleş');
        await open(g, 'İlişkiler', 'Kariyer albümün');
        for (final p in ['prova', 'studyo', 'kafe', 'sahne', 'ev', 'ofis']) {
          for (var m = 0; m < (p == 'kafe' ? kCafes.length : 1); m++) {
            g.s
              ..lastPlace = p
              ..last['mekan'] = m;
            await open(g);
          }
        }
      }
      for (final v in ['İlişkiler', 'Evim', 'Telefon', 'Müzik', 'İşler']) {
        await open(rich(), v);
      }
      for (final (v, tabs) in [
        ('Müzik', ['Şarkılar', 'Albüm', 'Konser']),
        ('Evim', ['Alışveriş']),
        ('Telefon', ['Akış', 'Mesajlar', 'Uzun isim']),
        ('İlişkiler', ['Grup kadrosu', 'Hikâyen ve']),
        ('İşler', ['Ekip', 'Hesap', 'Özgeçmiş'])
      ]) {
        for (final tab in tabs) {
          await open(rich(), v, tab);
        }
      }
      for (final tab in ['Taşın', 'Araç', 'Kendin', 'Gardırop']) {
        final g = rich();
        g.s.flags.remove('grup_evi');
        await open(g, 'Evim', tab);
      }
      for (final p in [
        'parca', 'ek', 'konser', 'konsept', 'sahne', 'odul', 'sozlesme', //
        'yazim', 'kayit', 'teklif', 'yeni_kisi', 'yildiz', 'turne', 'kapisma',
        'klip', 'kulup', 'dogum', 'sinav', 'dugun', 'bulusma'
      ]) {
        for (final fans in const {'konser', 'turne'}.contains(p)
            ? [500, 60000, 900000]
            : [50000]) {
          await open(rich()
            ..s.fans = fans
            ..s.pending = [p]);
        }
      }
      // Turnenin yol olayları ve üç gece hâli
      for (final e in kRoad) {
        final g = rich();
        g.s
          ..who = g.s.mates.first.name
          ..who2 = g.s.mates.last.name
          ..pending = ['turne']
          ..tour = Tour('dunya', stop: 1, road: e.key);
        await open(g);
      }
      for (final (stop, voice) in [(0, 100), (2, 25), (4, 5)]) {
        await open(rich()
          ..s.pending = ['turne']
          ..s.tour = Tour('dunya', stop: stop, voice: voice, money: 123456));
      }
      await open(rich()
        ..s.path = SoloPath.solo
        ..s.pending = ['turne']);
      for (final o in ['solo|Nilgün Taşkın', 'grup|Gece Sefası']) {
        for (final path in SoloPath.values) {
          await open(rich()
            ..s.path = path
            ..s.offer = '$o|34000'
            ..s.pending = ['transfer']);
        }
      }
      for (final v in ['İşler', 'Müzik']) {
        await open(
            rich()..s.path = SoloPath.solo, v, v == 'İşler' ? 'Ekip' : 'Albüm');
      }
      await open(rich()..s.path = SoloPath.solo, 'Müzik', 'Konser');
      await open(rich()
        ..s.path = SoloPath.solo
        ..s.pending = ['klip']);
      await open(ready(phase: SoloPhase.stajyer)
        ..s.who = 'Naz'
        ..s.pending = ['duello']);
      await open(ready(phase: SoloPhase.stajyer)..s.evaluationDue = true);
      for (final e in kCareerEvents) {
        final g = pro();
        g.s
          ..event = e.key
          ..partner = 'Rüzgâr'
          ..star = 'Pelin'
          ..who = g.s.mates.first.name
          ..who2 = g.s.mates.last.name
          ..kisi = 'WWWWWWWWWWWW'
          ..ex = 'Rüzgâr'
          ..club = 'WWWWWWWWWWWWWWWWWW';
        await open(g);
      }
      // Jüri ekranının üç aşaması ve olayları
      final jg = JuryGame.retire(pro().s);
      jg.s.known = [];
      Future<void> jury() async {
        await store.saveJury(jg.s);
        ProviderScope.containerOf(t.element(find.byType(RootScreen)))
            .invalidate(jurySaveProvider);
        await settle(t);
        await openIdol(t);
        await tapText(t, 'Jüri: WWWW');
        Navigator.of(t.element(find.byType(JuryScreen)))
            .popUntil((r) => r.isFirst);
        await settle(t);
        expect(t.takeException(), isNull);
      }

      jg.ask();
      await jury();
      while (jg.s.stage == JuryStage.secme) {
        jg.judge(true);
      }
      for (final e in kJuryEvents) {
        jg.s.event = e.key;
        await jury();
      }
      jg.s.event = null;
      await jury();
      jg.s.stage = JuryStage.son;
      await jury();
    });
    return;
  }

  testWidgets('aday oluştur, haftayı oyna, çık ve kaldığın yerden devam et',
      (t) async {
    await start(t);
    await openIdol(t);
    // Kayıt yokken üç yer de görünür.
    for (var i = 0; i < 3; i++) {
      expect(find.byKey(ValueKey('yer_$i')), findsOneWidget);
    }
    await tap(t, find.byKey(const ValueKey('yer_0')));
    await tap(t, find.byTooltip('Sonraki yüz'));
    await tapText(t, 'Rap');
    await tapText(t, 'Utangaçlık');
    await tapText(t, 'Yola çık');
    expect(find.textContaining('Annen kapıda'), findsOneWidget);
    await skipFilm(t);
    expect(meeting().title, isNotEmpty);
    expect(find.text(meeting().title), findsOneWidget);
    await tapText(t, meeting().choices[1].label);
    await tapText(t, 'Devam');
    await tapText(t, 'Evde çalış');
    expect(find.textContaining('Evde çalış: Rap +'), findsOneWidget);
    await tapText(t, 'Kafede çalış');
    await tapText(t, 'Dinlen\n');
    await tapText(t, 'Dinlen\n');
    expect(find.textContaining('Bu hafta doldu'), findsOneWidget);
    await tap(t, find.text('Haftayı bitir'));
    final s = SoloStore(prefs).load()!;
    expect((s.name, s.week, s.strength), ('Deniz', 2, Skill.rap));
    // Yeni kariyer takvimlidir: her ajansın günü yazar.
    expect(s.flags, contains('takvim'));
    await t.binding.handlePopRoute();
    await settle(t);
    // Önce kayıt yerleri, sonra menü.
    expect(find.byKey(const ValueKey('sil_0')), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle(t);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.text('Devam Et: Deniz, 2. Hafta'), findsOneWidget);
    // Menajer kariyerine dokunulmaz
    final careers = await t.runAsync(() => db.select(db.playerCareers).get());
    expect(careers, isEmpty);
  });

  testWidgets('seçme: ritim, üç soru, sonuç ve stajyerlik', (t) async {
    await SoloStore(prefs).save(ready().s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tapText(t, 'Seçmeler');
    await tapText(t, 'Seçmeye gir');
    await tapText(t, 'Oynamadan geç');
    for (var i = 1; i <= 3; i++) {
      expect(find.textContaining('· $i/3'), findsOneWidget);
      final q = kJuryQuestions
          .firstWhere((q) => find.text(q.text).evaluate().isNotEmpty);
      await tapText(t, q.answers.first.$1);
    }
    expect(find.text('Kabul edildin!'), findsOneWidget);
    await tapText(t, 'Devam');
    expect(SoloStore(prefs).load()!.phase, SoloPhase.stajyer);
    await tapText(t, 'Sıralama');
    expect(find.textContaining('eleme çizgisi'), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.textContaining('Haftayı bitir'), findsOneWidget);
  });

  testWidgets('son değerlendirme debütle biter, raf açılır, yeni aday başlar',
      (t) async {
    final g = ready(phase: SoloPhase.stajyer);
    g.s
      ..traineeWeek = 12
      ..evaluationDue = true;
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tapText(t, 'Sahneye çık');
    await tapText(t, 'Oynamadan geç');
    expect(find.byType(SoloCutscene), findsOneWidget);
    await skipFilm(t);
    expect(find.text('DEBÜT!'), findsOneWidget);
    expect(SoloStore(prefs).endings(), hasLength(1));
    await tapText(t, 'Devam');
    await tapText(t, 'Pembe Alarm');
    await tapText(t, 'Devam');
    expect(SoloStore(prefs).load()!.group, 'Pembe Alarm');
    expect(find.textContaining('1. Yıl · Ocak'), findsOneWidget);
    expect(find.text('İlerle'), findsOneWidget);
  });

  testWidgets('borçluyken kafede çalışılır ve video çekilir', (t) async {
    final g = ready();
    g.s.money = -400;
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tapText(t, 'Kafede çalış');
    await tapText(t, 'Video çek');
    final s = SoloStore(prefs).load()!;
    expect(s.money, 350);
    expect(s.slots, 1);
  });

  testWidgets('parça kavgası, sahne ve ödül gecesi', (t) async {
    final g = ready(phase: SoloPhase.kariyer);
    g.s.pending = ['parca', 'sahne', 'odul'];
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    expect(find.textContaining('yerini istiyor'), findsOneWidget);
    await tapText(t, 'senin olsun');
    await tapText(t, 'Devam');
    await tapText(t, 'Sahneye çık');
    await tapText(t, 'Oynamadan geç');
    expect(find.textContaining('Payın %'), findsOneWidget);
    await tapText(t, 'Devam');
    await tapText(t, 'Törene git');
    await skipFilm(t);
    await tapText(t, 'Devam');
    final s = SoloStore(prefs).load()!;
    expect(s.pending, isEmpty);
    expect(s.songs, hasLength(1));
    await tapText(t, 'Müzik');
    await tapText(t, 'Şarkılar');
    expect(find.textContaining(s.songs.single.title), findsOneWidget);
  });

  testWidgets('ek bölüm iste, kadroya bak, konser seç, mesaja cevap ver',
      (t) async {
    final g = ready(phase: SoloPhase.kariyer);
    g.writeSong(g.trend, kStyles.first, 0, 0, 'Deneme');
    g.s
      ..turn = 3
      ..songs = [
        for (var i = 0; i < 2; i++) SongRecord('Eski $i', 5 + i, 0, 30)
      ]
      ..chats = [
        Post('anne_yemek', 'Annen', messageOf('anne_yemek')!.text, g.s.week, 0,
            portrait: 75)
      ];
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tap(t, find.byKey(const ValueKey('ek_bolum')));
    await tapText(t, 'Vazgeç');
    await tap(t, find.byKey(const ValueKey('ek_bolum')));
    await tapText(
        t, g.myPart == SongPart.rap ? 'Dans arası (' : 'Rap bölümü (');
    await tapText(t, 'Paylaşalım');
    await tapText(t, 'Devam');
    expect(find.byKey(const ValueKey('ek_bolum')), findsNothing);
    await tapText(t, 'Telefon 1');
    await tap(t, find.byKey(const ValueKey('sohbet_Annen')));
    await tap(t, find.byKey(const ValueKey('cevap_anne_yemek_0')));
    expect(find.textContaining('kargoya veriyorum'), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle(t);
    await tapText(t, 'İlişkiler');
    await tap(t, find.byKey(const ValueKey('kadro')));
    expect(find.textContaining('(sen)'), findsOneWidget);
    expect(find.text('Yardımcı vokal'), findsOneWidget);
    Navigator.of(t.element(find.byType(SoloScreen))).pop();
    await settle(t);
    final s = SoloStore(prefs).load()!..pending = ['konser'];
    expect(s.traits['sadik'], greaterThan(0));
    await SoloStore(prefs).save(s);
    ProviderScope.containerOf(t.element(find.byType(RootScreen)))
        .invalidate(soloSaveProvider);
    await settle(t);
    await tapText(t, 'Devam Et: WWWW');
    expect(find.text('Bunu seç'), findsNWidgets(3));
    await tapText(t, 'Bunu seç');
    await tapText(t, 'Oynamadan geç');
    expect(find.textContaining('kişi · +'), findsOneWidget);
    await tapText(t, 'Devam');
    expect(SoloStore(prefs).load()!.last['konser_sayisi'], 1);
  });

  testWidgets('turneye çık, yolda karar ver, geceyi söyle; rakiple kapış',
      (t) async {
    final g = ready(phase: SoloPhase.kariyer);
    g.s
      ..event = null
      ..pending = ['turne', 'kapisma'];
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tapText(t, 'Yola çık');
    await skipFilm(t);
    expect(SoloStore(prefs).load()!.tour, isNotNull);
    for (var i = 0; i < 5; i++) {
      final s = SoloStore(prefs).load()!;
      if (s.tour == null) break;
      final c = roadOf(s.tour!.road)!.choices;
      await tap(t,
          find.byKey(ValueKey('yol_${c.indexWhere((x) => x.fx.money >= 0)}')));
      await tapText(t, 'Devam');
      await tap(t, find.byKey(const ValueKey('ses_seyirci')));
      if (find.text('Oynamadan geç').evaluate().isNotEmpty) {
        await tapText(t, 'Oynamadan geç');
      }
      expect(find.textContaining('Takipçi +'), findsOneWidget);
      await tapText(t, 'Devam');
    }
    expect(find.textContaining('tanesi doldu'), findsOneWidget);
    await tapText(t, 'Devam');
    expect(find.text('Meydan okuma'), findsOneWidget);
    await tap(t, find.byKey(const ValueKey('kapis_dans')));
    await tapText(t, 'Oynamadan geç');
    expect(find.textContaining('Skor: sen'), findsOneWidget);
    await tapText(t, 'Devam');
    await tapText(t, 'İlişkiler');
    expect(find.byKey(const ValueKey('ezeli')), findsOneWidget);
  });

  testWidgets('hikâyeni kur: kişi ekle, dostunu adlandır, günlüğe yaz',
      (t) async {
    await start(t);
    await openIdol(t);
    // Kayıt yokken üç yer de görünür.
    for (var i = 0; i < 3; i++) {
      expect(find.byKey(ValueKey('yer_$i')), findsOneWidget);
    }
    await tap(t, find.byKey(const ValueKey('yer_0')));
    await tap(t, find.byKey(const ValueKey('gorunus')));
    await tap(t, find.byKey(const ValueKey('Saç rengi_1')));
    await tapText(t, 'Zor:');
    await tapText(t, 'Hikâyeni kur');
    // Yeni sayfa en üstten başlar.
    expect(
        t
            .state<ScrollableState>(find
                .ancestor(
                    of: find.textContaining('Sahil'),
                    matching: find.byType(Scrollable))
                .first)
            .position
            .pixels,
        0);
    await tapText(t, 'Sahil');
    await tap(t, find.byKey(const ValueKey('tur_kurs')));
    await t.enterText(find.byKey(const ValueKey('kisi_adi')), 'Pelin Su');
    await tap(t, find.byKey(const ValueKey('kisi_ekle')));
    expect(find.textContaining('Pelin Su'), findsOneWidget);
    await tapText(t, 'Rastgele bir geçmiş');
    await t.enterText(find.byKey(const ValueKey('ilk_cumle')), 'Başladı.');
    await tapText(t, 'Yola çık');
    await skipFilm(t);
    final s = SoloStore(prefs).load()!;
    expect(
        (s.level, s.origin.isEmpty, s.motto), (Level.zor, false, 'Başladı.'));
    expect(s.cast, hasLength(3));
    expect(s.look, isNotNull);
    await tapText(t, meeting().choices[1].label);
    await tapText(t, 'Devam');
    await tapText(t, 'İlişkiler');
    await tap(t, find.byKey(const ValueKey('hikaye')));
    await t.enterText(find.byKey(const ValueKey('gunluk')), 'Bugün yağmur');
    await tap(t, find.byKey(const ValueKey('gunluk_yaz')));
    expect(SoloStore(prefs).load()!.diary.first, contains('Bugün yağmur'));
  });

  testWidgets('klip çek, kulüp kur, buluşma, doğum günü ve düğün', (t) async {
    final g = ready(phase: SoloPhase.kariyer);
    g.s
      ..money = 9000
      ..love = 3
      ..partner = 'Mavi'
      ..songs = [const SongRecord('Işık', 9, 0, 22, theme: 'gece')]
      ..pending = ['klip', 'kulup', 'dogum', 'dugun', 'sinav'];
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tap(t, find.byKey(ValueKey('klip_${g.clipIdeas.first.$1.key}')));
    await tap(t, find.byKey(const ValueKey('klip_cesur')));
    await tapText(t, 'Oynamadan geç');
    expect(find.textContaining('Klip puanı'), findsOneWidget);
    await tapText(t, 'Devam');
    await tap(t, find.byKey(const ValueKey('kulup_kur')));
    await tapText(t, 'Devam');
    await tap(t, find.byKey(const ValueKey('dogum_hayran')));
    await tapText(t, 'Devam');
    await tap(t, find.byKey(const ValueKey('dugun_kucuk')));
    await tapText(t, 'Devam');
    await tap(t, find.byKey(const ValueKey('sinav_calis')));
    await tapText(t, 'Devam');
    await tapText(t, 'İlişkiler');
    await tap(t, find.byKey(const ValueKey('fan_bulusma')));
    for (var i = 0; i < 3; i++) {
      await tap(t, find.byKey(const ValueKey('fan_0')));
      await tapText(t, 'Devam');
    }
    final s = SoloStore(prefs).load()!;
    expect((s.love, s.club, s.clips.length, s.pending.length),
        (4, 'Işık Ordusu', 1, 0));
    await tapText(t, 'İlişkiler');
    await tap(t, find.byKey(const ValueKey('ayril')));
    expect(find.text('Emin misin? Ayrıl'), findsOneWidget);
    await tap(t, find.byKey(const ValueKey('ayril')));
    expect(SoloStore(prefs).load()!.ex, 'Mavi');
  });

  testWidgets('gardırop: kıyafet al, saç değiştir, sahne kostümü seç',
      (t) async {
    final g = ready();
    g.s.money = 9000;
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tapText(t, 'Evim');
    await tapText(t, 'Gardırop');
    await tap(t, find.byKey(const ValueKey('Kıyafet_1')));
    await tap(t, find.byKey(const ValueKey('giy')));
    await tapText(t, 'Saç');
    await tap(t, find.byKey(const ValueKey('Saç rengi_1')));
    await tap(t, find.byKey(const ValueKey('kuafor')));
    await tapText(t, 'Sahne');
    await tap(t, find.byKey(const ValueKey('kostum')));
    final s = SoloStore(prefs).load()!;
    expect(s.look, isNotNull);
    expect(s.owned.length, 2);
    expect(s.money, lessThan(9000 - 200));
    expect(s.stage, isNotNull);
  });

  testWidgets('kariyer biter, jüri koltuğunda bir sezon oynanır', (t) async {
    final g = ready(phase: SoloPhase.kariyer);
    g.s.look = g.look.copy(hair: 'puf', hairColor: 'pembe').v;
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tapText(t, 'İşler');
    await tapText(t, 'Özgeçmiş');
    await tapText(t, 'Sahneleri bırak');
    await tapText(t, 'Evet, bitir');
    await tap(t, find.byKey(const ValueKey('juriye_gec')));
    await settle(t);
    expect(find.byType(SoloScreen), findsNothing);
    expect(LookStore.I.wanted(9)?.hairColor, 'pembe');
    await tap(t, find.byKey(const ValueKey('juri_sor')));
    await tap(t, find.byKey(const ValueKey('juri_hayir')));
    for (var i = 0; i < 5; i++) {
      await tap(t, find.byKey(const ValueKey('juri_evet')));
    }
    for (var w = 0; w < JuryGame.weeks; w++) {
      if (w == 0) {
        await tap(t, find.byKey(const ValueKey('juri_aday_0')));
        await tap(t, find.byKey(const ValueKey('ders_dans')));
        await tap(t, find.byKey(const ValueKey('dertles')));
      }
      await tap(t, find.byKey(const ValueKey('juri_ilerle')));
      if (w < JuryGame.weeks - 1) {
        await tap(t, find.byKey(const ValueKey('juri_olay_0')));
      }
    }
    await tap(t, find.byKey(const ValueKey('juri_final')));
    expect(SoloStore(prefs).jury()!.bands, hasLength(1));
    expect(SoloStore(prefs).jury()!.season, 2);
    await tap(t, find.bySemanticsLabel('Geri'));
    await openIdol(t);
    expect(find.textContaining('Jüri: WWWW'), findsOneWidget);
  });

  testWidgets('ilişkiler ve alışveriş: vakit geçir, eşya al, taşın', (t) async {
    final g = ready();
    g.s.money = 9000;
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tapText(t, 'İlişkiler');
    await tap(t, find.byKey(const ValueKey('anne_false')));
    expect(find.textContaining('Annen ile aranız ısındı'), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle(t);
    await tapText(t, 'Evim');
    await tap(t, find.byKey(const ValueKey('al_Kedi')));
    expect(SoloStore(prefs).load()!.items, contains('kedi'));
    await tapText(t, 'Taşın');
    await tap(t, find.byKey(const ValueKey('al_Stüdyo daire')));
    await skipFilm(t);
    final s = SoloStore(prefs).load()!;
    expect((s.home, s.money), (2, 9000 - 900 - 6000));
  });

  testWidgets('şarkı yaz, kaydet, akışta cevap ver, albüm çıkar', (t) async {
    final g = ready(phase: SoloPhase.kariyer);
    g.s
      ..pending = ['yazim', 'kayit']
      ..image = 60
      ..songs = [
        for (var i = 0; i < 3; i++) SongRecord('Eski $i', 5 + i, 0, 30)
      ]
      ..vault = const [SongRecord('Eski 3', 9, 0, 22)]
      ..posts = [Post('hayran', 'neonkalp', 'Çok güzeldi!', g.s.week, 5)];
    final theme = g.trend;
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tapText(t, '(gündemde)');
    await tapText(t, 'Geri al');
    await tapText(t, '(gündemde)');
    await tapText(t, kStyles.first.label);
    await tapText(t, theme.verse.first);
    await tapText(t, theme.chorus.first);
    await tap(t, find.byKey(const ValueKey('baslik_0')));
    await tapText(t, 'Devam');
    await tapText(t, 'Kayda gir');
    await tapText(t, 'Oynamadan geç');
    await tapText(t, 'Devam');
    await tapText(t, 'Telefon');
    await tapText(t, 'Akış');
    await tapText(t, 'Cevap ver');
    await tapText(t, 'Teşekkür et');
    expect(find.textContaining('Sen: Teşekkür et'), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle(t);
    await tapText(t, 'Müzik');
    await tapText(t, 'Albüm');
    // İkinci çıkmamış şarkı: yaz, oyna, arşive kaldır.
    await tap(t, find.byKey(const ValueKey('album_kayit')));
    await tapText(t, '(gündemde)');
    await tapText(t, kStyles.first.label);
    await tapText(t, theme.verse.first);
    await tapText(t, theme.chorus.first);
    await tap(t, find.byKey(const ValueKey('baslik_0')));
    await tapText(t, 'Oynamadan geç');
    expect(find.text('Arşive kaldırıldı'), findsOneWidget);
    await tapText(t, 'Devam');
    final fresh = SoloStore(prefs).load()!.vault.last.title;
    // Kayıttan sonra albüm sekmesine dönülür.
    await tapText(t, '$fresh ·');
    for (var i = 0; i < 4; i++) {
      await tapText(t, 'Eski $i ·');
    }
    await tapText(t, 'Albümü çıkar');
    await tapText(t, 'Devam');
    final s = SoloStore(prefs).load()!;
    expect(s.albums, hasLength(1));
    expect(s.vault, isEmpty);
    expect(s.draft!.theme, theme.key);
    expect(s.posts.any((p) => p.reply == 0), isTrue);
  });

  testWidgets('araç alınır, film oynar; teklif kabul edilir; grupla takılınır',
      (t) async {
    final g = ready(phase: SoloPhase.kariyer);
    g.s
      ..money = 20000
      ..offer = 'grup|Gece Sefası|20000'
      ..pending = ['transfer'];
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tapText(t, 'Gece Sefası grubuna geç');
    await skipFilm(t);
    expect(find.text('Gece Sefası üyesisin'), findsOneWidget);
    await tapText(t, 'Devam');
    await tapText(t, 'Evim');
    await tapText(t, 'Alışveriş');
    await tapText(t, 'Araç');
    await tap(t, find.byKey(const ValueKey('al_Pembe motor')));
    expect(find.byType(SoloCutscene), findsOneWidget);
    await skipFilm(t);
    await t.binding.handlePopRoute();
    await settle(t);
    await tapText(t, 'İlişkiler');
    await tap(t, find.byKey(const ValueKey('grupla_takil')));
    expect(find.textContaining('Grup uyumu'), findsOneWidget);
    await tap(t, find.byKey(const ValueKey('kisi_basin')));
    await tap(t, find.byKey(const ValueKey('basin_false')));
    final s = SoloStore(prefs).load()!;
    expect((s.group, s.ride, s.slots), ('Gece Sefası', 'motor', 1));
  });

  testWidgets('sahne akışı oynanır ve sonuç verir', (t) async {
    await start(t);
    double? out;
    unawaited(Navigator.of(t.element(find.byType(RootScreen)))
        .push<double>(MaterialPageRoute(
            builder: (_) => const SkillGameScreen(
                skill: Skill.dans, flow: true, portraits: [1, 2, 3, 4, 5])))
        .then((v) => out = v));
    await settle(t);
    await tapText(t, 'Başla');
    final area = t.getRect(find.byKey(const ValueKey('akis_sahne')));
    final finger = await t.startGesture(area.center);
    for (var i = 0;
        i < 900 && find.textContaining('Performans').evaluate().isEmpty;
        i++) {
      if (find.byKey(const ValueKey('akis_sahne')).evaluate().isNotEmpty) {
        await finger.moveTo(area.center + Offset((i % 9) * 6.0 - 24, 10));
      }
      await t.pump(const Duration(milliseconds: 50));
    }
    await finger.up();
    expect(t.takeException(), isNull);
    await tapText(t, 'Devam');
    expect(out, inInclusiveRange(0, 1));
  });

  testWidgets('yemek daveti kabul edilir, işler ekranı çalışır', (t) async {
    final g = ready(phase: SoloPhase.kariyer);
    g.s
      ..pending = ['teklif']
      ..star = 'Mavi'
      ..image = 90;
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tapText(t, 'Kabul et');
    await tapText(t, 'Devam');
    await tapText(t, 'İlişkiler');
    expect(find.textContaining('Flörtün'), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle(t);
    await tapText(t, 'İşler');
    await tapText(t, 'İmzala');
    await tapText(t, 'Ekip');
    await tapText(t, 'İşe al');
    final s = SoloStore(prefs).load()!;
    expect((s.love, s.partner, s.deals.length, s.coaches.length),
        (1, 'Mavi', 1, 1));
  });

  for (final k in Skill.values) {
    testWidgets('yetenek oyunu açılır, oynanır, sonuç verir: ${k.label}',
        (t) async {
      await start(t);
      double? out;
      unawaited(Navigator.of(t.element(find.byType(RootScreen)))
          .push<double>(MaterialPageRoute(
              builder: (_) =>
                  SkillGameScreen(skill: k, portraits: const [1, 61, 75])))
          .then((v) => out = v));
      await settle(t);
      await tapText(t, 'Başla');
      for (var i = 0;
          i < 1200 && find.textContaining('Performans').evaluate().isEmpty;
          i++) {
        await t.pump(const Duration(milliseconds: 60));
        if (k == Skill.dans &&
            find.textContaining('Sıra sende').evaluate().isNotEmpty) {
          await t.tap(find.byKey(const ValueKey('adim_0')));
        }
      }
      expect(find.textContaining('Performans'), findsOneWidget);
      await tapText(t, 'Devam');
      expect(out, inInclusiveRange(0, 1));
    });
  }

  testWidgets('dans düellosu küçük ekranda oynanır ve sonuç verir', (t) async {
    await start(t, size: const Size(320, 568), scale: 1.5);
    double? out;
    unawaited(Navigator.of(t.element(find.byType(RootScreen)))
        .push<double>(MaterialPageRoute(
            builder: (_) => const DuelScreen(
                me: 1, foe: 61, foeName: 'WWWWWWWWWWWW', power: .5)))
        .then((v) => out = v));
    await settle(t);
    await tapText(t, 'Başla');
    for (var i = 0;
        i < 600 && find.text('Devam').evaluate().isEmpty;
        i++) {
      await t.pump(const Duration(milliseconds: 60));
      if (i % 5 == 0 &&
          find.byKey(const ValueKey('duello_ok_0')).evaluate().isNotEmpty) {
        await t.drag(find.byKey(const ValueKey('duello_kaydir')),
            const Offset(0, -60),
            warnIfMissed: false);
      }
      expect(t.takeException(), isNull);
    }
    await tapText(t, 'Devam');
    expect(out, inInclusiveRange(0, 1));
  });

  testWidgets('hastayken dinlenilir, yatırım alınır (küçük ekran)', (t) async {
    final g = ready(phase: SoloPhase.kariyer);
    g.s
      ..money = 500000
      ..ailment = 'ses'
      ..sick = 3
      ..pending = ['sahne'];
    await SoloStore(prefs).save(g.s);
    await start(t, size: const Size(320, 568), scale: 1.5);
    await tapText(t, 'Devam Et: WWWW');
    expect(find.textContaining('Acıya rağmen'), findsOneWidget);
    await tapText(t, 'Dinlen, bu gece');
    await tapText(t, 'Devam');
    expect(SoloStore(prefs).load()!.pending, isNot(contains('sahne')));
    await tapText(t, 'Evim');
    await tap(t, find.byKey(const ValueKey('ev_alisveris')));
    await tapText(t, 'Yatırım');
    await tap(t, find.byKey(const ValueKey('al_Kiralık daire')));
    expect(SoloStore(prefs).load()!.ventures.keys, ['ev']);
  });

  testWidgets('ekran açılınca yapılan ilk iş de yolculukla başlar', (t) async {
    final g = ready();
    g.s.lastPlace = 'ev';
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    final street = find.byWidgetPredicate((w) =>
        w is Image &&
        w.image is AssetImage &&
        (w.image as AssetImage).assetName.contains('sokak_'));
    expect(street, findsNothing);
    await tapText(t, 'Dans dersi');
    expect(street, findsWidgets);
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    expect(street, findsNothing);
  });

  testWidgets('üç kayıt ayrı yaşar, silmek onay ister', (t) async {
    await SoloStore(prefs, 0).save(ready().s);
    await start(t);
    await openIdol(t);
    await tap(t, find.byKey(const ValueKey('yer_1')));
    await tapText(t, 'Yola çık');
    await skipFilm(t);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(SoloStore(prefs, 0).load()!.name, 'WWWWWWWWWWWW');
    expect(SoloStore(prefs, 1).load()!.name, 'Deniz');
    expect(SoloStore(prefs).slot, 1); // menü son oynananı sürdürür
    await tap(t, find.byKey(const ValueKey('sil_0')));
    expect(SoloStore(prefs, 0).load(), isNotNull);
    await tap(t, find.byKey(const ValueKey('sil_0')));
    expect(SoloStore(prefs, 0).load(), isNull);
    expect(SoloStore(prefs, 1).load(), isNotNull);
  });

  testWidgets('grup evinde odaya girince an yaşanır, kart kayıtlarda kalır',
      (t) async {
    final g = ready(phase: SoloPhase.kariyer);
    await SoloStore(prefs).save(g.s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tapText(t, 'Evim');
    await tap(t, find.byKey(const ValueKey('evoda_mutfak')));
    expect(find.text('Mutfak'), findsOneWidget);
    await tapText(t, 'Devam');
    await tap(t, find.byKey(const ValueKey('evoda_teras')));
    expect(find.textContaining('Bu dönem evde vakit'), findsOneWidget);
    Navigator.of(t.element(find.byType(SoloScreen))).pop();
    await settle(t);
    await SoloStore(prefs)
        .finish(SoloStore(prefs).load()!..ending = Ending.sakin);
    ProviderScope.containerOf(t.element(find.byType(RootScreen)))
        .invalidate(soloSaveProvider);
    await settle(t);
    await openIdol(t);
    await tap(t, find.byKey(const ValueKey('kart_0')));
    expect(find.textContaining('Kartını paylaş'), findsOneWidget);
    await tap(t, find.byKey(const ValueKey('kart_album')));
    expect(find.textContaining('Debüt gecesi'), findsOneWidget);
  });

  testWidgets('vazgeçmek onay ister ve veda sonunu açar', (t) async {
    await SoloStore(prefs).save(ready().s);
    await start(t);
    await tapText(t, 'Devam Et: WWWW');
    await tapText(t, 'Seçmeler');
    await tapText(t, 'Hayalimden');
    expect(SoloStore(prefs).load(), isNotNull);
    await tapText(t, 'Evet, bitir');
    expect(SoloStore(prefs).endings(), {Ending.veda});
  });
}

part of 'solo_game.dart';

// Söz defteri, kayıt, liste, albüm ve konser.

enum AlbumConcept {
  standart('Standart', 'En iyi şarkıların bir arada'),
  hikaye(
      'Tek hikâye', 'Aynı temadan en az iki şarkı ister, eleştirmenler sever'),
  canli('Canlı kayıt', 'En az bir konser vermiş olmalısın, hayranlar sever');

  const AlbumConcept(this.label, this.hint);
  final String label, hint;
}

const _rivalSongs = [
  ('Taç', 'Manifesto'), ('Supernova', 'Manifesto'), ('Manşet', 'Manifesto'), //
  ('Zirve', 'Manifesto'), ('Kanat', 'Neon Kuğu'), ('Lazer', 'Neon Kuğu'),
  ('Ayna Pisti', 'Neon Kuğu'), ('Gece Uçuşu', 'Neon Kuğu'),
  ('Solmayan', 'Gece Sefası'), ('Mektup', 'Gece Sefası'),
  ('Mor Saatler', 'Gece Sefası'), ('Yörünge', 'Kozmik'), ('Alfa', 'Kozmik'),
  ('Meteor', 'Kozmik'), ('Döngü', 'Bora'), ('Elmas Ay', 'Lara'),
  ('Yeniden Lara', 'Lara'), ('Roket Yakıtı', 'Kozmik'),
];

extension SoloMusic on SoloGame {
  // ── Söz defteri ──

  /// Bu dönem gündemdeki tema; tutturan şarkı daha çok dinlenir.
  SongTheme get trend => kThemes[(s.portrait * 7 + s.turn ~/ 8 * 5) % 6];

  /// Seçilebilecek temalar: gündem, ruh hâli ve biraz şans.
  List<SongTheme> get themes {
    final gone =
        s.flags.contains('anne_yok') && !s.flags.contains('anne_sarki');
    final r = Random(s.turn * 31 + s.portrait);
    final rest = kThemes.take(6).where((t) => t != trend).toList()..shuffle(r);
    return [if (gone) kThemes.last, trend, ...rest.take(3)];
  }

  /// 1 bayılır, -1 sevmez, 0 fark etmez.
  int taste(String mate, SongTheme t) {
    final h =
        (mate.codeUnits.fold(0, (a, b) => a + b) + kThemes.indexOf(t) * 7) % 5;
    return t.key == 'anne' || h == 0
        ? 1
        : h == 1
            ? -1
            : 0;
  }

  Set<String> get _usedTitles => {
        for (final x in [...s.songs, ...s.vault]) x.title,
        if (s.draft != null) s.draft!.title,
      };

  /// Dört başlık önerisi; daha önce kullanılan çıkmaz.
  List<String> titles(SongTheme t) {
    final used = _usedTitles;
    final r = Random(s.turn * 17 + s.vault.length * 5 + s.portrait);
    final out = <String>[...t.words.where((w) => !used.contains(w))]
      ..shuffle(r);
    for (var i = 0; out.length < 3 && i < 40; i++) {
      final w = '${_titleA[r.nextInt(12)]} ${t.words[r.nextInt(4)]}';
      if (!used.contains(w) && !out.contains(w)) out.add(w);
    }
    return out.take(3).toList();
  }

  /// Sözleri kurar. Giriş senin; nakaratı grupta herkes oylar.
  ({SongDraft draft, String vote}) compose(
      SongTheme t, SongStyle st, int verse, int hook, String title) {
    if (t.key == 'anne') s.flags.add('anne_sarki');
    final r = _rng;
    var vote = '';
    if (!boss) {
      final like =
          s.mates.reduce((a, b) => taste(b.name, t) < taste(a.name, t) ? b : a);
      if (r.nextDouble() < hookOdds(t)) {
        vote = 'Oylama bitti: nakaratın kabul edildi.';
      } else {
        hook = (hook + 1 + r.nextInt(2)) % 3;
        vote =
            'Oylama bitti: ${like.name} başka bir nakarat önerdi ve grup onu seçti.';
      }
    }
    final d = SongDraft(title, t.key, st.key, hook, [
      LyricLine('merkez', t.verse[verse]),
      LyricLine('nakarat', t.chorus[hook]),
      LyricLine('rap', t.rap[r.nextInt(2)]),
      LyricLine('dans', t.bridge[r.nextInt(2)]),
    ]);
    if (boss) {
      for (final l in d.lines) {
        l.singer = s.name;
      }
    }
    return (draft: d, vote: vote);
  }

  /// Sıradaki tekliyi yazar; oylama sonucunu döndürür.
  String writeSong(
      SongTheme t, SongStyle st, int verse, int hook, String title) {
    s.pending.remove('yazim');
    final c = compose(t, st, verse, hook, title);
    s.draft = c.draft;
    if (!boss) {
      for (final p in s.mates) {
        _addRel(keyOf(s, p.name), taste(p.name, t) * 4);
      }
    }
    s
      ..song += 3
      ..lastPlace = 'studyo';
    _clamp();
    return c.vote;
  }

  // Parça kavgası bitince sözler dağıtılır.
  void _deal(SongPart mine,
      {required bool won,
      required String foe,
      bool both = false,
      SongDraft? draft}) {
    final d = draft ?? s.draft;
    if (d == null) return;
    for (final l in d.lines) {
      final p = SongPart.values.byName(l.part);
      l.singer = p == mine
          ? (won ? (both ? '${s.name} ve $foe' : s.name) : foe)
          : holderOf(p)?.name ?? s.name;
    }
    // Kavgayı kaybeden de bir yerde duyulur.
    if (!d.lines.any((l) => l.singer.contains(s.name))) {
      d.lines.firstWhere((l) => l.part != mine.name).singer = s.name;
    }
  }

  // Ek bölüm yalnızca o satırı değiştirir.
  void _dealExtra(SongPart p,
      {required bool won, required String foe, required bool both}) {
    for (final l in s.draft?.lines ?? const <LyricLine>[]) {
      if (l.part == p.name && won) {
        l.singer = both ? '${s.name} ve $foe' : s.name;
      }
    }
  }

  /// Kayıtta çalışılan yetenek: söylediğin bölüme göre.
  Skill get takeSkill => skillOfDraft(s.draft);
  Skill skillOfDraft(SongDraft? d) {
    if (boss) return s.concept;
    // Henüz bölüm dağıtılmadıysa en iyi olduğun yer senindir.
    if (d == null || d.lines.every((l) => l.singer.isEmpty)) return s.best;
    final mine = d.lines.where((l) => l.singer.contains(s.name));
    return switch (mine.isEmpty ? 'nakarat' : mine.first.part) {
      'rap' => Skill.rap,
      'dans' => Skill.dans,
      _ => Skill.vokal,
    };
  }

  /// Kayıt sonucu 0..1; geçilirse yetenek konuşur. Kaliteyi döndürür (0..100).
  int record(double p) {
    s.pending.remove('kayit');
    final v = p < 0 ? (s.skills[takeSkill]! / 130).clamp(.1, .65) : p;
    s.draft?.take = v.toDouble();
    s
      ..energy -= 8
      ..lastPlace = 'studyo';
    if (p >= .6) _learn(takeSkill, 3);
    _clamp();
    return (v * 100).round();
  }

  // Taslağın listeye etkisi.
  double _draftPower(SongDraft? d) {
    if (d == null) return 0;
    final st = styleOf(d.style);
    return st.quality +
        (s.flags.contains('al:studyo') ? 3 : 0) +
        (d.style == 'deneysel' ? _rng.nextInt(17) - 6 : 0) +
        (d.theme == trend.key ? 3 : 0) +
        (d.theme == 'anne' ? 5 : 0) +
        (d.take < 0 ? 0 : d.take * 10 - 5);
  }

  // ── Liste ──

  /// Şarkının bugünkü sırası; listeden düştüyse null.
  int? positionNow(SongRecord x) {
    final p = x.position + (s.turn - x.turn) * x.drift ~/ 2;
    return p > 50 ? null : p;
  }

  /// Ezeli rakibin listedeki şarkıları.
  Map<int, FoeSong> _foeChart(Map<int, SongRecord> mine) {
    final out = <int, FoeSong>{};
    for (final x in (s.foe?.songs ?? const <FoeSong>[]).reversed) {
      var p = x.position + (s.turn - x.turn) * 3 ~/ 2;
      while (mine.containsKey(p) || out.containsKey(p)) {
        p++;
      }
      if (p <= 50) out[p] = x;
    }
    return out;
  }

  /// İlk 15; rakipler her ay değişir.
  List<({int pos, String title, String artist, bool mine})> chart() {
    final mine = <int, SongRecord>{};
    for (final x in s.songs.reversed) {
      var p = positionNow(x);
      if (p == null) continue;
      while (mine.containsKey(p)) {
        p = p! + 1;
      }
      mine[p!] = x;
    }
    final others = [..._rivalSongs]
      ..shuffle(Random(s.turn ~/ 2 * 13 + s.portrait));
    var k = 0;
    final foes = _foeChart(mine);
    return [
      for (var i = 1; i <= 15; i++)
        if (mine[i] case final x?)
          (pos: i, title: x.title, artist: artistOf(x), mine: true)
        else if (foes[i] case final x?)
          (
            pos: i,
            title: x.title,
            artist: '${s.rival} (${s.foe!.group})',
            mine: false
          )
        else
          (
            pos: i,
            title: others[k % others.length].$1,
            artist: others[k++ % others.length].$2,
            mine: false
          )
    ];
  }

  // ── Albüm ──

  /// Şimdiki gruba geçtiğin dönem; önceki şarkılar eski grubundur.
  int get joinedAt => s.last['yeni_grup'] ?? 0;
  String artistOf(SongRecord x) => x.solo
      ? s.name
      : x.turn >= joinedAt
          ? s.group
          : s.flags
                  .where((f) => f.startsWith('eski_grup:'))
                  .lastOrNull
                  ?.substring(10) ??
              s.group;

  List<SongRecord> get singles {
    final done = {for (final a in s.albums) ...a.tracks};
    final solo = s.path == SoloPath.solo;
    return [
      for (final x in s.songs)
        if (!done.contains(x.title) &&
            x.solo == solo &&
            (solo || x.turn >= joinedAt))
          x
    ];
  }

  /// Albüme girebilecekler: teklilerin ve arşivdeki çıkmamış kayıtlar.
  List<SongRecord> get albumPool => [
        for (final x in s.vault)
          if (x.solo == boss) x,
        ...singles
      ];
  bool unreleased(SongRecord x) => s.vault.any((v) => v.title == x.title);

  static const int albumMin = 4, albumNew = 2, albumGap = 18;

  int albumCost(int tracks) =>
      s.path == SoloPath.solo ? priced(4000 + tracks * 1000) : 0;

  String? albumBlocked(List<SongRecord> t, AlbumConcept c) {
    final wait =
        s.albums.isEmpty ? 0 : albumGap - (s.turn - s.albums.last.turn);
    if (wait > 0) return 'Son albüm daha çok yeni. $wait dönem bekle.';
    if (t.length < albumMin) return 'Albüm için en az $albumMin şarkı seç.';
    if (t.where(unreleased).length < albumNew) {
      return 'En az $albumNew çıkmamış şarkı seç. "Albüme kayıt" ile yenisini hazırla.';
    }
    if (s.slots < 1) return 'Bu dönem doldu. Önce ilerle.';
    if (s.money < albumCost(t.length)) return 'Paran yetmiyor.';
    if (c == AlbumConcept.hikaye &&
        !t.any((a) => t.where((b) => b.theme == a.theme).length >= 2)) {
      return 'Aynı temadan iki şarkı seç.';
    }
    if (c == AlbumConcept.canli && !s.last.containsKey('konser')) {
      return 'Önce bir konser ver.';
    }
    return null;
  }

  AlbumRecord releaseAlbum(List<SongRecord> t, String title, AlbumConcept c,
      int cover, String lead) {
    final q = t.fold(0, (a, x) => a + 51 - x.position) / t.length;
    final fresh = t.where(unreleased).toList();
    // Sızan kaydın sürprizi kalmaz.
    final surprise = min(4, fresh.where((x) => !leaked(x)).length);
    final solo = s.path == SoloPath.solo;
    final leadPos = t.firstWhere((x) => x.title == lead).position;
    final score = (28 +
            q * 1.05 +
            (c == AlbumConcept.hikaye ? 9 : 0) +
            min(8, t.length) * 1.2 +
            surprise * 1.5 +
            _rng.nextInt(9) -
            4)
        .round()
        .clamp(15, 100);
    final sales = ((s.fans * .13 + 700 * q) *
            (.5 + score / 100) *
            (c == AlbumConcept.canli ? 1.25 : 1) *
            (1 + (51 - leadPos) / 160) *
            (.85 + surprise * .06) *
            (.8 + _rng.nextDouble() * .4))
        .round();
    final pos = (52 - score * .5 - min(12, sqrt(sales) / 45)).round();
    final a = AlbumRecord(title, c.name, lead, cover, s.turn, sales,
        pos.clamp(1, 40), score, [for (final x in t) x.title], solo);
    s
      // Arşivdekiler albümle birlikte ilk kez duyulur.
      ..songs = [...s.songs, for (final x in fresh) x.at(s.turn)]
      ..vault = [
        for (final x in s.vault)
          if (!fresh.any((f) => f.title == x.title)) x
      ]
      ..albums = [...s.albums, a]
      ..slots -= 1
      ..money += (sales * (solo ? .16 : .05)).round() - albumCost(t.length)
      ..fans += sales ~/ 70
      ..mood += score >= 70 ? 14 : 4
      ..lastPlace = 'studyo';
    if (score >= 80) _addRel('basin', 6);
    _addRel('hayran', c == AlbumConcept.canli ? 9 : 5);
    _post(
        'hayran', '"$title" albümünü baştan sona dinledim. "$lead" bambaşka.');
    _post(
        'basin',
        '"$title": eleştirmen puanı $score. ${score >= 75 ? 'Yılın en iyilerinden.' : score >= 50 ? 'Umut veren bir iş.' : 'Aceleye gelmiş.'}');
    _snap('album', 'İlk albüm: ${a.title}', 'studyo', band: true);
    _clamp();
    return a;
  }

  List<String> albumTitles(List<SongRecord> t) {
    final used = {for (final a in s.albums) a.title};
    final n = s.albums.length + 1;
    return [
      for (final x in [
        if (t.isNotEmpty) t.first.title,
        s.path == SoloPath.solo ? 'Sadece ${s.name}' : 'Biz: ${s.group}',
        const [
          'Işıklar Yanınca',
          'Kulis Kapısı',
          'Yedi Yıldız',
          'Son Perde',
          'Eve Dönüş'
        ][n % 5],
        'Bölüm $n',
      ])
        if (!used.contains(x)) x
    ].take(3).toList();
  }
}

part of 'solo_game.dart';

// Ezeli rakip: seçmede tanıştığın kişi başka grupta yıldız olur ve yıllarca
// karşına çıkar. Adı ve yüzü s.rival, ilişkisi 'rival' anahtarındadır.

extension SoloFoe on SoloGame {
  static const _groups = ['Kozmik', 'Neon Kuğu', 'Gece Sefası', 'Manifesto'];
  static const _chapters = [4, 18, 30, 46, 60, 78, 98, 130];
  static const _hits = [
    'Kırık Taç', 'Benden Sonra', 'Ayna Kırığı', 'Kimin Gecesi', //
    'Soğuk Neon', 'İkinci Raunt', 'Adımı Ezberle', 'Son Alkış',
    'Gölgen', 'Işık Hızı', 'Yine Ben', 'Perde',
  ];

  /// Rakip senin grubunda debüt ettiyse rakiplik başkasına geçer.
  void _meetFoe(List<Peer> out) {
    if (s.foe != null) return;
    final taken = {
      s.name, s.friend, //
      for (final p in s.mates) p.name,
      for (final p in s.cast) p.name
    };
    if (s.mates.any((p) => p.name == s.rival)) {
      final old = s.rival, bond = relationOf(s, 'rival');
      final l = out.where((p) => !taken.contains(p.name)).toList()
        ..sort((a, b) => b.score.compareTo(a.score));
      if (l.isNotEmpty) {
        s
          ..rival = l.first.name
          ..rivalPortrait = l.first.portrait;
      } else {
        final faces = {
          s.portrait, s.friendPortrait, //
          for (final p in s.mates) p.portrait,
          for (final p in s.cast) p.face
        };
        s
          ..rival = SoloGame._names.firstWhere((n) => !taken.contains(n))
          ..rivalPortrait = [
            for (var f = 1; f <= 60; f++)
              if (!faces.contains(f)) f
          ][(s.portrait * 7) % 50];
      }
      s.rel['p:$old'] = max(35, bond);
      s.rel['rival'] = 15;
      s.close = [for (final k in s.close) k == 'rival' ? 'p:$old' : k];
    }
    final free = _groups.where((g) => g != s.group).toList();
    s.foe = Foe(free[s.portrait % free.length],
        Skill.values[(s.strength.index + 1 + s.portrait % 2) % 3],
        fans: max(1500, (s.fans * .9).round()));
  }

  String get foeLabel {
    final r = relationOf(s, 'rival');
    return r >= 70
        ? 'Dost rakip'
        : r >= 45
            ? 'Aranızda saygı var'
            : r >= 20
                ? 'Rakipsiniz'
                : 'Düşman gibisiniz';
  }

  void _foeTurn(List<String> notes) {
    _meetFoe(const []);
    final f = s.foe!;
    if (f.group == s.group) {
      // Senin geçtiğin grupta kalmaz.
      f.group = _groups.firstWhere((g) => g != s.group);
      notes.add('${s.rival} artık ${f.group} grubunda.');
    }
    // Hep ensende: sen büyüdükçe o da büyür.
    final goal = s.fans * (.8 + .4 * _rng.nextDouble()) + 1000;
    f.fans += ((goal - f.fans) * .08).round();
    // Rekabet, bakılmayan dostluğu aşındırır.
    if (relationOf(s, 'rival') > 30) _addRel('rival', -1);
  }

  /// Sıradaki bölümün zamanı geldiyse olayı açar.
  bool _foeStory() {
    final n = s.last['ezeli_bolum'] ?? 0;
    if (n >= _chapters.length || s.turn < _chapters[n]) return false;
    if (griefLeft > 0) return false;
    final key = n < _chapters.length - 1
        ? 'ezeli_${n + 1}'
        : relationOf(s, 'rival') >= 40
            ? 'ezeli_son_dost'
            : 'ezeli_son_dusman';
    s
      ..event = key
      ..last['ezeli_bolum'] = n + 1
      ..last[key] = s.turn;
    return true;
  }

  // ── Aynı gece çıkan şarkılar ──

  /// Her iki şarkından birinde o da aynı gece yayınlar.
  bool get foeTonight => s.foe != null && s.songs.length.isOdd;

  void _foeRelease(SongRecord mine) {
    final f = s.foe!;
    var pos = _chartPos(_quality(.75, null) + _rng.nextInt(9) - 1, 20);
    if (pos == mine.position) pos += pos < 50 ? 1 : -1;
    f.songs = [
      ...f.songs,
      FoeSong(_hits[f.songs.length % _hits.length], pos, s.turn)
    ];
    _score(mine.position < pos);
    s.last['ezeli_sira'] = pos;
    _post(
        'rakip',
        mine.position < pos
            ? '${s.rival} bu kez geride kaldı. Rövanş gelecek, görürsünüz.'
            : '${s.rival} yine önde! Bu rekabet bitmez diyen haklıymış.');
  }

  void _score(bool win) {
    final f = s.foe!;
    _addRel('rival', win ? -5 : -2);
    if (win) {
      f.mine += 1;
      s.mood += 4;
    } else {
      f.hers += 1;
      f.fans += f.fans ~/ 25;
      s.mood -= 3;
    }
  }

  // ── Meydan okuma ──

  /// Rakibin o yetenekteki gücü. Kendi alanında tehlikelidir.
  int foeSkill(Skill k) => (max(40 + s.turn * .34, s.skills[s.best]! - 14.0) +
          (k == s.foe!.strength ? 14 : 0))
      .round()
      .clamp(0, 99);

  double foeOdds(Skill k, [double p = .55]) =>
      (.42 - hard * .06 + (s.skills[k]! - foeSkill(k)) / 110 + (p - .5) * .9)
          .clamp(.06, .95);

  /// [k] boşsa elini uzatırsın: kazanan yoktur, aranız düzelir.
  ({bool good, String title, String text, String effects}) faceOff(Skill? k,
      [double p = -1]) {
    s.pending.remove('kapisma');
    s.last['kapisma'] = s.turn;
    if (k == null) {
      _addRel('rival', 14);
      s.image += 2;
      _trait(Persona.sadik);
      _clamp();
      return (
        good: true,
        title: 'Yarışma yok',
        text:
            'Kameralar kavga bekliyordu. Sen elini uzattın. ${s.rival} bir saniye baktı, sonra sıktı.',
        effects: '${s.rival} +14 · İmaj +2'
      );
    }
    _trait(Persona.hirsli);
    final win = _rng.nextDouble() < foeOdds(k, p < 0 ? .45 : p);
    final fans = 700 + s.fans ~/ (win ? 50 : 90);
    _score(win);
    s.fans += win ? fans : -fans;

    s.energy -= 10;
    _post(
        win ? 'hayran' : 'rakip',
        win
            ? '{name} o sahneyi yaktı, külü bile kalmadı.'
            : '${s.rival} bugün tarih yazdı.');
    _clamp();
    return (
      good: win,
      title: win ? 'Son söz senin!' : '${s.rival} kazandı',
      text: win
          ? 'Son saniyede salon ayağa kalktı. ${s.rival} mikrofonunu sana doğru eğdi: "Bugünlük."'
          : 'Bir nefes geç kaldın, o kaçırmadı. Koridorda yanından geçerken durdu: "İyiydin. Ben daha iyiydim."',
      effects:
          'Takipçi ${win ? '+' : '−'}${_num(fans)} · Skor: sen ${s.foe!.mine}, ${s.rival} ${s.foe!.hers}'
    );
  }

  String? get foeEnding {
    final f = s.foe;
    if (f == null || f.mine + f.hers == 0) return null;
    return s.flags.contains('ezeli_dost')
        ? '${s.rival} arada bir arıyor. Skoru ikiniz de hâlâ biliyorsunuz: ${f.mine} sana, ${f.hers} ona.'
        : s.flags.contains('ezeli_leke')
            ? 'Bir ismi hiç anmıyorsun: ${s.rival}. Kapanan o mikrofon hâlâ kulağında.'
            : 'Yıllar sonra bir kafede ${s.rival} ile göz göze geldin. Skor ${f.mine} - ${f.hers}. İkiniz de hafifçe başınızı eğdiniz.';
  }
}

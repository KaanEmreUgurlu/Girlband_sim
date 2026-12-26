part of 'solo_game.dart';

/// Bir değerlendirmenin sonucu.
class EvalResult {
  final int rank;
  final bool passed, debut, duel, bigYes, bigNo, mvp;
  final List<String> out;
  const EvalResult(
      {required this.rank,
      required this.passed,
      this.debut = false,
      this.duel = false,
      this.bigYes = false,
      this.bigNo = false,
      this.mvp = false,
      this.out = const []});
}

/// İlişkiler ekranındaki kişi ya da topluluk.
class Bond {
  final String key, name, role;
  final int? portrait;
  final int value;
  const Bond(this.key, this.name, this.role, this.portrait, this.value);
}

/// Şarkıda istenebilecek bölümler. [skill] null ise karizma sayılır.
enum SongPart {
  nakarat('Nakarat', Skill.vokal),
  dans('Dans arası', Skill.dans),
  rap('Rap bölümü', Skill.rap),
  merkez('Merkez ve açılış', null);

  const SongPart(this.label, this.skill);
  final String label;
  final Skill? skill;
}

enum Tactic {
  ikna('Yeteneğimi göstereyim'),
  menajer('Menajerle konuşayım'),
  kavga('Bu bölüm benim!'),
  paylas('Paylaşalım mı?'),
  beste('Bu şarkıyı ben yazdım'),
  birak('Bu şarkıda senin olsun');

  const Tactic(this.label);
  final String label;
}

const kMonths = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', //
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];
const _titleA = [
  'Neon', 'Gece', 'Pembe', 'Son', 'Yarım', 'Deli', 'Sessiz', 'Bin', //
  'Kayıp', 'Tatlı', 'Uzak', 'Parlak',
];
const _titleB = [
  'Kalp', 'Dans', 'Mesaj', 'Yıldız', 'Söz', 'Şehir', 'Rüya', 'Işık', //
  'Bilet', 'Ayna', 'Yaz', 'Fısıltı',
];

extension SoloCareer on SoloGame {
  static const int turnsPerYear = 24, lastTurn = 144;

  String get dateLabel => career || s.turn > 0
      ? '${s.turn ~/ turnsPerYear + 1}. Yıl · ${kMonths[s.turn % turnsPerYear ~/ 2]}'
      : '${s.week}. Hafta';

  // ── İlişkiler ──

  void _addRel(String key, int d) {
    final v = (relationOf(s, key) + d).clamp(0, 100);
    if (key == 'friend') {
      s.bond = v;
    } else {
      s.rel[key] = v;
    }
  }

  void _eventRel(String key, int d) {
    switch (key) {
      case 'all':
        for (final p in s.mates) {
          _addRel(keyOf(s, p.name), d);
        }
      case 'who':
        if (s.who != null) _addRel(keyOf(s, s.who!), d);
      case 'who2':
        if (s.who2 != null) _addRel(keyOf(s, s.who2!), d);
      case 'sevgili':
        if (s.partner != null) _addRel(keyOf(s, s.partner!), d);
      case 'kisi':
        if (s.kisi != null) _addRel(keyOf(s, s.kisi!), d);
      case 'star':
        if (s.star != null) _addRel('c:${s.star}', d);
      default:
        _addRel(key, d);
    }
  }

  String relLabel(String key) => switch (key) {
        'all' => 'Grup',
        'who' => s.who ?? '',
        'who2' => s.who2 ?? '',
        'anne' => 'Annen',
        'rival' => s.rival,
        'friend' => s.friend,
        'menajer' => 'Menajer',
        'hayran' => 'Hayranlar',
        'basin' => 'Basın',
        'antrenor' => 'Antrenör',
        'sevgili' => s.partner ?? '',
        'kisi' => s.kisi ?? '',
        'star' => s.star ?? '',
        _ => key.replaceFirst(RegExp('^[cpk]:'), ''),
      };

  /// İlişkiler ekranının listesi.
  List<Bond> bonds() {
    Bond one(String key, String name, String role, [int? face]) =>
        Bond(key, name, role, face, relationOf(s, key));
    final group = career ? s.mates : s.peers.where((p) => !p.out).toList();
    final names = {for (final p in group) p.name};
    final role = career
        ? (s.path == SoloPath.solo ? 'Eski grup arkadaşın' : s.group)
        : 'Aday arkadaşın';
    return [
      if (!s.flags.contains('anne_yok'))
        one('anne', 'Annen', 'Ailen', motherPortrait),
      if (s.partner case final p?)
        one(
            keyOf(s, p),
            p,
            const ['', 'Flörtün', 'Sevgilin', 'Nişanlın', 'Eşin'][s.love],
            faceOf(s, p)),
      for (final p in s.cast)
        if (p.name != s.partner && !names.contains(p.name))
          one('k:${p.name}', p.name,
              p.name == s.ex ? 'Eski sevgilin' : tieOf(p.tie).label, p.face),
      if (!names.contains(s.friend))
        one('friend', s.friend, 'En eski arkadaşın', s.friendPortrait),
      if (!names.contains(s.rival))
        one('rival', s.rival, s.foe == null ? 'Rakibin' : 'Ezeli rakibin',
            s.rivalPortrait),
      for (final p in group)
        if (p.name != s.partner)
          one(keyOf(s, p.name), p.name, role, p.portrait),
      for (final n in s.circle)
        if (n != s.partner)
          one('c:$n', n, n == s.ex ? 'Eski sevgilin' : contactOf(n)?.job ?? '',
              contactOf(n)?.portrait),
      if (trainee) one('antrenor', 'Antrenör', 'Notunu o veriyor'),
      if (career) ...[
        one('menajer', 'Menajer', 'Sözleşme ve parça kavgaları'),
        one('hayran', 'Hayranlar', 'Şarkıların yükselişi'),
        one('basin', 'Basın', 'Skandalların etkisi'),
      ],
    ];
  }

  /// İlişkinin sözle hâli; sayı gösterilmez.
  String bondLabel(String key, int v) {
    final work = SoloFame.offices.contains(key);
    return v >= 75
        ? (work ? 'Çok güçlü' : 'Çok yakın')
        : v >= 45
            ? (work ? 'İyi' : 'Yakın')
            : v >= 20
                ? (work ? 'Zayıf' : 'Soğuk')
                : (work ? 'Kötü' : 'Kopmak üzere');
  }

  static const int giftPrice = 400;

  String? meetBlocked(Bond b, {required bool gift}) {
    if (s.event != null || s.pending.isNotEmpty || s.evaluationDue) {
      return 'Önce seni bekleyen olaya karar ver.';
    }
    if (gift) {
      if (s.used.contains('jest:${b.key}')) return 'Bunu daha yeni yaptın.';
      return s.money < giftPrice ? 'Paran yetmiyor.' : null;
    }
    if (s.slots < meetSlots(b)) {
      return behindWall(b)
          ? 'Çevrendeki kalabalık yüzünden ona 2 hak ayırman gerekir.'
          : 'Bu hafta doldu.';
    }
    return s.energy < 8 ? 'Bunun için fazla yorgunsun.' : null;
  }

  /// Vakit geçirmek hak ve enerji, jest yapmak para ister.
  String meet(Bond b, {required bool gift}) {
    final why = meetBlocked(b, gift: gift);
    if (why != null) return why;
    final before = b.value;
    if (gift) {
      s.used.add('jest:${b.key}');
      s.money -= giftPrice;
      _addRel(b.key, 7);
    } else {
      s
        ..slots -= meetSlots(b)
        ..energy -= 8
        ..mood += b.portrait != null || b.key == 'anne' ? 6 : 1;
      // Çok gergin ilişkide ilk adım daha zor.
      _addRel(b.key, before < 20 ? 7 : 11);
    }
    if (!gift && b.portrait != null) _goOut();
    _met(b.key);
    _clamp();
    final now = bondLabel(b.key, relationOf(s, b.key));
    final was = bondLabel(b.key, before);
    return was == now
        ? '${b.name} ile aranız ısındı.'
        : '${b.name}: $was → $now';
  }

  // ── Ev ve alışveriş ──

  String? homeBlocked(int i) {
    if (i == s.home) return inHouse ? null : 'Burada yaşıyorsun.';
    return s.money < kHomes[i].deposit ? 'Taşınmak için paran yetmiyor.' : null;
  }

  bool moveTo(int i) {
    if (homeBlocked(i) != null) return false;
    final better = i > s.home;
    if (inHouse) {
      // Grup evinden ayrılmak uyumu biraz bozar.
      s.flags.remove('grup_evi');
      _eventRel('all', -4);
    }
    s
      ..money -= i == s.home ? 0 : kHomes[i].deposit
      ..home = i
      ..lux += better ? 4 : 0
      ..mood += better ? 12 : -6
      ..lastPlace = 'ev';
    if (better) _snap('ev$i', 'Yeni evim: ${kHomes[i].name}', 'ev');
    _clamp();
    return true;
  }

  // Kirasını ödeyemeyen bir alt eve taşınır.
  void _maybeEvicted(List<String> notes) {
    if (s.money >= -1200 || s.home == 0 || inHouse) return;
    s
      ..home -= 1
      ..mood -= 12;
    notes.add('Kirayı ödeyemedin; ${kHomes[s.home].name.toLowerCase()} senin.');
  }

  bool buyItem(HomeItem i) {
    if (s.items.contains(i.key) || s.money < i.price) return false;
    s
      ..money -= i.price
      ..mood += 3 + i.comfort
      ..items = {...s.items, i.key};
    _clamp();
    return true;
  }

  String? treatBlocked(Treat t) {
    if (t.key == 'cicek' && s.partner == null) return 'Şimdilik kimse yok.';
    if (t.key.startsWith('anne') && s.flags.contains('anne_yok')) {
      return 'Artık gerek yok.';
    }
    if (t.once && s.flags.contains('al:${t.key}')) return 'Bu zaten senin.';
    if (s.used.contains('al:${t.key}')) return 'Bir sonraki haftaya.';
    return s.money < t.price ? 'Paran yetmiyor.' : null;
  }

  // Kafein birikir; çok içmenin bedeli var.
  bool treat(Treat t) {
    if (treatBlocked(t) != null) return false;
    s.money -= t.price;
    t.once ? s.flags.add('al:${t.key}') : s.used.add('al:${t.key}');
    switch (t.key) {
      case 'anne':
        _addRel('anne', 14);
        s.mood += 6;
      case 'icecek':
        s
          ..energy += 30
          ..caffeine += 2;
      case 'cicek':
        _eventRel('sevgili', 12);
      case 'ders':
        _learn(s.best, 5);
      case 'stil':
        s
          ..charm += 4
          ..lux += 3;
      case 'tatil':
        s
          ..mood += 30
          ..energy += 35;
      case 'bagis':
        s.image += 8;
        _addRel('hayran', 5);
      case 'anne_ev':
        _addRel('anne', 40);
        s
          ..mood += 25
          ..image += 5;
      case 'studyo':
        s.lux += 10;
      case 'marka':
        s.lux += 15;
      case 'taki':
        s.lux += 12;
    }
    _clamp();
    return true;
  }

  // ── Kariyer akışı ──

  static const int _adFans = 3000;
  int get adFans => _adFans;

  /// Reklam ücreti: takipçi, imaj ve yaşam tarzı.
  int get adPay =>
      ((400 + 9 * sqrt(s.fans)) *
              (.5 + s.image / 100) *
              (1 + min(80, s.lux) / 100) *
              _starPay *
              styleBoost /
              50)
          .round() *
      50;

  int get monthlyPay =>
      ((1400 + 5 * sqrt(s.fans)) *
                  (1 + (s.salary - 1) * .35) *
                  _starPay *
                  (1 - hard * .12) /
                  50)
              .round() *
          50 +
      (s.path == SoloPath.grup ? 0 : 800 + 3 * sqrt(s.fans).round());

  int get royalties => s.songs
      .fold(0, (t, x) => t + (51 - (positionNow(x) ?? 51)) * x.share ~/ 2);

  void _debut(int rank) {
    final role = _debutEnding(rank);
    final out = s.peers.where((p) => p.out).toList();
    s
      ..phase = SoloPhase.kariyer
      ..role = role
      ..mates = s.peers.where((p) => !p.out).toList()
      ..peers = []
      ..turn = 0
      ..contractEnd = 72
      ..slots = SoloState.weekSlots
      ..energy = 90
      ..mood += 20
      ..money += 4000
      ..fans += 2500
      ..image = 50
      ..pending = []
      ..who = null
      ..who2 = null
      ..event = 'grup_adi';
    _meetFoe(out);
    s.last.remove('yer');
    _lockPart();
    s.last['grup_adi'] = 0;
    s.last['yildiz'] = 1;
    s.last['grup_ev'] = 0;
    s.flags.add('grup_evi');
    _snap('debut', 'Debüt gecesi', 'sahne', band: true);
  }

  void _castEvent(SoloEvent e) {
    if (e.key.startsWith('linc_')) s.last.remove('kivilcim');
    final all = e.title +
        e.text +
        e.choices.map((c) => c.label + c.outcome).join() +
        e.choices.map((c) => c.fx.rel.keys.join()).join();
    if (all.contains('{star}')) {
      final c = s.circle.where((n) => n != s.partner).toList();
      if (c.isNotEmpty) s.star = c[_rng.nextInt(c.length)];
    }
    if (!all.contains('{mate') && !all.contains('who')) return;
    final m = [...s.mates]..shuffle(_rng);
    if (m.isEmpty) return;
    if (const {'mate_ayriliyor', 'soguk_savas', 'patlama'}.contains(e.key)) {
      m.sort((a, b) => relationOf(s, keyOf(s, a.name))
          .compareTo(relationOf(s, keyOf(s, b.name))));
    }
    s
      ..who = m[0].name
      ..who2 = m.length > 1 ? m[1].name : null;
  }

  void _applyFlag(String flag) {
    if (flag.startsWith('ad:')) {
      s.group = flag.substring(3);
      return;
    }
    switch (flag) {
      case 'solo' || 'dagildi':
        s.path = SoloPath.solo;
        s.last['yol'] = s.turn;
      case 'ikisi':
        s.path = SoloPath.ikisi;
      case 'sevgili':
        _maybeToxic(s.partner!);
        _becomeLover(s.partner!);
      case 'kisi_sevgili':
        if (s.partner != null) _breakUp();
        _maybeToxic(s.kisi!);
        _becomeLover(s.kisi!);
      case 'barisma':
        _reunite();
      case 'ex_kapandi':
        s.flags.add('kapandi:${s.ex}');
        s.ex = null;
      case 'ayril_son':
        if (s.partner == null) return;
        _breakUp();
        s.flags.add('kapandi:${s.ex}');
        s.ex = null;
      case 'toksik_adim':
        s.last['toksik_n'] = (s.last['toksik_n'] ?? 0) + 1;
      case 'toksik_sinir':
        // Sınır koymak da bir şey öğretir.
        s.last['toksik_n'] = (s.last['toksik_n'] ?? 0) + 1;
        s.lead += 3;
      case 'sac_tamam':
        s.flags.remove('sac_haber');
      case 'gizli_bitti':
        s.flags
          ..remove('gizli_evli')
          ..add('ask_acik');
      case 'nisan':
        s.love = 3;
        _snap('nisan', '${s.partner} ile nişan', 'kafe',
            faces: [if (faceOf(s, s.partner) case final f?) f],
            room: 'kafe_sahil');
        s.last['nisan'] = s.turn;
        s.flags.add('ask_acik');
      case 'ayril':
        _breakUp();
      case 'anne_yok':
        s
          ..flags.add('anne_yok')
          ..rel.remove('anne')
          ..chats.removeWhere((c) => c.name == 'Annen' && c.reply == -1);
        s.last['yas'] = s.turn;
      case 'linc':
        s.last['linc'] = s.turn;
      case 'sizinti':
        s.flags.add('sizdi:${s.demo}');
      case 'sizinti_yayin':
        _rushLeak();
      case 'don':
        s.path = SoloPath.grup;
      case 'uye_degisti':
        final i = s.mates.indexWhere((p) => p.name == s.who);
        if (i < 0) return;
        final old = {
          s.name,
          s.friend,
          s.rival,
          for (final p in s.cast) p.name,
          for (final p in s.mates) p.name
        };
        final faces = {
          s.portrait,
          for (final p in s.cast) p.face,
          for (final p in s.mates) p.portrait
        };
        final names = SoloGame._names.where((n) => !old.contains(n)).toList();
        final free = [
          for (var f = 1; f <= 60; f++)
            if (!faces.contains(f)) f
        ];
        s.mates[i] = Peer(names[_rng.nextInt(names.length)],
            free[_rng.nextInt(free.length)], s.mates[i].score - 4);
        s.rel['p:${s.mates[i].name}'] = 40;
      default:
        s.flags.add(flag);
    }
  }

  List<String> _endTurn() {
    final notes = <String>[];
    s
      ..week += 1
      ..turn += 1
      ..energy += 24 + s.slots * 8 - (s.path == SoloPath.ikisi ? 8 : 0)
      ..mood += min(6, comfort ~/ 4) - 2
      ..slots = SoloState.weekSlots;
    // Ün de imaj da ilgi ister.
    s.fans -= s.fans ~/ 150;
    if (s.image > 60) s.image -= 1;
    s.used.clear();
    _fadeRelations();
    if (s.love > 0 && s.flags.contains('toksik:${s.partner}')) s.mood -= 2;
    s.caffeine = max(0, s.caffeine - 1);
    _feed();
    _phone();
    _personaDrift();
    _lockPart();
    _clipTurn();
    _foeTurn(notes);
    _backlash(notes);
    _managerCampaign(notes);
    _houseTurn(notes);
    _secretTurn(notes);
    healthTurn(notes);
    ventureTurn(notes);
    for (final p in s.mates) {
      p.score = min(96, p.score + .1 + _rng.nextDouble() * .3);
    }
    // İkili hayat grupta kıskançlık yaratır.
    if (s.path == SoloPath.ikisi && s.turn % 3 == 0) _eventRel('all', -2);
    final rent = this.rent;
    s.money -= rent;
    if (s.turn.isEven) {
      _monthly(notes, rent);
    }
    _maybeEvicted(notes);
    if (s.money < 0) {
      s.mood -= 6;
      notes.add('Borç içindesin.');
    }
    _clamp();
    if (s.turn >= lastTurn) {
      _finish(careerEnding());
      return notes;
    }
    _checkBadges(notes);
    _checkStar();
    if (griefLeft > 0) s.mood = min(55, s.mood);
    _clamp();
    if (s.turn == s.contractEnd) s.pending.add('sozlesme');
    if (s.turn % turnsPerYear == 0) s.pending.add('odul');
    if (s.turn % 8 == 1) s.pending.add('yazim');
    if (s.turn % 8 == 3 && s.draft != null) s.pending.add('kayit');
    if (s.turn % 8 == 2) {
      if (boss) {
        s.pending.add('konsept');
      } else if (partDue) {
        s.pending.add('parca');
      } else {
        _usualParts(notes);
      }
    }
    if (s.turn % 8 == 5) s.pending.add('sahne');
    if (_tourDue) s.pending.add('turne');
    if (s.turn % 24 == 20 && griefLeft == 0) s.pending.add('kapisma');
    // Turneden yeni dönen gruba hemen konser yazılmaz.
    if (_band &&
        s.turn % SoloBand.gigEvery == 7 &&
        s.songs.length >= 2 &&
        s.turn - (s.last['turne'] ?? -9) > 2) {
      s.pending.add('konser');
    }
    if (_clipDue) s.pending.add('klip');
    _familyTurn();
    if (s.pending.isEmpty && s.turn % 8 == 4 && _clubDue) {
      s.pending.add('kulup');
    }
    if (s.pending.isEmpty && !_maybeLoss() && !_foeStory() && !_maybeLeak()) {
      _maybeOffer();
      _maybeContact();
      if (s.pending.isEmpty) _maybeEvent();
    }
    return notes;
  }

  /// Her beş hayattan birinde yaşanır; günü baştan bellidir ama söylenmez.
  static const double lossChance = .2;

  // "Hafif hikâye" seçilirse hiç gelmez.
  bool _maybeLoss() {
    if (s.turn < 28 ||
        s.flags.contains('anne_yok') ||
        s.flags.contains('hafif')) {
      return false;
    }
    final day = s.last['anne_kader'] ??= _rng.nextDouble() < lossChance
        ? s.turn + _rng.nextInt(max(1, 124 - s.turn))
        : 9999;
    if (s.turn < day) return false;
    s.event = 'anne_kayip';
    s.last['anne_kayip'] = s.turn;
    return true;
  }

  // ── Parça paylaşımı ──

  /// O bölümü isteyen diğer üye.
  Peer contender(SongPart p) {
    final owner = holderOf(p);
    if (owner != null) return owner;
    // Senin yerini en iyi iki üye sırayla ister.
    final l = [...s.mates]
      ..sort((a, b) => mateSkill(b, p).compareTo(mateSkill(a, p)));
    return l[(s.last['parca_n'] ?? 0) % min(2, l.length)];
  }

  int _partSkill(SongPart p) => p.skill == null ? s.charm : s.skills[p.skill]!;

  double partChance(SongPart p, Tactic t) {
    if (t == Tactic.birak) return 0;
    final foe = contender(p);
    final rel = relationOf(s, keyOf(s, foe.name));
    // Yerini korumak, başkasının yerini almaktan kolaydır.
    final edge = (p == myPart
            ? .12
            : provenAt(p)
                ? .1
                : -.08) +
        (persona == Persona.hirsli ? .08 : 0);
    return switch (t) {
      Tactic.ikna =>
        .5 + edge + (_partSkill(p) - mateSkill(foe, p)) / 70 + (rel - 40) / 300,
      Tactic.menajer => .25 + edge + relationOf(s, 'menajer') / 140,
      Tactic.kavga => .45 + edge + s.charm / 220,
      Tactic.paylas => .55 + rel / 160,
      Tactic.beste => s.song >= 40 ? 1.0 : 0.0,
      Tactic.birak => 0.0,
    }
        .clamp(.05, t == Tactic.beste ? 1.0 : .95);
  }

  List<Tactic> get tactics => [
        Tactic.ikna, Tactic.menajer, Tactic.kavga, Tactic.paylas, //
        if (s.song >= 40) Tactic.beste,
      ];

  ({bool won, String text, String effects}) fightForPart(SongPart p, Tactic t) {
    final extra = p != myPart;
    final foe = contender(p), key = keyOf(s, foe.name);
    final won = _rng.nextDouble() < partChance(p, t);
    final part = p.label.toLowerCase();
    if (extra) {
      s.pending.remove('ek');
      s.last['ek_n'] = _bandSongs + 1;
      if (won) {
        s.last['ek'] = p.index;
        s.share += t == Tactic.paylas ? 6 : 12;
      }
    } else {
      s.pending.remove('parca');
      s.last['parca_n'] = _bandSongs;
      s.share = won ? (t == Tactic.paylas ? 24 : 30) : 14;
    }
    _trait(switch (t) {
      Tactic.kavga => Persona.asi,
      Tactic.menajer || Tactic.ikna => Persona.hirsli,
      Tactic.paylas || Tactic.birak => Persona.sadik,
      Tactic.beste => null,
    });
    int mate, all = 0;
    String text;
    switch (t) {
      case Tactic.ikna:
        mate = won ? -3 : 2;
        text = won
            ? p == SongPart.dans
                ? 'Aynanın önünde bir kez gösterdin. ${foe.name} müziği kapattı: "Tamam, senin."'
                : 'Kayıt odasında bir kez söyledin. ${foe.name} kulaklığı çıkardı: "Tamam, senin."'
            : '${foe.name} senden sonra girdi ve $part onun oldu. Haklıydı.';
      case Tactic.menajer:
        mate = -10;
        all = -3;
        _addRel('menajer', won ? 3 : -3);
        text = won
            ? 'Liste değişti: $part sende. Kimin istediğini herkes anladı.'
            : 'Menajer başını iki yana salladı: "Bunu aranızda çözün."';
      case Tactic.kavga:
        mate = -16;
        all = -4;
        text = won
            ? 'Sesin koridorda yankılandı. Bölüm senin ama stüdyoda kimse konuşmuyor.'
            : 'Kapı çarptı. Bölüm onda kaldı, çatlak da ikinizde.';
        if (_rng.nextDouble() < .35) {
          s
            ..image -= 6
            ..fans += 400;
          text += ' Birisi kaydetmiş; ses internette.';
        }
      case Tactic.paylas:
        mate = won ? 10 : 3;
        text = won
            ? 'İki sesle denediniz ve herkes sustu. Böylesi daha iyi.'
            : '${foe.name} gülümsedi: "Bu kez bende kalsın, sonrakinde sen."';
      case Tactic.beste:
        mate = 3;
        s.song -= 30;
        s.share = 38;
        text =
            'Defteri masaya koydun. Yapımcı okudu, $part için adını yazdı. ${foe.name} alkışladı.';
      case Tactic.birak:
        mate = 14;
        all = 2;
        text =
            'Söz kâğıdını ${foe.name} önüne ittin. Bir süre kâğıda, sonra sana baktı. O gece ilk o sarıldı.';
    }
    if (extra) {
      _dealExtra(p, won: won, foe: foe.name, both: t == Tactic.paylas);
    } else {
      _deal(p, won: won, foe: foe.name, both: t == Tactic.paylas);
    }
    _addRel(key, mate);
    if (all != 0) _eventRel('all', all);
    _clamp();
    return (
      won: won,
      text: text,
      effects:
          'Şarkıdaki payın %${s.share} · ${foe.name} ${mate > 0 ? '+' : '−'}${mate.abs()}'
    );
  }

  void pickConcept(Skill k) {
    s
      ..concept = k
      ..share = 45;
    s.pending.remove('konsept');
  }

  // ── Sahne, liste ve ödül ──

  String _newTitle() {
    final used = _usedTitles;
    String t;
    do {
      t = '${_titleA[_rng.nextInt(12)]} ${_titleB[_rng.nextInt(12)]}';
    } while (used.contains(t));
    return t;
  }

  /// Şarkının gücü; [performance] eksi ise yetenek konuşur.
  double _quality(double performance, SongDraft? d) {
    final solo = boss;
    final skill = solo ? s.skills[s.concept]! : s.skills[s.best]!;
    final perf = performance < 0 ? (skill / 130).clamp(0.0, .6) : performance;
    final team = solo
        ? s.charm * .8 + 12 + (s.coaches.contains(kCrew) ? 7 : 0)
        : s.mates.fold(0.0, (t, p) => t + p.score) / s.mates.length;
    final fear = s.weakness == Weakness.sahne ? s.fear * .06 : 0;
    return skill * .34 +
        team * .2 +
        perf * 20 +
        (solo ? s.song.clamp(0, 60) * .12 : harmonyOf(s) * .09) +
        s.image * .06 +
        _draftPower(d) +
        stageBonus +
        relationOf(s, 'hayran') * .06 +
        min(8, sqrt(s.fans) / 90) -
        (backlashLeft > 0 ? 5 : 0) -
        fear;
  }

  int _chartPos(double q, int luck) =>
      ((98 + s.turn * .045 + hard * 2.5 - q) * 1.25 +
              (_rng.nextDouble() - .5) * luck +
              1)
          .round()
          .clamp(1, 50);

  SongRecord release(double performance) {
    final solo = boss;
    _extraMoment(performance);
    final pos = _chartPos(_quality(performance, s.draft), 18);
    final d = s.draft;
    final style = d == null ? null : styleOf(d.style);
    final rec = SongRecord(d?.title ?? _newTitle(), pos, s.turn, s.share,
        solo: solo,
        theme: d?.theme ?? '',
        drift: style?.drift ?? 3,
        lines: d?.lines ?? const []);
    final up = 51 - rec.position;
    final gain = ((up * up * 2.6 * (.6 + s.share / 50) + s.fans * up / 700) *
            (style?.fans ?? 1) *
            (d?.hook == 0 ? 1.15 : 1) *
            styleBoost)
        .round();
    // İddialı söz konuşulur; bazen fazla konuşulur.
    s.last['son_skandal'] = 0;
    if (style != null &&
        _rng.nextDouble() < style.scandal + (d!.hook == 2 ? .15 : 0)) {
      s.last['son_skandal'] = 1;
      s.image -= 7;
      _post('basin', '"${rec.title}" sözleri tartışma yarattı.');
      _post('hater', '"${rec.title}" sözlerini gerçekten kimse okumadı mı?');
    }
    if (d?.hook == 1) _addRel('basin', 5);
    if (d?.style == 'duygusal') _addRel('hayran', 4);
    s.draft = null;
    s
      ..songs = [...s.songs, rec]
      ..fans += gain
      ..money += up * s.share
      ..energy -= 20
      ..mood += rec.position <= 10
          ? 14
          : rec.position <= 25
              ? 5
              : -5
      ..fear -= 6
      ..lastPlace = 'sahne';
    s.pending.remove('sahne');
    if (!solo) {
      _eventRel('all', rec.position <= 10 ? 4 : -1);
      _metAll();
    }
    _post(
        'hayran',
        _pick([
          for (final t in rec.position <= 10
              ? const [
                  '"#" elli kere çaldı, komşu da ezberledi.',
                  '"#" yüzünden otobüste durağımı kaçırdım. Değdi.',
                  'Alarmım artık "#". İlk kez isteyerek uyanıyorum.',
                ]
              : rec.position <= 25
                  ? const [
                      '"#" her dinleyişte daha güzel.',
                      '"#" gizli hazine, kimseye söylemeyin. Yok, söyleyin.',
                      '"#" köprüsünde ağlayan tek ben miyim?',
                    ]
                  : const [
                      '"#" bana geçmedi ama {name} burada parlıyor.',
                      '"#" fena değil, bir sonrakini bekliyorum.',
                      '"#" üçüncü dinleyişte açılıyor, sabredin.',
                    ])
            t.replaceAll('#', rec.title)
        ]));
    s.last['son_kazanc'] = gain;
    s.last.remove('ezeli_sira');
    if (rec.position == 1) {
      _snap('bir', 'İlk 1 numara: "${rec.title}"', 'sahne', band: true);
    }
    if (s.foe != null && s.songs.length.isEven) _foeRelease(rec);
    _clamp();
    return rec;
  }

  /// Yıl sonu gecesi: bu yılın şarkılarına göre ödüller.
  List<String> awardNight() {
    final year = s.turn ~/ turnsPerYear;
    final mine = s.songs.where((x) => x.turn > s.turn - turnsPerYear).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    final best = mine.isEmpty ? 50 : mine.map((x) => x.position).reduce(min);
    final solo = s.path == SoloPath.solo;
    final won = [
      if (year == 1 && best <= 25) 'Yılın Çıkışı',
      if (best == 1) 'Yılın Şarkısı',
      if (mine.length >= 2 &&
          mine.take(3).fold(0, (a, x) => a + x.position) /
                  min(3, mine.length) <=
              7)
        solo ? 'Yılın Sanatçısı' : 'Yılın Grubu',
      if (relationOf(s, 'hayran') >= 85) 'Hayranların Seçimi',
      if (s.albums.any((a) => a.turn > s.turn - turnsPerYear && a.score >= 78))
        'Yılın Albümü',
      if (mine.any((x) => x.share >= 38 && !x.solo && x.position <= 10))
        'Yılın Söz Yazarı',
    ];
    s
      ..awards = [...s.awards, for (final w in won) '$year. yıl: $w']
      ..mood += won.isEmpty ? -4 : 16
      ..fans += won.length * (1500 + s.fans ~/ 25)
      ..lastPlace = 'sahne';
    if (won.isNotEmpty) {
      _snap('odul$year', won.first, 'sahne', band: true, room: 'sahne_tv');
    }
    s.pending.remove('odul');
    _clamp();
    return won;
  }

  // ── Sözleşme ──

  /// 0 imzala, 1 pazarlık et, 2 ayrıl ve solo devam et, 3 sahneyi bırak.
  String signContract(int i) {
    s.pending.remove('sozlesme');
    s.contractEnd = lastTurn;
    switch (i) {
      case 0:
        s.salary += 1;
        s.mood += 6;
        return 'İmzaladın. Kalem hâlâ sıcakken yeni takvim masaya geldi.';
      case 1:
        final ok = _rng.nextDouble() <
            .2 + relationOf(s, 'menajer') / 200 + min(.4, s.fans / 300000);
        s.salary += ok ? 3 : 1;
        _addRel('menajer', ok ? -2 : -12);
        _clamp();
        return ok
            ? 'Uzun bir sessizlik. Sonra rakamın üstünü çizip yenisini yazdılar.'
            : 'Rakam değişmedi, bakışlar değişti. Eski teklifle imzaladın.';
      case 2:
        _applyFlag('solo');
        s.money += 8000;
        _eventRel('all', -12);
        return 'Kapıdan tek başına çıktın. Dışarıda bir kamera, bir de taksi bekliyordu.';
      default:
        _finish(careerEnding());
        return '';
    }
  }

  Ending careerEnding() {
    final ones = s.songs.where((x) => x.position == 1).length;
    if (star == 5 && s.awards.length >= 12 && ones >= 3) return Ending.efsane;
    if (s.path == SoloPath.solo && s.fans >= 80000) return Ending.solist;
    if (s.song >= 140) return Ending.yapimci;
    if (s.path != SoloPath.solo &&
        s.turn >= lastTurn - 24 &&
        harmonyOf(s) >= 45) {
      return Ending.grupca;
    }
    return Ending.sakin;
  }
}

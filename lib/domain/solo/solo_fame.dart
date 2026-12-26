part of 'solo_game.dart';

// Yıldız seviyesi, menajerin son sözü, transfer teklifleri, linç ve araçlar.

const List<String> kStarNames = [
  'Yeni yüz', 'Tanınan isim', 'Yıldız', 'Süperstar', 'İkon' //
];
const List<int> kStarFans = [0, 15000, 75000, 280000, 1000000];

/// Seviye başına aylık ekip ve yaşam gideri.
const List<int> kStarCost = [0, 400, 1800, 6000, 15000];

/// Seviye başına gelir vergisi (%).
const List<int> kStarTax = [0, 8, 14, 20, 25];

/// Sokakta neyle gidersin?
enum Ride {
  yuru('Yürüyüş', 'Bedava ve sağlıklı', 0, 0),
  motor('Pembe motor', 'Trafikte bekleme. Yaşam tarzı +12', 18000, 12),
  araba('Pembe araba', 'Üstü açık. Yaşam tarzı +25', 45000, 25),
  minibus('Şoförlü minibüs', 'Süperstar olunca ajans gönderir', 0, 0);

  const Ride(this.label, this.text, this.price, this.lux);
  final String label, text;
  final int price, lux;
}

/// Masadaki teklif: tür, teklif eden, imza parası, varsa ajans.
class CareerOffer {
  final String kind, from; // kind: solo, grup, davet
  final int bonus;
  const CareerOffer(this.kind, this.from, this.bonus);
}

const _scouts = [
  (
    'Nilgün Taşkın',
    'Tek başına parlayanları severim. Masam küçük, kapım ağır.'
  ),
  ('Cem Aral', 'Üç yıldız çıkardım. Dördüncünün adını şimdiden kapıya yazdım.'),
  ('Zeynep Kor', 'Sana ne yapacağını söylemem. Yalnızca önünü açarım.'),
];

class FameResult {
  final String title, text, effects;
  final bool good;
  const FameResult(this.title, this.text, this.effects, {this.good = true});
}

extension SoloFame on SoloGame {
  // ── Yıldız seviyesi ──

  int _starAt(int fans) => kStarFans.lastIndexWhere((f) => fans >= f) + 1;

  /// 1..5; bir kez kazanılan seviye geri alınmaz.
  int get star => s.last['yildiz'] ?? _starAt(s.fans);
  String get starName => kStarNames[star - 1];
  double get _starPay => 1 + .12 * (star - 1);

  void _checkStar() {
    final old = s.last['yildiz'];
    final now = _starAt(s.fans);
    if (old == null) {
      s.last['yildiz'] = now; // eski kayıt: tören yapılmaz
    } else if (now > old) {
      s.last['yildiz'] = now;
      s.pending.add('yildiz');
    }
  }

  void starSeen() {
    s.pending.remove('yildiz');
    s.mood += 10;
    _clamp();
  }

  // ── Son söz kimde? ──

  /// Yalnızca solo kariyerde patron sensin.
  bool get boss => s.path == SoloPath.solo;

  /// Menajerin fikrini kabul etme olasılığı.
  double get trust => (.2 +
          relationOf(s, 'menajer') / 130 +
          star * .04 +
          (persona == Persona.sadik
              ? .08
              : persona == Persona.asi
                  ? -.08
                  : 0))
      .clamp(.1, .95);

  // Aynı dönemde aynı soru aynı cevabı alır; tekrar sormak işe yaramaz.
  bool _managerSays(String what) =>
      boss ||
      Random(s.turn * 97 +
                  s.portrait * 31 +
                  what.codeUnits.fold(0, (a, b) => a * 7 + b & 0xffff))
              .nextDouble() <
          trust;

  /// Gruptayken istediğin tarz reddedilirse standart albüm çıkar.
  AlbumConcept decideConcept(AlbumConcept c) =>
      c == AlbumConcept.standart || _managerSays('tarz${c.name}')
          ? c
          : AlbumConcept.standart;

  /// Grupta kampanya parasını ajans öder ama kararı da o verir.
  ({bool ok, String text}) propose(Campaign c) {
    final why = campaignBlocked(c);
    if (why != null) return (ok: false, text: why);
    s.last['pr:${c.key}'] = s.turn;
    if (_managerSays('pr${c.key}')) {
      return (ok: true, text: '${c.name}: ${_applyFx(c.fx)}');
    }
    _addRel('menajer', -2);
    return (
      ok: false,
      text:
          'Menajer takvimi kapattı: "Şimdi sırası değil." Bir süre sonra yine sor.'
    );
  }

  // Menajer arada kendi seçtiği kampanyayı yapar: en zayıf yere.
  void _managerCampaign(List<String> notes) {
    if (boss || s.turn % 12 != 6) return;
    final c = s.image < 45
        ? kCampaigns[2]
        : relationOf(s, 'basin') <= relationOf(s, 'hayran')
            ? kCampaigns[0]
            : kCampaigns[1];
    notes.add('Menajer ayarladı: ${c.name} (${_applyFx(c.fx)}).');
  }

  /// Nakaratı grup oylar. Kabul edilen nakaratın sırasını döndürür.
  double hookOdds(SongTheme t) {
    if (boss) return 1;
    final like = s.mates.fold(0, (a, p) => a + taste(p.name, t));
    return (.4 + harmonyOf(s) / 180 + like * .1).clamp(.1, .95);
  }

  // ── Beş yakın ──

  static const int closeMax = 5;
  static const offices = {'menajer', 'hayran', 'basin', 'antrenor'};

  /// Düzenli ilgi isteyenler. Boş yer kendiliğinden dolar.
  List<String> closeKeys() {
    final all = {
      for (final b in bonds())
        if (!offices.contains(b.key)) b.key: b.value
    };
    final lover = s.partner == null ? null : keyOf(s, s.partner!);
    final out = <String>[
      if (all.containsKey('anne')) 'anne',
      if (all.containsKey(lover)) lover!,
    ];
    for (final k in s.close) {
      if (all.containsKey(k) && !out.contains(k) && out.length < closeMax) {
        out.add(k);
      }
    }
    final rest = all.keys
        .where((k) => !out.contains(k) && (k != 'rival' || _inGroup(s.rival)))
        .toList()
      ..sort((a, b) => all[b]!.compareTo(all[a]!));
    return [...out, ...rest.take(closeMax - out.length)];
  }

  /// [key] yakınına girer; en uzak kalan yakının yeri boşalır.
  String bringClose(String key) {
    final now = closeKeys();
    if (now.contains(key)) return 'Zaten yakınında.';
    var gone = '';
    if (now.length >= closeMax) {
      final fixed = {'anne', if (s.partner != null) keyOf(s, s.partner!)};
      final can = now.where((k) => !fixed.contains(k)).toList()
        ..sort((a, b) => relationOf(s, a).compareTo(relationOf(s, b)));
      gone = can.first;
      now.remove(gone);
    }
    s.close = [...now, key];
    s.last['g:$key'] = s.week;
    return gone.isEmpty
        ? '${relLabel(key)} artık yakınında.'
        : '${relLabel(key)} artık yakınında, ${relLabel(gone)} biraz uzaklaştı.';
  }

  // ── Araçlar ──

  bool owns(Ride r) => switch (r) {
        Ride.yuru => true,
        Ride.minibus => career && star >= 4,
        _ => s.flags.contains('al:${r.name}'),
      };

  Ride get ride {
    final r = Ride.values.where((r) => r.name == s.ride).firstOrNull;
    if (r != null && owns(r)) return r;
    return Ride.values.lastWhere(owns);
  }

  String? rideBlocked(Ride r) => owns(r)
      ? (ride == r ? 'Şu an bununla geziyorsun.' : null)
      : r == Ride.minibus
          ? 'Yıldız seviyen 4 olunca gelir.'
          : s.money < r.price
              ? 'Paran yetmiyor.'
              : null;

  /// Aracı seçer, yoksa satın alır. Yeni alındıysa true döner.
  bool takeRide(Ride r) {
    if (rideBlocked(r) != null) return false;
    final fresh = !owns(r);
    if (fresh) {
      s
        ..money -= r.price
        ..lux += r.lux
        ..mood += 12
        ..flags.add('al:${r.name}');
      _snap('yol_${r.name}', '${r.label} artık benim', 'ev');
    }
    s.ride = r.name;
    _clamp();
    return fresh;
  }

  // ── Teklifler ──

  CareerOffer? get offer {
    final p = s.offer?.split('|');
    return p == null ? null : CareerOffer(p[0], p[1], int.parse(p[2]));
  }

  String scoutLine(String name) =>
      _scouts.where((x) => x.$1 == name).firstOrNull?.$2 ??
      'Seni uzun zamandır izliyoruz. Yerin hazır.';

  void _putOffer(String kind, String from, int bonus) {
    s
      ..offer = '$kind|$from|${bonus ~/ 500 * 500}'
      ..pending.add('transfer');
    s.last['transfer'] = s.week;
  }

  // Yeteneğin ya da ünün duyulduysa kapı kendiliğinden çalar.
  void _maybeOffer() {
    if (s.event != null || s.pending.isNotEmpty) return;
    final wait = s.week - (s.last['transfer'] ?? -99);
    final top = s.skills[s.best]!;
    if (s.phase == SoloPhase.hazirlik) {
      if (s.week < 14 || wait < 10 || s.fans < 8000 && top < 74) return;
      final open = kAgencies
          .where((a) =>
              skillFor(a) >= a.bar + 3 && s.week >= (s.cooldown[a.key] ?? 0))
          .toList();
      if (open.isEmpty || _rng.nextDouble() > .3) return;
      return _putOffer('davet', open[_rng.nextInt(open.length)].name, 1000);
    }
    if (trainee) {
      if (wait < 6 || s.traineeWeek < 5 || s.evaluationDue) return;
      final rank = standing().indexWhere((x) => x.me) + 1;
      if (rank > 2 ||
          top < 86 && (rank > 1 || s.fans < 12000) ||
          _rng.nextDouble() > .22) {
        return;
      }
      if (_rng.nextBool()) return _putOffer('solo', _scout, 6000);
      return _putOffer('grup', _otherGroup, 5000);
    }
    if (!career || s.turn < 10 || wait < 16) return;
    if (_rng.nextDouble() > (persona == Persona.hirsli ? .26 : .16)) return;
    final gift = 6000 + star * 7000;
    if (top >= 82 && star >= 2 && _rng.nextBool()) {
      _putOffer('grup', _otherGroup, gift);
    } else if (star >= 3 || star == 2 && top >= 75) {
      _putOffer('solo', _scout, gift);
    }
  }

  String get _scout => _scouts[_rng.nextInt(_scouts.length)].$1;
  String get _otherGroup {
    final l = [
      for (final a in kAgencies)
        if (a.key != s.agency && a.name != s.group) a.name
    ];
    return l[_rng.nextInt(l.length)];
  }

  /// 0 kabul, 1 kendi menajerine koz olarak göster, 2 reddet.
  FameResult answerOffer(int i) {
    final o = offer!;
    s
      ..offer = null
      ..pending.remove('transfer');
    _trait(i == 0
        ? Persona.hirsli
        : i == 1
            ? Persona.asi
            : Persona.sadik);
    if (i == 2 || i == 1 && !career) {
      _addRel(trainee ? 'antrenor' : 'menajer', 5);
      if (career && !boss) _eventRel('all', 4);
      s.mood += 2;
      _clamp();
      return FameResult(
          'Kapı kapandı',
          career && !boss
              ? 'Kartviziti ikiye katlayıp cebine koydun. Ertesi gün bütün grup biliyordu ve kimse söylemeden sana kahve getirdi.'
              : 'Teşekkür ettin ve kendi yoluna döndün. ${o.from} "Fikrin değişirse" diye bir not bıraktı.',
          '');
    }
    if (i == 1) {
      final ok = _rng.nextDouble() < trust;
      if (ok) s.salary += 1;
      s.money += ok ? o.bonus ~/ 4 : 0;
      _addRel('menajer', ok ? -4 : -12);
      return ok
          ? FameResult(
              'Koz işe yaradı',
              'Menajer teklifi iki kez okudu, sonra çekmeceden yeni bir kâğıt çıkardı.',
              'Maaşın arttı · Para +${o.bonus ~/ 4}')
          : const FameResult(
              'Blöf tutmadı',
              'Menajer kapıyı gösterdi: "Gideceksen git." Gitmedin ama ikiniz de unutmadınız.',
              'Menajer −12',
              good: false);
    }
    return switch (o.kind) {
      'davet' => _joinAgency(o),
      'grup' => _joinGroup(o),
      _ => _goSolo(o),
    };
  }

  FameResult _joinAgency(CareerOffer o) {
    s.money += o.bonus;
    _enter(kAgencies.firstWhere((a) => a.name == o.from));
    _clamp();
    return FameResult(
        'Kapı içeriden açıldı',
        '${o.from} seni seçmeye çağırmadı, doğrudan aldı. Yatakhanede herkes fısıldıyor: "Davetli gelen bu mu?"',
        'Stajyer oldun · Para +${o.bonus}');
  }

  FameResult _goSolo(CareerOffer o) {
    final early = trainee, already = boss && career;
    if (early) {
      _earlyDebut();
      s
        ..group = 'Yıldızaltı'
        ..event = null;
    }
    s
      ..path = SoloPath.solo
      ..money += o.bonus
      ..draft = null
      ..concept = s.best
      ..salary += already || early ? 1 : 2
      ..fans += 1500 + s.fans ~/ 40;
    s.last['yol'] = s.turn;
    s.rel['menajer'] = 55;
    if (!already) {
      _eventRel('all', early ? -8 : -20);
      _addRel('hayran', early ? 0 : -6);
      _post('hater', 'Grubu ilk fırsatta sattı. Şaşıran var mı?');
      _post('basin', '{name} artık ${o.from} ile. İlk solo şarkı yolda.');
    }
    _clamp();
    return FameResult(
        already ? 'Yeni menajerin' : 'Tek kişilik kapı',
        already
            ? '${o.from} eski dosyaları kapattı, yeni bir defter açtı. İlk sayfada tek kelime var: "Büyük."'
            : early
                ? 'Debüt gecesini beklemedin. ${o.from} ile imzaladığın gün, diğer adaylar provada senin yerini boş bıraktı.'
                : '${o.from} kalemi uzattı. Grup sohbetinden çıkmadın ama kimse de yazmadı.',
        'Artık kararlar sende · Para +${o.bonus}');
  }

  // Değerlendirmeyi beklemeden sahneye.
  void _earlyDebut() {
    final live = s.peers.where((p) => !p.out).toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    for (final p in live.skip(4)) {
      p.out = true;
    }
    s.evaluationDue = false;
    _debut(2);
  }

  FameResult _joinGroup(CareerOffer o) {
    final early = trainee;
    final old = early ? 'Yarışma' : s.group;
    if (early) _earlyDebut();
    final ex = [...s.mates];
    final a = kAgencies.firstWhere((a) => a.name == o.from);
    final names = SoloGame._names
        .where((n) =>
            n != s.name &&
            n != s.friend &&
            n != s.rival &&
            !s.cast.any((p) => p.name == n) &&
            !ex.any((p) => p.name == n))
        .toList()
      ..shuffle(_rng);
    final used = {
      s.portrait, s.friendPortrait, s.rivalPortrait, //
      for (final p in s.cast) p.face,
      for (final p in ex) p.portrait
    };
    final faces = [
      for (var f = 1; f <= 60; f++)
        if (!used.contains(f)) f
    ]..shuffle(_rng);
    s
      ..mates = [
        for (var i = 0; i < 4; i++)
          Peer(names[i], faces[i], min(90, 66 + s.turn * .12 + _rng.nextInt(9)))
      ]
      ..group = o.from
      ..agency = a.key
      ..path = SoloPath.grup
      ..event = null
      ..draft = null
      ..who = null
      ..who2 = null
      ..money += o.bonus
      ..salary += early ? 0 : 1
      ..fans -= early ? 0 : s.fans ~/ 14;
    // Yeni yüzlere sıfırdan başlanır.
    for (final p in s.mates) {
      s.rel['p:${p.name}'] = 32;
      s.last['g:p:${p.name}'] = s.week;
    }
    s.close = [];
    s.rel['menajer'] = 45;
    if (!early) {
      // Eski grubun şarkıları ve kayıtları eski grupta kalır.
      s
        ..vault = s.vault.where((x) => x.solo).toList()
        ..flags.remove('eski_grup:$old')
        ..flags.add('eski_grup:$old');
      s.last['yeni_grup'] = s.turn;
      s.last['parca_n'] = _bandSongs;
      s.last.remove('ek');
      _addRel('hayran', -14);
      s.image -= 5;
      s.flags.add('transfer_oldu');
      _post('hater', '$old için söylediğin şarkıları artık dinleyemiyorum.');
    }
    _post('basin', 'Transfer bombası: {name} artık ${o.from} üyesi.');
    _clamp();
    return FameResult(
        '${o.from} üyesisin',
        early
            ? 'Valizini bile açmadan yeni bir kapıdan girdin. Dört yabancı yüz seni süzdü, biri yer açtı.'
            : 'Yeni prova odası, yeni dört yüz. Duvarda hâlâ senden önceki üyenin adı var. $old hesabı seni takipten çıkardı.',
        'Para +${o.bonus}${early ? '' : ' · Arşivdeki grup kayıtları eski grupta kaldı · Hayranlar −14 · İmaj −5'}');
  }

  // ── Linç ──

  /// Süren linçin kalan dönemi.
  int get backlashLeft =>
      s.last['linc'] == null ? 0 : max(0, 4 - (s.turn - s.last['linc']!));

  void _backlash(List<String> notes) {
    if (backlashLeft == 0) return;
    final lost = s.fans ~/ 60;
    s
      ..fans -= lost
      ..mood -= 3
      ..image -= 1;
    _post(
        'hater',
        _pick(const [
          '{group} etiketi üçüncü gündür gündemde. Bir özür bu kadar zor mu?',
          '{group} konserine bilet almıştım, iade ettim.',
          'Beşi de aynı. {group} dönemi bitti.',
          '{group} susuyor, biz not alıyoruz.',
        ]));
    notes.add('Linç sürüyor: takipçi −$lost.');
  }

  // Kötü geçen ya da şanssız bir konserden sonra kıvılcım.
  void _spark(double perf) {
    if (boss || _rng.nextDouble() > (perf < .45 ? .45 : .14)) return;
    s.last['kivilcim'] = s.turn;
  }

  // ── Albüme kayıt ──

  static const int vaultMax = 8, vaultEnergy = 14;

  String? vaultBlocked() {
    if (s.vault.where((x) => x.solo == boss).length >= vaultMax) {
      return 'Arşiv dolu. Önce albümü çıkar.';
    }
    if (s.slots < 1) return 'Bu dönem doldu. Önce ilerle.';
    return s.energy < vaultEnergy ? 'Stüdyo için fazla yorgunsun.' : null;
  }

  /// Kaydı arşive koyar. Şarkı albüme kadar listeye çıkmaz.
  SongRecord recordVault(SongDraft d, double p) {
    final v = p < 0 ? (s.skills[skillOfDraft(d)]! / 130).clamp(.1, .65) : p;
    d.take = v.toDouble();
    if (!boss) {
      _dealUsual(d);
    }
    final pos = _chartPos(_quality(v.toDouble(), d), 12);
    final x = SongRecord(d.title, pos, s.turn, boss ? 45 : 22,
        solo: boss,
        theme: d.theme,
        drift: styleOf(d.style).drift + 1,
        lines: d.lines);
    s
      ..vault = [...s.vault, x]
      ..slots -= 1
      ..energy -= vaultEnergy
      ..song += 2
      ..lastPlace = 'studyo';
    if (p >= .6) _learn(skillOfDraft(d), 2);
    _clamp();
    return x;
  }

  bool leaked(SongRecord x) => s.flags.contains('sizdi:${x.title}');

  /// Arşivdeki kaydın kabaca değeri.
  String vaultGrade(SongRecord x) => x.position <= 8
      ? 'Hit kokuyor'
      : x.position <= 20
          ? 'Güçlü'
          : x.position <= 34
              ? 'Fena değil'
              : 'Zayıf';

  // Arşivden bazen bir kayıt internete düşer.
  bool _maybeLeak() {
    final can = s.vault.where((x) => !leaked(x)).toList();
    if (can.isEmpty ||
        s.turn - (s.last['kayit_sizinti'] ?? -99) < 20 ||
        _rng.nextDouble() > .04) {
      return false;
    }
    s
      ..demo = can[_rng.nextInt(can.length)].title
      ..event = 'kayit_sizinti';
    s.last['kayit_sizinti'] = s.turn;
    return true;
  }

  // Sızan şarkıyı hemen tekli olarak çıkar.
  void _rushLeak() {
    final i = s.vault.indexWhere((x) => x.title == s.demo);
    if (i < 0) return;
    s
      ..songs = [...s.songs, s.vault[i].at(s.turn)]
      ..vault = [...s.vault]
      ..vault.removeAt(i);
  }
}

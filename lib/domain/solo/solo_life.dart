part of 'solo_game.dart';

// Çevre, aşk, iş anlaşmaları ve başarımlar.

class Brand {
  final String name, text;
  final int fans, image, pay; // aylık ücret
  const Brand(this.name, this.text, this.fans, this.image, this.pay);
}

const List<Brand> kBrands = [
  Brand('Zıpır Soda', 'Turuncu, köpüklü ve biraz gürültülü', 4000, 20, 900),
  Brand('Pofuduk Mont', 'Kışın bile parlak görün', 9000, 30, 1300),
  Brand('Parıl Şampuan', 'Saçını ağır çekimde savurman istenecek', 20000, 45,
      2200),
  Brand('Adım Spor', 'Dans eden ayakkabılar', 40000, 40, 3000),
  Brand('Gece Kahvesi', 'Sabaha kadar uyanık bir marka', 70000, 35, 3800),
  Brand('Neonet Telefon', 'Kamerası seni senden iyi görüyor', 120000, 55, 5500),
  Brand('Yıldız Takı', 'Kasada tek bir kolye var', 220000, 65, 8500),
];

class SoloCoach {
  final Skill skill;
  final String name, text;
  const SoloCoach(this.skill, this.name, this.text);
  static const int wage = 900;
}

const List<SoloCoach> kCoaches = [
  SoloCoach(Skill.vokal, 'Vokal koçu Nermin', 'Nefesini saat gibi kurar'),
  SoloCoach(
      Skill.dans, 'Dans koçu Vedat', 'Sekize kadar sayar, sonra yine sayar'),
  SoloCoach(Skill.rap, 'Söz koçu Tekin', 'Kafiyeyi cebinden çıkarır'),
];

/// Yalnız solo kariyerde: sahnede arkanı dolduran dansçılar.
const String kCrew = 'ekip';
const int kCrewWage = 3000;

class Campaign {
  final String key, name, text;
  final int price;
  final Fx fx;
  const Campaign(this.key, this.name, this.text, this.price, this.fx);
}

const List<Campaign> kCampaigns = [
  Campaign('kahvalti', 'Basın kahvaltısı', 'Basın +12', 1500,
      Fx(rel: {'basin': 12})),
  Campaign('kulup', 'Hayran kulübü gecesi', 'Hayranlar +10', 2500,
      Fx(fans: 300, rel: {'hayran': 10})),
  Campaign('danisman', 'İmaj danışmanı', 'İmaj +14', 4500, Fx(image: 14)),
];

class Badge {
  final String key, name, text;
  final bool Function(SoloState) done;
  const Badge(this.key, this.name, this.text, this.done);
}

final List<Badge> kBadges = [
  Badge('turne', 'Yollar bizim', 'Bir turneyi tamamla',
      (s) => s.last.containsKey('turne')),
  Badge('ezeli', 'Son söz', 'Ezeli rakibini 5 kez geç',
      (s) => (s.foe?.mine ?? 0) >= 5),
  Badge('ilk', 'İlk adım', 'Bir şarkı çıkar', (s) => s.songs.isNotEmpty),
  Badge('on', 'Kalabalık', '10.000 takipçi', (s) => s.fans >= 10000),
  Badge('yuz', 'Yüz bin', '100.000 takipçi', (s) => s.fans >= 100000),
  Badge('yarim', 'Yarım milyon', '500.000 takipçi', (s) => s.fans >= 500000),
  Badge('ilk10', 'İlk 10', 'Bir şarkın ilk 10\'a girsin',
      (s) => s.songs.any((x) => x.position <= 10)),
  Badge('bir', 'Zirve', 'Bir numara ol',
      (s) => s.songs.any((x) => x.position == 1)),
  Badge('album', 'Plak kokusu', 'Bir albüm çıkar', (s) => s.albums.isNotEmpty),
  Badge('altin', 'Altın plak', '50.000 albüm sat',
      (s) => s.albums.any((a) => a.sales >= 50000)),
  Badge('konser', 'Kulis kapısı', 'Bir konser ver',
      (s) => s.last.containsKey('konser')),
  Badge('bes', 'Yollarda', '5 konser ver',
      (s) => (s.last['konser_sayisi'] ?? 0) >= 5),
  Badge('ask', 'Kalp çalan', 'Bir sevgilin olsun', (s) => s.love >= 2),
  Badge('nisan', 'Yüzük', 'Nişanlan', (s) => s.love >= 3),
  Badge(
      'cevre', 'Davet listesi', '5 ünlüyle tanış', (s) => s.circle.length >= 5),
  Badge('klip', 'Kırmızı kayıt ışığı', 'Bir klibin 1 milyon izlensin',
      (s) => s.clips.any((c) => c.views >= 1000000)),
  Badge(
      'kulup', 'Kalabalığın adı', 'Hayran kulübünü kur', (s) => s.club != null),
  Badge('mezun', 'Kep havada', 'Okulu bitir', (s) => s.flags.contains('mezun')),
  Badge('evli', 'Evet', 'Evlen', (s) => s.love == 4),
  Badge('dolap', 'Dolap kapanmıyor', '8 kıyafetin olsun',
      (s) => s.owned.length >= 8),
  Badge('ozgur', 'Pencereyi açan', 'Sağlıksız bir ilişkiden çık',
      (s) => s.last.containsKey('toksik_cikis')),
  Badge('uyum', 'Tek yürek', 'Grup uyumu 80 olsun',
      (s) => s.phase == SoloPhase.kariyer && harmonyOf(s) >= 80),
  Badge('odul', 'Raf doluyor', '5 ödül kazan', (s) => s.awards.length >= 5),
  Badge('ev', 'Yıldızlara komşu', 'Çatı katına taşın', (s) => s.home >= 4),
];

extension SoloLife on SoloGame {
  // ── Görüşme takibi ──

  void _met(String key) => s.last['g:$key'] = s.week;
  void _metAll() {
    for (final p in s.mates) {
      _met(keyOf(s, p.name));
    }
  }

  /// Kaç haftadır görüşmediniz?
  int gapOf(String key) => s.week - (s.last['g:$key'] ?? s.week);

  // Yalnız beş yakının düzenli ilgi ister; ötekiler olaylarla değişir.
  void _fadeRelations() {
    s.close = closeKeys();
    for (final key in s.close) {
      s.last.putIfAbsent('g:$key', () => s.week - 1);
      final gap = gapOf(key), v = relationOf(s, key);
      final int loss;
      if (s.partner != null && key == keyOf(s, s.partner!) && s.love > 0) {
        loss = gap <= 1
            ? 2
            : gap == 2
                ? 5
                : 8;
      } else if (key == 'anne') {
        loss = gap >= 4 && v > 30 ? 2 : 0;
      } else if (!career) {
        loss = v > 30 && gap >= 2 && _rng.nextBool() ? 1 : 0;
      } else {
        loss = gap >= 5
            ? 3
            : gap >= 2
                ? 2
                : 0;
      }
      if (loss > 0 && v > 5) _addRel(key, -loss - hard ~/ 2);
    }
  }

  // ── Çevre ──

  /// Ünlü çevresi genişleyince eski arkadaşların sana ulaşması zorlaşır.
  bool get walled =>
      career &&
      !s.flags.contains('kapi_acik') &&
      s.fans >= 40000 &&
      s.circle.where((n) => relationOf(s, 'c:$n') >= 30).length >= 3;

  bool behindWall(Bond b) => b.key == 'friend' && walled && !_inGroup(s.friend);
  bool _inGroup(String n) => s.mates.any((p) => p.name == n);

  int meetSlots(Bond b) => behindWall(b) ? 2 : 1;

  /// Yeni biri yazar: önce tanışma, bazen de bir akşam yemeği daveti.
  void _maybeContact() {
    if (s.pending.isNotEmpty || s.event != null) return;
    final met = s.circle.toSet();
    final near = kContacts.where((c) => s.fans >= c.fans).toList();
    final crush = near
        .where((c) => c.romantic && !s.flags.contains('hayir:${c.name}'))
        .toList();
    if (s.love == 0 &&
        career &&
        s.turn >= 6 &&
        s.turn - (s.last['teklif'] ?? -99) >= 9 &&
        crush.isNotEmpty &&
        _rng.nextDouble() < .28) {
      s
        ..star = crush[_rng.nextInt(crush.length)].name
        ..pending.add('teklif');
      s.last['teklif'] = s.turn;
      return;
    }
    final fresh = near
        .where(
            (c) => !met.contains(c.name) && !s.flags.contains('uzak:${c.name}'))
        .toList();
    if (fresh.isNotEmpty && _rng.nextDouble() < .24) {
      s
        ..star = fresh.first.name
        ..pending.add('yeni_kisi');
    }
  }

  void _befriend(String n, int rel) {
    if (!s.circle.contains(n)) s.circle = [...s.circle, n];
    s.rel['c:$n'] = max(rel, s.rel['c:$n'] ?? 0);
    _met('c:$n');
  }

  String meetContact(bool yes) {
    s.pending.remove('yeni_kisi');
    final n = s.star!;
    if (!yes) {
      s.flags.add('uzak:$n');
      return 'Kibarca kısa kestin. Mesaj "görüldü" olarak kaldı.';
    }
    _befriend(n, 34);
    return '$n artık çevrende. İlişkiler ekranından görüşebilir, ortak video çekebilirsin.';
  }

  /// Yemek daveti: kabul edersen flört başlar.
  String answerCrush(bool yes) {
    s.pending.remove('teklif');
    final n = s.star!;
    if (!yes) {
      s.flags.add('hayir:$n');
      _befriend(n, 22);
      return '"Anlıyorum" yazdı, sonra bir kalp koydu ve sildi. Arkadaş kaldınız.';
    }
    _befriend(n, 38);
    s
      ..love = 1
      ..partner = n
      ..mood += 14
      ..energy -= 6;
    _goOut();
    s.last['ask'] = s.turn;
    _clamp();
    return 'Garson masayı üç kez topladı, siz fark etmediniz. Artık onunla görüşüyorsun; ilgilenmezsen ilişkiniz hızla soğur.';
  }

  void _breakUp() {
    final n = s.partner;
    if (n != null) {
      final toxic = s.flags.contains('toksik:$n');
      s.rel[keyOf(s, n)] = toxic ? 5 : max(20, relationOf(s, keyOf(s, n)) ~/ 2);
      s
        ..ex = n
        ..last['ayrilik'] = s.turn;
      if (toxic) s.last['toksik_cikis'] = s.turn;
      s.flags.add('hayir:$n');
    }
    s
      ..love = 0
      ..partner = null
      ..flags.remove('gizli_evli')
      ..flags.remove('ask_acik');
    s.pending.remove('dugun');
    s.last['teklif'] = s.turn;
  }

  String? collabBlocked(Bond b) {
    if (contactOf(b.name) == null) return 'Yalnızca ünlülerle.';
    if (s.event != null || s.pending.isNotEmpty) return 'Önce bekleyen karar.';
    if (s.slots < 1) return 'Bu hafta doldu.';
    if (s.energy < 12) return 'Bunun için fazla yorgunsun.';
    if (b.value < 30) return 'Önce biraz daha yakınlaşın.';
    return s.turn - (s.last['video:${b.name}'] ?? -9) < 4
        ? 'Yeni video için biraz bekleyin.'
        : null;
  }

  String collab(Bond b) {
    final why = collabBlocked(b);
    if (why != null) return why;
    final c = contactOf(b.name)!;
    final gain = ((400 + c.fans * .03) * (.5 + b.value / 100)).round();
    s
      ..slots -= 1
      ..energy -= 12
      ..fans += gain;
    _goOut();
    s.last['video:${b.name}'] = s.turn;
    _met(b.key);
    _addRel(b.key, 5);
    _post('unlu',
        '{name} ile çektiğimiz video yayında. Sonunu beklemeyin, şaka yaptık, bekleyin.',
        name: c.name, portrait: c.portrait);
    _clamp();
    return '${b.name} ile ortak video: Takipçi +$gain · ilişki +5';
  }

  // ── İş ──

  List<Brand> get offers => [
        for (final b in kBrands)
          if (s.fans >= b.fans && !s.deals.any((d) => d.brand == b.name)) b
      ].reversed.take(3).toList();

  int payOf(Brand b) =>
      (b.pay *
              (.7 + s.image / 160 + min(80, s.lux) / 250) *
              _starPay *
              (kBrandStyle[b.name] == myTag ? 1.15 : 1) /
              50)
          .round() *
      50;

  String? dealBlocked(Brand b) => s.deals.length >= 2
      ? 'Aynı anda iki marka taşıyabilirsin.'
      : s.image < b.image
          ? 'İmajın ${b.image} olmalı.'
          : null;

  bool sign(Brand b) {
    if (dealBlocked(b) != null) return false;
    s.deals = [...s.deals, Deal(b.name, payOf(b), s.turn + 12)];
    s.mood += 5;
    _post('basin', '${b.name} yeni yüzünü seçti: {name}.');
    _clamp();
    return true;
  }

  void toggleCrew() => s.coaches.remove(kCrew) ? null : s.coaches.add(kCrew);

  void toggleCoach(SoloCoach c) =>
      s.coaches.remove(c.skill.name) ? null : s.coaches.add(c.skill.name);

  String? campaignBlocked(Campaign c) =>
      s.turn - (s.last['pr:${c.key}'] ?? -9) < 4
          ? 'Tekrarı için biraz bekle.'
          : boss && s.money < c.price
              ? 'Paran yetmiyor.'
              : null;

  String campaign(Campaign c) {
    final why = campaignBlocked(c);
    if (why != null) return why;
    s.money -= c.price;
    s.last['pr:${c.key}'] = s.turn;
    return _applyFx(c.fx);
  }

  // Ay sonu hesabı.
  void _monthly(List<String> notes, int rent) {
    final lines = <String>[];
    var sum = 0;
    void add(String n, int v) {
      if (v == 0) return;
      sum += v;
      lines.add('$n|$v');
    }

    add('Maaş', monthlyPay);
    add('Telif', royalties);
    add('Klip izlenmesi', clipIncome);
    for (final d in s.deals) {
      add(d.brand, d.pay);
    }
    if (s.flags.contains('al:marka')) add('Kendi markan', 6000);
    // Yıldız büyüdükçe kazanç da masraf da büyür.
    add('Vergi (%${kStarTax[star - 1]})', -(sum * kStarTax[star - 1] ~/ 100));
    add('Ekip ve yaşam', -kStarCost[star - 1]);
    final crew = boss && s.coaches.contains(kCrew);
    add('Koçlar', -s.coaches.where((c) => c != kCrew).length * coachWage);
    add('Dans ekibi', crew ? -crewWage : 0);
    s.money += sum;
    add('Kira', -rent * 2); // tur başında ödendi
    s.bill = lines;
    notes.add('Ay sonu: ${sum >= 0 ? '+' : '−'}${sum.abs()}₺.');
    final keep = <Deal>[];
    for (final d in s.deals) {
      final b = kBrands.firstWhere((x) => x.name == d.brand);
      if (s.turn >= d.until) {
        notes.add('${d.brand} anlaşman doldu.');
      } else if (s.image < b.image - 12) {
        notes.add('${d.brand} imajın yüzünden anlaşmayı bitirdi.');
        _post('basin', '${d.brand}, {name} ile yollarını ayırdı.');
      } else {
        keep.add(d);
      }
    }
    s.deals = keep;
    if (s.money < -500 && s.coaches.isNotEmpty) {
      s.coaches = {};
      notes.add('Koçların ücretini ödeyemedin, ayrıldılar.');
    }
  }

  void _checkBadges(List<String> notes) {
    for (final b in kBadges) {
      if (s.badges.contains(b.key) || !b.done(s)) continue;
      s.badges.add(b.key);
      s
        ..mood += 4
        ..money += 500;
      notes.add('Başarım: ${b.name} (+500₺).');
    }
  }

  /// Yas: bir süre moral tavana çıkamaz.
  int get griefLeft =>
      s.last['yas'] == null ? 0 : max(0, 8 - (s.turn - s.last['yas']!));
}

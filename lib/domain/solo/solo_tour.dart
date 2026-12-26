part of 'solo_game.dart';

// Turne: rota seç, yolda karar ver, her şehirde sesini harca ya da koru.

typedef NightResult = ({
  String city,
  bool full,
  bool lost,
  int money,
  int fans,
  String text
});

String _num(int v) =>
    '$v'.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.');

extension SoloTour on SoloGame {
  static const _halls = [1000, 2800, 6000, 12000, 20000];

  bool get onRoad => s.pending.contains('turne') && s.tour != null;

  /// Yılda bir, dağarcık yeterliyse.
  bool get _tourDue => s.turn % 24 == 14 && s.songs.length >= 3;

  /// Şirket üç rota getirir; soloda uygun rotaların hepsi açıktır.
  List<TourRoute> routes() {
    final fit = [
      for (final r in kRoutes)
        if (star >= r.from) r
    ];
    if (boss) return fit;
    // En iddialı rota her zaman masadadır.
    final top = fit.removeLast();
    fit.shuffle(Random(s.turn * 71 + s.portrait));
    return [...fit.take(2), top];
  }

  int hallOf(TourRoute r) => (_halls[star - 1] * r.size / 100).round() * 100;

  int _nightPay(TourRoute r, int seats, double perf) =>
      (seats * 110 * r.ticket * (boss ? .022 : .008) * (.7 + perf * .5))
          .round();

  /// Bütün geceler dolarsa eline geçecek para.
  int tourPay(TourRoute r) => _nightPay(r, hallOf(r), .6) * r.cities.length;

  void startTour(TourRoute r) {
    s.tour = Tour(r.key);
    _nextRoad();
  }

  /// Yalnızca solo kariyerde turneye hayır diyebilirsin.
  void skipTour() {
    s.pending.remove('turne');
    s
      ..energy += 25
      ..mood += 4;
    _clamp();
  }

  void _nextRoad() {
    final t = s.tour!;
    final pool = kRoad
        .where((e) => !t.seen.contains(e.key) && (!e.band || _band))
        // Sessiz sabah, sesi gerçekten yorulana gelir.
        .where((e) => e.key != 'ses' || t.voice < 60)
        .toList();
    final e = t.voice < 35 && !t.seen.contains('ses')
        ? roadOf('ses')!
        : pool[_rng.nextInt(pool.length)];
    t
      ..road = e.key
      ..seen.add(e.key);
    if (_band) {
      final m = [...s.mates]..shuffle(_rng);
      s
        ..who = m[0].name
        ..who2 = m[1].name;
    }
  }

  ({String text, String effects})? roadChoice(int i) {
    final t = s.tour, e = roadOf(t?.road);
    if (t == null || e == null || i < 0 || i >= e.choices.length) return null;
    final c = e.choices[i];
    if (c.fx.money < 0 && s.money < -c.fx.money) return null;
    t
      ..road = null
      ..voice = (t.voice + c.voice).clamp(0, 100)
      ..bus = (t.bus + c.bus).clamp(0, 100);
    final out = _applyFx(c.fx);
    String d(String n, int v) => '$n ${v > 0 ? '+' : '−'}${v.abs()}';
    return (
      text: fill(c.outcome),
      effects: [
        if (c.voice != 0) d('Ses', c.voice),
        if (c.bus != 0) d('Yolculuk havası', c.bus),
        if (out.isNotEmpty) out
      ].join(' · ')
    );
  }

  bool get lastNight =>
      s.tour != null &&
      s.tour!.stop == routeOf(s.tour!.route).cities.length - 1;

  /// Salonun dolma ve coşma olasılığı.
  double nightOdds(SingMode m) {
    final t = s.tour!;
    return (.2 -
            hard * .05 +
            t.voice / 330 +
            t.bus / 500 +
            m.gain +
            (relationOf(s, 'hayran') - 50) / 300 -
            (backlashLeft > 0 ? .12 : 0))
        .clamp(.08, .96);
  }

  /// Sesin gece ortasında gitme olasılığı.
  double voiceRisk(SingMode m) {
    final left = s.tour!.voice - m.cost;
    return left >= 25 ? 0 : ((25 - left) / 45).clamp(0.0, .8);
  }

  /// Şehirdeki gece. [p] yalnız son gecede oynanan oyunun sonucudur.
  NightResult playNight(SingMode m, [double p = -1]) {
    final t = s.tour!, r = routeOf(t.route);
    final city = r.cities[t.stop];
    final lost = _rng.nextDouble() < voiceRisk(m);
    final perf = p >= 0 ? p : (s.skills[s.best]! / 130).clamp(.1, .7) * 1.0;
    final full = !lost &&
        _rng.nextDouble() < nightOdds(m) + (p >= 0 ? (p - .5) * .4 : 0);
    final fill = lost
        ? .25
        : full
            ? 1.0
            : .4 + _rng.nextDouble() * .25;
    final seats = (hallOf(r) * fill).round();
    final money = _nightPay(r, seats, perf);
    final fans =
        (sqrt(seats) * (2 + perf * 5) * (full ? 1.3 : .6) * (lost ? .2 : 1))
            .round();
    s
      ..money += money
      ..fans += fans
      ..mood += lost
          ? -14
          : full
              ? 5
              : -3
      ..lastPlace = 'sahne';
    t
      ..voice = lost ? 10 : max(0, t.voice - m.cost - r.strain)
      ..bus = (t.bus + (full ? 4 : -5)).clamp(0, 100)
      ..money += money
      ..fans += fans
      ..full += full ? 1 : 0
      ..stop += 1;
    if (full) s.last['dolu_gece'] = (s.last['dolu_gece'] ?? 0) + 1;
    s.last['konser_sayisi'] = (s.last['konser_sayisi'] ?? 0) + 1;
    if (lost) {
      s.image -= 3;
      _post('hater', '$city konserinde playback bile yetişemedi.');
    }
    _clamp();
    if (t.stop < r.cities.length) _nextRoad();
    return (
      city: city,
      full: full,
      lost: lost,
      money: money,
      fans: fans,
      text: lost
          ? 'İkinci şarkıda sesin gitti. Mikrofonu indirdin, $city birkaç dakika sessizce bekledi, sonra senin yerine söyledi.'
          : full
              ? const [
                  'Kapıda "yer yok" yazıyordu. Bis bitti, kimse gitmedi.',
                  'Balkon sallandı. Teknisyen kaskını taktı.',
                  'Son nakaratta mikrofonu indirdin. Hiçbir şey değişmedi, herkes söylüyordu.',
                ][_rng.nextInt(3)]
              : 'Arka sıralar boştu ama önde bir pankart vardı: "$city sizi bekliyordu."'
    );
  }

  bool get tourOver =>
      s.tour != null && s.tour!.stop >= routeOf(s.tour!.route).cities.length;

  /// Turnenin bilançosu.
  ({String title, String text, String effects, bool good}) endTour() {
    final t = s.tour!, r = routeOf(t.route), n = r.cities.length;
    final good = t.full >= n - 1;
    s
      ..tour = null
      ..slots = 0
      ..energy -= 30
      ..image += good ? 4 : 0;
    s.pending.remove('turne');
    s.last
      ..['turne'] = s.turn
      ..['konser'] = s.turn
      ..['turne_sayisi'] = (s.last['turne_sayisi'] ?? 0) + 1;
    s.flags.add('rota:${r.key}');
    _snap('tur_${r.key}', r.label, 'sahne', band: true);
    if (!boss) {
      _eventRel(
          'all',
          t.bus >= 70
              ? 9
              : t.bus < 35
                  ? -7
                  : 3);
      _addRel('menajer', good ? 6 : 0);
      _metAll();
    }
    _addRel('hayran', good ? 10 : 4);
    if (t.voice < 20) s.energy = min(s.energy, 25);
    _post(
        'basin',
        good
            ? '${r.label} bitti: ${t.full} gece kapalı gişe. {name} "Bir hafta uyuyacağım" dedi.'
            : '${r.label} yorgun bitti. Boş koltuklar konuşuluyor.');
    _clamp();
    return (
      title: good ? 'Efsane turne!' : 'Eve dönüş',
      text: t.bus >= 70
          ? 'Otobüsten kimse inmek istemedi. Şoför kaseti hediye etti.'
          : t.bus < 35
              ? 'Otobüs durunca herkes başka yöne yürüdü.'
              : 'Bavulun içinde beş şehrin tozu, telefonunda bin fotoğraf var.',
      effects:
          '$n gecenin ${t.full} tanesi doldu · Toplam +${_num(t.money)}₺ · Takipçi +${_num(t.fans)}${t.voice < 20 ? ' · Sesin çok yorgun' : ''}',
      good: good,
    );
  }
}

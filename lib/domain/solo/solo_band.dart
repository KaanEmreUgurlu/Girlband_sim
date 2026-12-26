part of 'solo_game.dart';

// Grup düzeni: sabit bölümler, üyelerin yetenekleri, ek bölüm isteği ve
// şirketin getirdiği sahneler.

/// Şirketin (soloda kendinin) kurabileceği bir gece.
class GigKind {
  final String key, label, text;
  final int seats, ticket, from, to; // hangi yıldız seviyelerinde gelir
  final double odds; // dolma olasılığı
  final bool abroad;
  const GigKind(this.key, this.label, this.text, this.seats, this.ticket,
      this.from, this.to, this.odds,
      {this.abroad = false});
}

const List<GigKind> kGigs = [
  GigKind('kulup', 'Kulüp gecesi', 'Alçak tavan, yüksek ses. Herkes çok yakın.',
      500, 90, 1, 2, .85),
  GigKind('meydan', 'Meydan konseri', 'Belediye sahnesi. Yağmur ihtimali var.',
      2000, 40, 1, 2, .7),
  GigKind('okul', 'Üniversite şenliği',
      'Vize haftası bitti, kimse eve gitmek istemiyor.', 4000, 45, 1, 3, .75),
  GigKind(
      'salon',
      'Konser salonu',
      'Koltuklu, iyi sesli, ciddi bir salon. Boş koltuk çok belli olur.',
      3000,
      130,
      2,
      3,
      .65),
  GigKind('marka', 'Marka gecesi',
      'Davetliler tokalaşır, alkış azdır, para peşindir.', 1200, 260, 2, 5, .9),
  GigKind('festival', 'Yaz festivali',
      'Kalabalık hazır ama başkası için gelmiş olabilir.', 15000, 70, 2, 4, .6),
  GigKind('arena', 'Arena', 'On iki bin ışık. Hata da on iki bin kişiye.',
      12000, 180, 3, 5, .42),
  GigKind(
      'avrupa',
      'Avrupa gecesi',
      'Gurbetçiler bilet kuyruğunda. Dil bilmeyenler de var.',
      9000,
      300,
      4,
      5,
      .38,
      abroad: true),
  GigKind(
      'stadyum',
      'Stadyum',
      'Dolarsa yıllarca anlatılır. Dolmazsa da anlatılır.',
      40000,
      240,
      4,
      5,
      .3),
];

const _cities = [
  'İstanbul', 'Ankara', 'İzmir', 'Bursa', 'Antalya', 'Adana', 'Samsun', //
  'Eskişehir', 'Gaziantep', 'Trabzon',
];
const _abroad = ['Londra', 'Berlin', 'Köln', 'Paris', 'Amsterdam', 'Viyana'];

class Gig {
  final GigKind kind;
  final String city;
  const Gig(this.kind, this.city);
  String get title => '${kind.label}, $city';
}

extension SoloBand on SoloGame {
  bool get _band => career && !boss && s.mates.isNotEmpty;

  // ── Kim neyi söyler? ──

  /// Gruptaki sabit bölümün.
  SongPart get myPart {
    final i = s.last['yer'];
    if (i != null) return SongPart.values[i];
    final k = switch (s.role) {
      Ending.vokal => Skill.vokal,
      Ending.dans => Skill.dans,
      Ending.rap => Skill.rap,
      _ => s.best,
    };
    return SongPart.values.firstWhere((p) => p.skill == k);
  }

  /// Üyenin sabit bölümü; dördüncü üye yardımcı vokaldir (null).
  SongPart? partOf(Peer p) {
    final rest = [
      for (final x in SongPart.values)
        if (x != myPart) x
    ];
    final i = s.mates.indexOf(p);
    return i >= 0 && i < rest.length ? rest[i] : null;
  }

  String positionOf(Peer p) => positionName(partOf(p));

  static String positionName(SongPart? p) => switch (p) {
        SongPart.nakarat => 'Ana vokal',
        SongPart.dans => 'Ana dansçı',
        SongPart.rap => 'Ana rapçi',
        SongPart.merkez => 'Merkez',
        null => 'Yardımcı vokal',
      };

  /// Üyenin bir bölümdeki gücü. Kendi yerinde güçlü, ötekilerde değişkendir.
  int mateSkill(Peer p, SongPart x) {
    final own = partOf(p);
    final odd =
        (p.name.codeUnits.fold(0, (a, b) => a * 5 + b) + x.index * 7) % 13;
    final d = own == x
        ? 5
        : own == null && x == SongPart.nakarat
            ? 0
            : -5 - odd;
    return (p.score + d).round().clamp(10, 99);
  }

  int mySkill(SongPart x) => _partSkill(x);

  /// Bölümün sahibi; senin bölümünse null.
  Peer? holderOf(SongPart x) =>
      x == myPart ? null : s.mates.where((p) => partOf(p) == x).firstOrNull;

  // Yer değişmesin diye debütte ya da eski kayıtta bir kez yazılır.
  void _lockPart() => s.last['yer'] ??= myPart.index;

  int get _bandSongs => s.songs.where((x) => !x.solo).length;

  /// Bölümün için dört beş şarkıda bir istek gelir.
  bool get partDue {
    final last = s.last['parca_n'] ?? 0;
    return _bandSongs - last >= 4 + (last + s.portrait) % 2;
  }

  // Sıradan şarkı: herkes kendi yerini söyler.
  void _usualParts(List<String> notes) {
    s.share = 24;
    final d = s.draft;
    if (d != null) _dealUsual(d);
    notes.add(
        'Bölümler belli: ${myPart.label.toLowerCase()} yine sende. Başka bölüm de isteyebilirsin.');
  }

  void _dealUsual(SongDraft d) {
    for (final l in d.lines) {
      l.singer = holderOf(SongPart.values.byName(l.part))?.name ?? s.name;
    }
  }

  // ── Ek bölüm ──

  /// Şarkı hazırlanırken kendi yerin dışında bir bölüm isteyebilirsin.
  String? extraBlocked() {
    if (!_band) return 'Bölümler zaten senin.';
    if (s.event != null || s.pending.isNotEmpty) return 'Önce bekleyen karar.';
    if (s.turn % 8 < 2 || s.turn % 8 > 4) {
      return 'Bölümler yeni şarkı hazırlanırken konuşulur.';
    }
    return s.last['ek_n'] == _bandSongs + 1
        ? 'Bu şarkı için zaten istedin.'
        : null;
  }

  void askExtra() {
    if (extraBlocked() == null) s.pending.add('ek');
  }

  void dropExtra() => s.pending.remove('ek');

  SongPart? get extraPart =>
      s.last['ek'] == null ? null : SongPart.values[s.last['ek']!];

  /// Kendi alanının dışında daha önce patladın mı?
  bool provenAt(SongPart p) => s.flags.contains('cokyonlu:${p.name}');

  // Ek bölümün sahnedeki karşılığı: 1 patlama, 2 fiyasko, 3 idare eder.
  void _extraMoment(double perf) {
    final x = extraPart;
    s.last
      ..remove('ek')
      ..['ek_sonuc'] = 0;
    if (x == null || !_band) return;
    s.last['ek_bolum'] = x.index;
    final part = x.label.toLowerCase();
    final holder = holderOf(x);
    if (perf >= .75 && mySkill(x) >= 65) {
      final again = s.turn - (s.last['patladi'] ?? -99) < 16;
      final gain =
          ((3000 + s.fans * .12) * (again ? .4 : 1) * (.6 + perf * .4)).round();
      s
        ..fans += gain
        ..charm += 3
        ..image += 5
        ..mood += 14
        ..flags.add('cokyonlu:${x.name}');
      s.last
        ..['ek_sonuc'] = 1
        ..['ek_kazanc'] = gain
        ..['patladi'] = s.turn;
      _addRel('hayran', 7);
      _addRel('basin', 4);
      if (holder != null) _addRel(keyOf(s, holder.name), -7);
      _post('basin',
          'Gecenin videosu: {name}, $part ile sahneyi yaktı. İzlenme durmuyor.');
      _post('rakip', 'İtiraf: {name} bunu yaparken ben de ayağa kalktım.');
      _post('hayran',
          '{name} ${positionName(myPart).toLowerCase()} DEĞİL MİYDİ? $part da mı onun artık?');
      _post('hayran', '{name} videosunu 14 kere izledim. On beşe gidiyorum.');
    } else if (perf >= 0 && perf < .4) {
      final loss = s.fans ~/ 45;
      s
        ..fans -= loss
        ..image -= 5
        ..mood -= 8;
      s.last
        ..['ek_sonuc'] = 2
        ..['ek_kazanc'] = loss;
      if (holder != null) _addRel(keyOf(s, holder.name), 3);
      _post('hater', '{name} neden $part istedi? Cevabı olan yazsın.');
      _post(
          'hater',
          holder == null
              ? 'Herkes kendi işini yapsın.'
              : '${holder.name} arkada dururken bunu izlemek acıydı.');
    } else {
      s
        ..fans += 300 + s.fans ~/ 80
        ..charm += 1;
      s.last['ek_sonuc'] = 3;
      _post('hayran', '{name} bu şarkıda $part da söylemiş, fark ettiniz mi?');
    }
  }

  // ── Şirketin sahneleri ──

  static const int gigEvery = 8, gigEnergy = 35;

  // Büyük grup küçük kulübe, küçük grup stadyuma çıkmaz.
  List<GigKind> get _fits => [
        for (final k in kGigs)
          if (star >= k.from && star <= k.to) k
      ];

  /// Masadaki seçenekler. Gruptayken üç tane gelir ve biri seçilir.
  List<Gig> gigs() {
    final r = Random(s.turn * 131 + s.portrait * 17 + s.songs.length);
    final l = [..._fits];
    if (!boss) {
      l.shuffle(r);
      l.length = min(3, l.length);
      l.sort((a, b) => a.seats.compareTo(b.seats));
    }
    final here = [..._cities]..shuffle(r);
    final there = [..._abroad]..shuffle(r);
    return [
      for (final (i, k) in l.indexed)
        Gig(k, k.abroad ? there[i % there.length] : here[i % here.length])
    ];
  }

  /// Gecenin dolma olasılığı; performansın bunu değiştirir.
  double gigOdds(Gig g, [double? perf]) {
    final reach = (s.fans / (g.kind.seats * 4) - 1).clamp(-1.0, 1.0) * .15;
    return (g.kind.odds -
            hard * .05 +
            reach +
            (relationOf(s, 'hayran') - 50) / 250 +
            (s.image - 50) / 300 -
            (backlashLeft > 0 ? .15 : 0) -
            (s.energy < gigEnergy ? .15 : 0) +
            (perf == null ? 0 : (perf - .5) * .4))
        .clamp(.08, .96);
  }

  int _gigMoney(Gig g, double fill, double perf) =>
      (g.kind.seats * fill * g.kind.ticket * _gigCut * (.8 + perf * .4))
          .round();
  double get _gigCut => boss ? .022 : .008;

  /// Dolu salonda eline geçecek para.
  int gigPay(Gig g) => _gigMoney(g, 1, .6);

  /// Solo kariyerde kendi sahneni ne zaman kurabilirsin?
  String? showBlocked() {
    if (s.event != null || s.pending.isNotEmpty) return 'Önce bekleyen karar.';
    if (!boss) return 'Sahneleri şirket ayarlar.';
    if (s.songs.length < 2) return 'Konser için en az 2 şarkı gerekir.';
    final wait = 6 - s.turn + (s.last['konser'] ?? -9);
    if (wait > 0) return 'Yeni konser için $wait dönem bekle.';
    if (s.slots < 2) return 'Konser 2 hak ister.';
    return s.energy < gigEnergy ? 'Sahne için fazla yorgunsun.' : null;
  }

  ({bool full, int seats, int money, int fans, String text}) playGig(
      Gig g, double p) {
    final perf = (p < 0 ? (s.skills[s.best]! / 130).clamp(.1, .6) : p) * 1.0;
    final full = _rng.nextDouble() < gigOdds(g, perf);
    final fill = full ? 1.0 : .3 + _rng.nextDouble() * .3;
    final seats = (g.kind.seats * fill).round();
    final money = _gigMoney(g, fill, perf);
    final fans = (sqrt(seats) * (6 + perf * 14) * (full ? 1.3 : .7)).round();
    s
      ..slots = max(0, s.slots - 2)
      ..energy -= gigEnergy
      ..money += money
      ..fans += fans
      ..mood += full ? 14 : -6
      ..image += full ? 2 : -3
      ..fear -= 8
      ..lastPlace = 'sahne';
    if (full) {
      _snap('gise', 'İlk kapalı gişe: ${g.city}', 'sahne', band: true);
    }
    s.pending.remove('konser');
    s.last['konser'] = s.turn;
    s.last['konser_sayisi'] = (s.last['konser_sayisi'] ?? 0) + 1;
    if (full) s.last['dolu_gece'] = (s.last['dolu_gece'] ?? 0) + 1;
    _spark(full ? perf : min(perf, .4));
    _addRel('hayran', full ? 8 : 2);
    if (!boss) {
      _addRel('menajer', full ? 3 : -2);
      _eventRel('all', full ? 4 : -2);
      _metAll();
    }
    _post(
        full ? 'hayran' : 'hater',
        full
            ? '${g.city} gecesi hâlâ kulaklarımda çınlıyor.'
            : '${g.city} konserinde yanımdaki üç koltuğa çantamı koydum.');
    _clamp();
    return (
      full: full,
      seats: seats,
      money: money,
      fans: fans,
      text: full
          ? 'Kapıda "Biletler tükendi" yazıyor. Son şarkıyı ${g.city} tek başına söyledi.'
          : 'Işıklar yandı, boş sıralar göründü. Gelenler iki kişilik alkışladı.',
    );
  }
}

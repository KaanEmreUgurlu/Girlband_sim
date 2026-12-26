part of 'solo_game.dart';

// Yaş, okul ve evlilik.

enum Birthday {
  aile('Ailenle geçir', 'Küçük bir sofra'),
  grup('Kalabalık parti', 'Herkesi çağır (1.200₺)'),
  hayran('Hayranlarla canlı yayın', 'Pastayı ekranda kes'),
  yalniz('Stüdyoda yalnız kal', 'Kendine bir şarkı yaz');

  const Birthday(this.label, this.hint);
  final String label, hint;
}

enum Exam {
  calis('Sabaha kadar çalış', 'Enerji −22, neredeyse kesin geçersin'),
  ozet('Kuliste özet oku', 'Enerji −8, yarı yarıya'),
  birak('Sınava girme', 'Dersin kalır, uykun tam olur');

  const Exam(this.label, this.hint);
  final String label, hint;
}

enum Wedding {
  kucuk('Bahçede küçük tören', 'Yirmi sandalye, bir gramofon', 2500),
  buyuk('Yılın düğünü', 'Üç yüz davetli, canlı yayın', 25000),
  gizli('Kimse bilmesin', 'İki şahit ve bir nikâh memuru', 300),
  ertele('Biraz daha bekleyelim', 'Yüzük parmakta kalsın', 0);

  const Wedding(this.label, this.hint, this.price);
  final String label, hint;
  final int price;
}

extension SoloFamily on SoloGame {
  static const int startAge = 19, courses = 6;

  int get age => startAge + (s.last['yas_n'] ?? 0);
  int get coursesPassed => s.last['ders_n'] ?? 0;
  bool get student => s.flags.contains('okul');

  void _familyTurn() {
    if (s.turn.isEven && s.turn % 24 ~/ 2 == s.birth) s.pending.add('dogum');
    if (student && s.turn % 12 == 10) s.pending.add('sinav');
    if (s.love == 3 && griefLeft == 0) {
      final day = s.last['nisan'] ??= s.turn;
      if (s.turn - day >= 8) s.pending.add('dugun');
    }
  }

  String? birthdayBlocked(Birthday b) =>
      b == Birthday.grup && s.money < 1200 ? 'Paran yetmiyor.' : null;

  ({String text, String effects}) celebrate(Birthday b) {
    s.pending.remove('dogum');
    s.last['yas_n'] = (s.last['yas_n'] ?? 0) + 1;
    note('$age yaşına girdim.');
    final gone = s.flags.contains('anne_yok');
    final guest = s.cast.isEmpty ? null : s.cast[_rng.nextInt(s.cast.length)];
    final gift = guest != null
        ? ' ${guest.name} kapıya bir paket bırakmış: üstünde yalnızca "$age" yazıyor.'
        : '';
    if (guest != null) _addRel(keyOf(s, guest.name), 4);
    final (text, fx) = switch (b) {
      Birthday.aile when gone => (
          'Masaya bir tabak fazla koydun. Mumları üflemeden önce uzun uzun bekledin.',
          const Fx(mood: 6, song: 10)
        ),
      Birthday.aile => (
          'Annen pastayı yine biraz yaktı. Yanık yerini sen yedin.',
          const Fx(mood: 14, energy: 8, rel: {'anne': 10})
        ),
      Birthday.grup => (
          boss
              ? 'Ekip, eski dostlar, kapı komşusu... Salonda adım atacak yer kalmadı.'
              : 'Üyeler pastayı yüzüne sürmek için tek sıra oldu. Sıra iki tur döndü.',
          const Fx(money: -1200, mood: 16, energy: -8, rel: {'all': 7})
        ),
      Birthday.hayran => (
          '${s.club ?? 'Hayranların'} aynı anda mum üfledi. Ekran bir saniye karardı, sonra kalp doldu.',
          const Fx(fans: 900, mood: 9, rel: {'hayran': 7})
        ),
      Birthday.yalniz => (
          'Kaydı açtın ve kendine "iyi ki" dedin. O cümle nakarat oldu.',
          const Fx(song: 18, mood: 3, skill: 1)
        ),
    };
    final out = _applyFx(fx);
    return (text: '$age yaşındasın. $text$gift', effects: out);
  }

  ({bool pass, String text, String effects}) takeExam(Exam e) {
    s.pending.remove('sinav');
    final cost = switch (e) { Exam.calis => 22, Exam.ozet => 8, _ => 0 };
    // Çok yorgunken sabaha kadar çalışmak işe yaramaz.
    final odds = switch (e) {
      Exam.calis => s.energy < 25 ? .55 : .92,
      Exam.ozet => .5,
      _ => 0.0,
    };
    final pass = _rng.nextDouble() < odds;
    s.energy -= cost;
    if (!pass) {
      final fails = s.last['kalan_n'] = (s.last['kalan_n'] ?? 0) + 1;
      s.mood -= 4;
      if (fails >= 4) {
        s.flags.remove('okul');
        s.flags.add('okul_bitti');
        _clamp();
        return (
          pass: false,
          text:
              'Dördüncü kalan ders. Okuldan ince bir zarf geldi, içinde kalın bir cümle vardı.',
          effects: 'Kaydın silindi'
        );
      }
      _clamp();
      return (
        pass: false,
        text: e == Exam.birak
            ? 'Sınav saatinde uyuyordun. Rüyanda sınavdaydın.'
            : 'Üçüncü soruda şarkı sözü yazmaya başlamışsın. Hoca altına "güzel ama yanlış" yazmış.',
        effects: 'Kalan ders: $fails/4'
      );
    }
    final n = s.last['ders_n'] = coursesPassed + 1;
    s.mood += 5;
    if (n >= courses) {
      s.flags.remove('okul');
      s.flags.addAll({'okul_bitti', 'mezun'});
      s
        ..image += 12
        ..mood += 15;
      _addRel('anne', 10);
      _post('hayran', '{name} mezun oldu! Kepi hâlâ havada.');
      note('Mezun oldum.');
      _snap('mezun', 'Mezuniyet günü', 'kafe', room: 'park');
      _clamp();
      return (
        pass: true,
        text:
            'Kepini attın. Biri yakaladı ve imzalatmak için geri getirdi. Mezunsun.',
        effects: 'İmaj +12 · Moral +20'
      );
    }
    _clamp();
    return (
      pass: true,
      text: 'Kâğıdı teslim ettin, gözetmen fısıldadı: "Kızım size bayılıyor."',
      effects: 'Geçilen ders: $n/$courses · Moral +5'
    );
  }

  String? weddingBlocked(Wedding w) =>
      s.money < w.price ? 'Paran yetmiyor.' : null;

  ({String text, String effects}) marry(Wedding w) {
    s.pending.remove('dugun');
    final p = s.partner!, key = keyOf(s, p);
    if (w == Wedding.ertele) {
      s.last['nisan'] = s.turn;
      _addRel(key, -12);
      _clamp();
      return (
        text: '$p "Tamam" dedi. O "tamam" bütün akşam odada dolaştı.',
        effects: '$p −12'
      );
    }
    s
      ..love = 4
      ..money -= w.price
      ..mood += 25;
    _addRel(key, 30);
    s.last['dugun'] = s.turn;
    note('$p ile evlendik.');
    _snap('dugun', '$p ile düğünümüz', 'kafe',
        faces: [if (faceOf(s, p) case final f?) f], room: 'kafe_cati');
    final (text, fx) = switch (w) {
      Wedding.kucuk => (
          'Gramofon takıldı, aynı cümleyi dört kez çaldı. Kimse düzeltmedi.',
          const Fx(image: 6, rel: {'all': 6, 'anne': 10})
        ),
      Wedding.buyuk => (
          'Drone\'lar gökyüzüne iki isim yazdı. Seninki yanlış yazılmıştı, güldünüz.',
          const Fx(fans: 6000, image: 3, energy: -15, rel: {'basin': 10})
        ),
      _ => (
          'Nikâh memuru imzana baktı, sonra yüzüne. "Kimseye söylemem" dedi. İkinci bir imza istedi.',
          const Fx(mood: 5)
        ),
    };
    if (w == Wedding.gizli) {
      s.flags.add('gizli_evli');
    } else {
      s.flags.add('ask_acik');
      _post('basin', '{name} ve $p evlendi.');
    }
    final out = _applyFx(fx);
    return (
      text: text,
      effects: ['Artık evlisin', if (out.isNotEmpty) out].join(' · ')
    );
  }
}

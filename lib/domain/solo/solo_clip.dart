part of 'solo_game.dart';

// Klip çekimi: mekân, konsept, bütçe ve sette çıkan bir sürpriz.

class ClipPlace {
  final String key, name, text;
  final Set<String> themes; // yakışan temalar
  const ClipPlace(this.key, this.name, this.text, this.themes);
}

const List<ClipPlace> kClipPlaces = [
  ClipPlace('cati', 'Şehrin çatısı', 'Rüzgâr, ay ve binlerce pencere',
      {'gece', 'guc'}),
  ClipPlace('lunapark', 'Kapanmış lunapark',
      'Dönme dolap yalnız sizin için dönüyor', {'dost', 'ask'}),
  ClipPlace('sahil', 'Gün batımında sahil',
      'Işık yalnızca yirmi dakika sürecek', {'kirik', 'ask', 'anne'}),
  ClipPlace('tunel', 'Neon tünel', 'Sonu görünmeyen ışık çerçeveleri',
      {'guc', 'gece'}),
  ClipPlace('uzay', 'Kâğıttan uzay', 'Gezegenleri ekip kendi elleriyle boyadı',
      {'hayal', 'dost'}),
];

enum ClipConcept {
  dans('Tek çekim dans', 'Kesme yok, hata da yok', Skill.dans),
  hikaye('Kısa film', 'Bir başı, bir sonu ve bir sırrı var', Skill.vokal),
  yakin('Yakın plan', 'Yalnızca yüzün ve şarkı', Skill.vokal),
  isyan('Gürültülü kalabalık', 'Yüz dansçı, bir duman makinesi', Skill.rap);

  const ClipConcept(this.label, this.hint, this.skill);
  final String label, hint;
  final Skill skill;
}

class ClipBudget {
  final String name, text;
  final int price;
  final double power;
  const ClipBudget(this.name, this.text, this.price, this.power);
}

const List<ClipBudget> kClipBudgets = [
  ClipBudget('Arkadaş kamerası', 'Bir telefon, bir lamba', 800, 0),
  ClipBudget('Profesyonel ekip', 'Yönetmen, ışık, sıcak yemek', 6000, .14),
  ClipBudget('Film gibi', 'Vinç, drone ve bir kırmızı halı', 22000, .28),
];

/// Sette çıkan sürpriz. İlk seçenek güvenli, ikincisi cesur.
class Mishap {
  final String text, safe, bold, safeText, boldText, badText;
  const Mishap(this.text, this.safe, this.bold, this.safeText, this.boldText,
      this.badText);
}

const List<Mishap> kMishaps = [
  Mishap(
      'Son sahnede yağmur başladı. Yönetmen saatine bakıyor.',
      'Bekleyin',
      'Yağmurda çekin',
      'İki saat çay içtiniz. Güneş açtı, plan tamamlandı.',
      'Islak saçlar, kayan ışıklar... Yönetmen "Kestim" demeyi unuttu.',
      'Mikrofonlar ıslandı, üç plan çöpe gitti.'),
  Mishap(
      'Baş dansçı bileğini burktu. Koreografi ona göre kurulmuştu.',
      'Adımları sadeleştir',
      'Onun yerine sen geç',
      'Az hareket, çok bakış. Fena olmadı.',
      'Prova yoktu. Bir kez izledin ve yaptın. Ekip alkışladı.',
      'Üçüncü dönüşte dekora çarptın. Dekor yıkıldı.'),
  Mishap(
      'Bir sokak kedisi sete girdi ve kadrajın ortasına oturdu.',
      'Kediyi dışarı al',
      'Kedi oynasın',
      'Kedi kapıda bekledi. Her aradan sonra seni denetledi.',
      'Kedi nakarata tam zamanında esnedi. Klibin yıldızı o.',
      'Kedi kabloları kemirdi. Işıklar gitti.'),
  Mishap(
      'Elektrik kesildi. Elinizde yalnızca telefon ışıkları var.',
      'Jeneratör bekle',
      'Telefon ışığıyla çek',
      'Jeneratör geldi, plan eskisi gibi bitti.',
      'Kırk telefon, kırk küçük yıldız. En güzel kare bu oldu.',
      'Görüntü karanlık çıktı. Kimin kim olduğu anlaşılmıyor.'),
  Mishap(
      'Hayranlar seti buldu. Yüz kişi kapıda adını bağırıyor.',
      'Güvenliği çağır',
      'Hepsini klibe al',
      'Kapıda imza verdin, sonra işe döndün.',
      'Yüz kişi nakaratı ezbere söyledi. Kimseye prova gerekmedi.',
      'Kalabalık dekoru devirdi. Yönetmen kahve molasına çıktı.'),
];

extension SoloClips on SoloGame {
  bool get _clipDue =>
      s.turn % 8 == 6 && s.songs.isNotEmpty && s.songs.length.isOdd;

  /// Gruptayken yönetmenin üç fikri; soloda her şey serbest.
  List<(ClipPlace, ClipConcept)> get clipIdeas {
    final r = Random(s.turn * 41 + s.portrait);
    final p = [...kClipPlaces]..shuffle(r);
    final c = [...ClipConcept.values]..shuffle(r);
    return [for (var i = 0; i < 3; i++) (p[i], c[i])];
  }

  Mishap get mishap => kMishaps[(s.turn ~/ 8 + s.portrait) % kMishaps.length];

  /// Grubun bütçesini şirket yıldız seviyesine göre belirler.
  ClipBudget get companyBudget => kClipBudgets[star >= 4
      ? 2
      : star >= 2
          ? 1
          : 0];

  void skipClip() {
    s.pending.remove('klip');
    s.mood += 2;
    _clamp();
  }

  ({SongClip clip, String text, String effects, bool good}) shootClip(
      ClipPlace p, ClipConcept c, ClipBudget b, bool bold, double perf) {
    s.pending.remove('klip');
    final song = s.songs.last;
    final m = mishap;
    final v = perf < 0 ? (s.skills[c.skill]! / 130).clamp(.1, .6) : perf;
    final dared = bold && _rng.nextDouble() < .45 + s.charm / 260;
    final q = ((.12 +
                    v * .36 +
                    b.power +
                    (p.themes.contains(song.theme) ? .14 : 0) +
                    (bold ? (dared ? .16 : -.12) : .02) +
                    (inStyle ? .04 : 0) +
                    _rng.nextDouble() * .1)
                .clamp(.05, 1.0) *
            100)
        .round();
    final views = ((s.fans * .6 + 3000) * (.3 + q / 45)).round();
    final clip = SongClip(song.title, p.key, s.turn, q, views);
    final up = q >= 78
        ? 5
        : q >= 58
            ? 2
            : 0;
    final fans = (views * (q / 100) * .035).round();
    s
      ..clips = [...s.clips, clip]
      ..songs = [
        ...s.songs.take(s.songs.length - 1),
        SongRecord(
            song.title, max(1, song.position - up), song.turn, song.share,
            solo: song.solo,
            theme: song.theme,
            drift: song.drift,
            lines: song.lines)
      ]
      ..money -= boss ? priced(b.price) : 0
      ..fans += fans
      ..energy -= 14
      ..mood += q >= 58 ? 6 : -2
      ..lastPlace = 'studyo';
    _addRel('hayran', q >= 58 ? 3 : 0);
    _post('hayran',
        '"${song.title}" klibinde ${p.name.toLowerCase()} sahnesini üç kez geri sardım.');
    _clamp();
    return (
      clip: clip,
      text: bold ? (dared ? m.boldText : m.badText) : m.safeText,
      effects:
          'Klip puanı $q/100 · İlk hafta ${_num(views)} izlenme · Takipçi +${_num(fans)}${up > 0 ? ' · Şarkı $up sıra yükseldi' : ''}',
      good: q >= 58
    );
  }

  // İzlenme her dönem büyür, iyi klip daha uzun yaşar.
  void _clipTurn() {
    for (final c in s.clips) {
      final age = s.turn - c.turn;
      if (age < 1 || age > 24) continue;
      c.views += (c.views * c.quality / 100 / (2 + age * age * .6)).round();
    }
  }

  /// Aylık izlenme geliri.
  int get clipIncome => s.clips
      .where((c) => s.turn - c.turn <= 24)
      .fold(0, (t, c) => t + (sqrt(c.views) * .8).round());
}

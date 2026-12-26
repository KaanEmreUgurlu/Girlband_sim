part of 'solo_game.dart';

// Gardırop: saç, kıyafet, sahne kostümü ve sezonun tarzı.

enum StyleTag {
  sokak('Sokak'),
  isilti('Işıltı'),
  tatli('Tatlı'),
  asi('Asi'),
  sik('Şık');

  const StyleTag(this.label);
  final String label;
}

class Outfit {
  final String key, name;
  final StyleTag tag;
  final int price;
  final bool stage; // asıl yeri sahne
  const Outfit(this.key, this.name, this.tag, this.price, {this.stage = false});
}

const List<Outfit> kOutfits = [
  Outfit('tisort', 'Yıldızlı tişört', StyleTag.sokak, 150),
  Outfit('kapuson', 'Kapüşonlu', StyleTag.sokak, 220),
  Outfit('kazak', 'Desenli kazak', StyleTag.tatli, 260),
  Outfit('salopet', 'Salopet', StyleTag.tatli, 320),
  Outfit('gomlek', 'Gömlek ve kravat', StyleTag.sik, 380),
  Outfit('esofman', 'Şeritli eşofman', StyleTag.sokak, 420),
  Outfit('firfir', 'Fırfırlı bluz', StyleTag.tatli, 600),
  Outfit('ceket', 'Parlak ceket', StyleTag.asi, 900),
  Outfit('bomber', 'Yıldızlı bomber', StyleTag.sokak, 1200),
  Outfit('payet', 'Payet kazak', StyleTag.isilti, 1800),
  Outfit('elbise', 'Işık elbisesi', StyleTag.isilti, 5000, stage: true),
  Outfit('smokin', 'Papyonlu takım', StyleTag.sik, 6500, stage: true),
  Outfit('zirh', 'Neon zırh', StyleTag.asi, 8500, stage: true),
  Outfit('pelerin', 'Yıldızlı pelerin', StyleTag.isilti, 14000, stage: true),
];

Outfit outfitOf(String key) => kOutfits.firstWhere((o) => o.key == key);

const Map<String, String> kHairNames = {
  'dalgali': 'Dalgalı', 'kut': 'Küt', 'atkuyrugu': 'At kuyruğu', //
  'kivircik': 'Kıvırcık', 'topuz': 'Çift topuz', 'kisa': 'Kısa',
  'uzun_duz': 'Uzun düz', 'iki_kuyruk': 'İki kuyruk', 'iki_orgu': 'İki örgü',
  'yandan': 'Yandan', 'kahkul_uzun': 'Kâküllü uzun', 'puf': 'Puf',
  'lob': 'Omuz hizası', 'tepe_topuz': 'Tepe topuz', 'dik': 'Dik kısa',
  'dagin': 'Dağınık',
};
const Map<String, String> kHairColorNames = {
  'siyah': 'Siyah', 'koyukahve': 'Koyu kahve', 'kahve': 'Kahve', //
  'bal': 'Bal', 'kizil': 'Kızıl', 'sari': 'Sarı', 'pembe': 'Pembe',
  'turkuaz': 'Turkuaz', 'mavi': 'Mavi', 'lila': 'Lila', 'platin': 'Platin',
  'bordo': 'Bordo',
};
const Map<String, String> kClothNames = {
  'fusya': 'Fuşya', 'lila': 'Lila', 'gumus': 'Gümüş', 'neon': 'Neon mavi', //
  'siyah': 'Siyah', 'mor': 'Mor', 'mavi': 'Mavi', 'yesil': 'Yeşil',
  'kirmizi': 'Kırmızı', 'hardal': 'Hardal', 'krem': 'Krem',
};
const Map<String, String> kAccessoryNames = {
  '': 'Yok', 'halka': 'Halka küpe', 'inci': 'İnci küpe', //
  'yildiz': 'Yıldız toka', 'kalp': 'Kalp toka', 'gozluk': 'Gözlük',
  'bere': 'Bere', 'bant': 'Saç bandı', 'kurdele': 'Kurdele',
  'mikrofon': 'Kafa mikrofonu', 'tas': 'Yüz taşı',
};
const Map<String, String> kSkinNames = {
  'acik': 'Açık', 'bugday': 'Buğday', 'esmer': 'Esmer', 'koyu': 'Koyu', //
};

/// Markanın aradığı tarz.
const Map<String, StyleTag> kBrandStyle = {
  'Zıpır Soda': StyleTag.sokak,
  'Pofuduk Mont': StyleTag.tatli,
  'Parıl Şampuan': StyleTag.isilti,
  'Adım Spor': StyleTag.sokak,
  'Gece Kahvesi': StyleTag.asi,
  'Neonet Telefon': StyleTag.sik,
  'Yıldız Takı': StyleTag.sik,
};

extension SoloStyle on SoloGame {
  Look get look => Look.parse(s.look) ?? Look.ofFace(s.portrait);

  /// Sahnede giydiğin hâlin.
  Look get stageLook {
    final o = s.stage;
    return o == null
        ? look
        : Look.parse([
              look.skin, look.hair, look.hairColor, ...o, look.accessory //
            ]) ??
            look;
  }

  Set<String> get wardrobe => {...s.owned, look.outfit};

  /// Sezonun tarzı altı ayda bir değişir.
  StyleTag get season => StyleTag
      .values[((career ? s.turn ~/ 12 : s.week ~/ 12) + s.portrait) % 5];
  StyleTag get myTag => outfitOf(look.outfit).tag;

  /// Aynı kıyafet uzun süre giyilince etkisi geçer.
  bool get stale => career && s.turn - (s.last['kiyafet'] ?? 0) >= 12;
  bool get inStyle => myTag == season && !stale;
  double get styleBoost => inStyle ? 1.1 : 1;

  int get hairPrice => priced(career ? 900 : 200);

  String? outfitBlocked(Outfit o) =>
      !wardrobe.contains(o.key) && s.money < priced(o.price) ? 'Paran yetmiyor.' : null;

  /// Alır ve giyer. Dolaptaki kıyafet bedavadır; renkleri de sen seçersin.
  bool wear(Outfit o, {String? color, String? color2}) {
    if (outfitBlocked(o) != null) return false;
    if (!wardrobe.contains(o.key)) {
      s
        ..money -= priced(o.price)
        ..mood += 4
        ..lux += o.stage ? 3 : 1;
    }
    final fresh = o.key != look.outfit;
    s.owned = {...s.owned, look.outfit, o.key};
    s.look = look.copy(outfit: o.key, color: color, color2: color2).v;
    if (fresh) s.last['kiyafet'] = s.turn;
    _clamp();
    return true;
  }

  void setAccessory(String k) => s.look = look.copy(accessory: k).v;

  String? hairBlocked(String style, String color) =>
      style == look.hair && color == look.hairColor
          ? 'Saçın zaten böyle.'
          : s.money < hairPrice
              ? 'Paran yetmiyor.'
              : null;

  /// Kuaför: yeni saç konuşulur ama art arda değişince şaşırtmaz.
  String? cutHair(String style, String color) {
    if (hairBlocked(style, color) != null) return null;
    final now = career ? s.turn : s.week;
    final news = now - (s.last['sac'] ?? -99) >= 8;
    s
      ..money -= hairPrice
      ..look = look.copy(hair: style, hairColor: color).v;
    s.last['sac'] = now;
    if (!news) {
      _clamp();
      return 'Kuaför seni kapıda karşıladı: "Yine mi sen?"';
    }
    final fans = career ? 200 + s.fans ~/ 120 : 40;
    s
      ..mood += 8
      ..charm += 1
      ..fans += fans;
    _post('hayran',
        '{name} saçını ${kHairColorNames[color]!.toLowerCase()} yapmış, ben de kuaförden randevu aldım.');
    if (career && !boss) s.flags.add('sac_haber');
    _clamp();
    return 'Aynaya baktın ve kendine göz kırptın. Takipçi +$fans.';
  }

  /// Sahne kostümü. Gruptayken stilist son sözü söyler, soloda sen.
  ({bool ok, String text}) pickStage(Outfit? o,
      {String? color, String? color2}) {
    if (o == null) {
      s.stage = null;
      return (ok: true, text: 'Sahneye günlük kıyafetinle çıkacaksın.');
    }
    if (!wardrobe.contains(o.key)) return (ok: false, text: 'Önce satın al.');
    if (!boss && career) {
      if (s.used.contains('kostum')) {
        return (ok: false, text: 'Stilist bu dönem kararını verdi.');
      }
      s.used.add('kostum');
      if (_rng.nextDouble() > trust + .15) {
        return (
          ok: false,
          text:
              'Stilist başını yana eğdi: "Grubun rengine uymuyor. Sonra bakalım."'
        );
      }
    }
    s.stage = [o.key, color ?? look.color, color2 ?? look.color2];
    return (ok: true, text: '${o.name} artık sahne kostümün.');
  }

  /// Kostümün şarkı gecesine katkısı.
  double get stageBonus {
    final k = s.stage?.first ?? look.outfit;
    final o = outfitOf(k);
    return (o.stage && s.stage != null ? 2.0 : 0) + (o.tag == season ? 1 : 0);
  }
}

part of 'solo_game.dart';

// Hayran kulübü: adı, rengi, buluşmalar ve projeler.

const List<(String, int)> kClubColors = [
  ('Fuşya', 0xFFFF4FA8),
  ('Gök mavisi', 0xFF6CC8FF),
  ('Lila', 0xFFC6A2F4),
  ('Altın', 0xFFFFD04C),
  ('Nane', 0xFF7CF0D0),
  ('Beyaz', 0xFFFFFFFF),
];

class FanAnswer {
  final String label, text;
  final Fx fx;
  const FanAnswer(this.label, this.text, this.fx);
}

class FanVisit {
  final String key, text;
  final List<FanAnswer> answers;
  const FanVisit(this.key, this.text, this.answers);
}

const List<FanVisit> kFanVisits = [
  FanVisit('mektup', 'Elinde kalın bir zarf var: "On iki sayfa. Kısalttım."', [
    FanAnswer(
        'İlk satırı orada oku',
        '"Seni ilk gördüğümde ütü yapıyordum" diye başlıyor. İkiniz de güldünüz.',
        Fx(mood: 5, rel: {'hayran': 4})),
    FanAnswer('"Gece okuyacağım"', 'Okudun. Son sayfada ağladın.',
        Fx(mood: 6, song: 4)),
  ]),
  FanVisit(
      'cocuk',
      'Beş yaşında biri masaya kadar uzanamıyor. "Sen televizyondan mı çıktın?"',
      [
        FanAnswer(
            'Masanın altından gel',
            'Yere oturdunuz. Görevli ne yapacağını bilemedi.',
            Fx(image: 3, mood: 6, rel: {'hayran': 4})),
        FanAnswer(
            '"Evet, ama sır"',
            'Parmağını dudağına götürdü. Bütün okula söyleyecek.',
            Fx(charm: 1, mood: 5)),
      ]),
  FanVisit('dovme', '"İmzanı at, yarın dövme yaptıracağım." Kolunu uzatıyor.', [
    FanAnswer('Küçük bir yıldız çiz', '"Bunu sevmekten yorulmazsın" dedin.',
        Fx(image: 2, rel: {'hayran': 4})),
    FanAnswer(
        '"Bir ay düşün, sonra gel"',
        'Bir ay sonra geldi. Aynı kol, aynı gülüş.',
        Fx(image: 4, rel: {'hayran': 2})),
  ]),
  FanVisit('sessiz', 'Sırası geldi ama konuşamıyor. Yalnızca bakıyor.', [
    FanAnswer('Sen konuş', 'Hava durumunu anlattın. Beşinci cümlede gülümsedi.',
        Fx(mood: 4, rel: {'hayran': 5})),
    FanAnswer(
        'Birlikte susun',
        'Yirmi saniye. Sonra fısıldadı: "Teşekkür ederim."',
        Fx(mood: 7, rel: {'hayran': 4})),
  ]),
  FanVisit('elestiri', '"Son şarkı bana geçmedi. Yine de geldim."', [
    FanAnswer('"Neresi?"', 'Köprüyü söyledi. Haklıydı, not aldın.',
        Fx(skill: 2, song: 6, rel: {'hayran': 3})),
    FanAnswer('"Bir kez daha dinle"', 'Ertesi gün yazdı: "Tamam, şimdi oldu."',
        Fx(charm: 1, rel: {'hayran': 2})),
  ]),
  FanVisit('dans', 'Kapıdan dans ederek girdi. Bütün koreografiyi biliyor.', [
    FanAnswer('Eşlik et', 'Masa devrildi. Video iki milyon izlendi.',
        Fx(fans: 600, energy: -5, mood: 6)),
    FanAnswer(
        'Ondan bir adım öğren',
        'Üçüncü tekrarda oldu. Artık konserlerde o adımı yapıyorsun.',
        Fx(skill: 2, rel: {'hayran': 5})),
  ]),
  FanVisit(
      'nine',
      '"Torunum hasta, ben geldim. Adını yazdım, kaybettim." Yaşlı bir hayran, elinde boş bir kâğıt.',
      [
        FanAnswer(
            'Torununu görüntülü ara',
            'Ekranda bir çığlık. Bütün sıra bekledi, kimse şikâyet etmedi.',
            Fx(image: 4, mood: 8, rel: {'hayran': 6})),
        FanAnswer(
            'Ona da bir imza ver',
            '"Benim neyime" dedi. Kâğıdı cüzdanına koydu.',
            Fx(mood: 6, rel: {'hayran': 4})),
      ]),
  FanVisit('yakin', 'Oturur oturmaz ev adresini söyledi. Doğruydu.', [
    FanAnswer(
        'Güvenliği çağır',
        'Sakin sakin götürdüler. Ellerin bir saat titredi.',
        Fx(mood: -6, image: 2)),
    FanAnswer(
        'Sınırını açıkça söyle',
        '"Bu beni korkutuyor" dedin. Yüzü düştü, özür diledi ve gitti.',
        Fx(mood: -2, lead: 4, rel: {'hayran': 2})),
  ]),
  FanVisit(
      'evlilik',
      '"Eşimle senin konserinde tanıştık. Bebeğin adını sana sormaya geldik."',
      [
        FanAnswer(
            '"Şarkının adını koyun"',
            'Birbirlerine baktılar. "Zaten onu düşünmüştük."',
            Fx(mood: 9, rel: {'hayran': 5})),
        FanAnswer(
            '"Bunu ben seçemem"',
            '"O zaman sen de ortak ol" dediler. Ultrason fotoğrafını imzaladın.',
            Fx(mood: 7, image: 2)),
      ]),
  FanVisit('satici', '"Yirmi fotoğraf imzalar mısın? Hepsi arkadaşlarıma."', [
    FanAnswer(
        'Hepsine ayrı isim yaz',
        'Yedinci isimde duraksadı. Fotoğraflar satılmadı.',
        Fx(energy: -4, rel: {'hayran': 3})),
    FanAnswer('"Bir tane, senin adına"',
        'Omuz silkti. Yarım saat sonra yine sıradaydı.', Fx(charm: 1)),
  ]),
  FanVisit(
      'eskiden', '"Metroda söylerken bozuk para atmıştım. Kırk kuruştu."', [
    FanAnswer('Kırk kuruşu geri ver', 'Parayı çerçeveletecek. "Faizi?" dedi.',
        Fx(mood: 9, rel: {'hayran': 5})),
    FanAnswer(
        '"O gün eve dönmeyecektim"',
        'İkiniz de bir süre konuşmadınız. O kırk kuruş çok şeydi.',
        Fx(mood: 6, song: 8)),
  ]),
  FanVisit('rakip', '"Aslında {rival} hayranıyım. Kız arkadaşımı getirdim."', [
    FanAnswer(
        '"İmzayı ona da at derim"',
        'Arkasını döndü, tişörtte {rival} yazıyordu. Üstünü imzaladın.',
        Fx(fans: 400, charm: 1)),
    FanAnswer(
        'Seni kazanmaya çalış',
        'Nakaratı kulağına söyledin. "Tamam" dedi, "yarı yarıya."',
        Fx(fans: 500, mood: 3)),
  ]),
];

FanVisit visitOf(String key) =>
    kFanVisits.firstWhere((v) => v.key == key, orElse: () => kFanVisits.first);

extension SoloClub on SoloGame {
  static const int clubFans = 6000, meetGap = 6;

  bool get _clubDue => s.club == null && s.fans >= clubFans && s.turn > 3;

  List<String> get clubNames => [
        'Işık Ordusu',
        '${s.name} Takımı',
        const ['Gece Vardiyası', 'Pembe Saat', 'Ön Sıra'][s.portrait % 3],
      ];

  String? clubNameBlocked(String n) => n.trim().isEmpty
      ? 'Kulübün bir adı olmalı.'
      : n.trim().length > 18
          ? 'En çok 18 harf.'
          : null;

  bool foundClub(String name, int color) {
    if (clubNameBlocked(name) != null) return false;
    s.pending.remove('kulup');
    s
      ..club = name.trim()
      ..clubColor = color.clamp(0, kClubColors.length - 1)
      ..mood += 8;
    _addRel('hayran', 10);
    _post('hayran', '${s.club} resmen kuruldu. Üye numaram 0007.');
    note('Hayran kulübüm kuruldu: ${s.club}.');
    _clamp();
    return true;
  }

  String? fanMeetBlocked() {
    if (s.club == null) return 'Önce bir hayran kulübün olmalı.';
    if (s.event != null || s.pending.isNotEmpty) return 'Önce bekleyen karar.';
    if (s.slots < 1) return 'Bu dönem doldu.';
    if (s.energy < 20) return 'Bunun için fazla yorgunsun.';
    final wait = meetGap - (s.turn - (s.last['bulusma'] ?? -99));
    return wait > 0 ? 'Yeni buluşma için $wait dönem bekle.' : null;
  }

  void startFanMeet() {
    if (fanMeetBlocked() != null) return;
    final seen = s.fanSeen;
    var pool = kFanVisits.where((v) => !seen.contains(v.key)).toList();
    if (pool.length < 3) {
      s.fanSeen = [];
      pool = [...kFanVisits];
    }
    pool.shuffle(_rng);
    s
      ..slots -= 1
      ..energy -= 15
      ..fanLine = [for (final v in pool.take(3)) v.key]
      ..lastPlace = 'kafe';
    s.fanSeen = [...s.fanSeen, ...s.fanLine];
    s.last['bulusma'] = s.turn;
    s.pending.add('bulusma');
    _clamp();
  }

  FanVisit get fan => visitOf(s.fanLine.firstOrNull ?? '');

  /// Sıradaki hayrana cevap; sıra bitince buluşma kapanır.
  ({String text, String effects, bool over}) answerFan(int i) {
    final a = fan.answers[i];
    s.fanLine = s.fanLine.skip(1).toList();
    var out = _applyFx(a.fx);
    final over = s.fanLine.isEmpty;
    if (over) {
      s.pending.remove('bulusma');
      final fans = 300 + s.fans ~/ 110;
      s.fans += fans;
      _addRel('hayran', 6);
      _met('hayran');
      out =
          '$out\nBuluşma bitti: ${s.club} sana bir pankart bıraktı. Takipçi +${_num(fans)}';
    }
    _clamp();
    return (text: fill(a.text), effects: out, over: over);
  }
}

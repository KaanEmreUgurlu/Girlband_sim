import 'dart:convert';
import 'dart:math';

import 'solo_state.dart';

/// Emeklilikten sonra: jüri koltuğu. Kendi adaylarını seçer, yetiştirir ve
/// gruplarını sahneye gönderirsin. Kariyerden ayrı kaydedilir.
class Rookie {
  final String name, tale;
  final int face, promise; // promise: ne kadar hızlı gelişir
  final Map<Skill, int> skills;
  int mood;
  bool asked, known; // hikâyesi soruldu mu, tanıdık mı
  Rookie(this.name, this.face, this.tale, this.promise, this.skills,
      {this.mood = 60, this.asked = false, this.known = false});

  Skill get best =>
      Skill.values.reduce((a, b) => skills[b]! > skills[a]! ? b : a);
  double get power {
    final l = skills.values.toList()..sort();
    return l[2] * .6 + l[1] * .25 + l[0] * .15 + (mood - 50) * .08;
  }

  List<Object> toJson() => [
        name, tale, face, promise, //
        [for (final k in Skill.values) skills[k]!], mood, asked, known
      ];
  factory Rookie.fromJson(List<dynamic> j) => Rookie(
      j[0] as String,
      j[2] as int,
      j[1] as String,
      j[3] as int,
      {for (final (i, k) in Skill.values.indexed) k: (j[4] as List)[i] as int},
      mood: j[5] as int,
      asked: j[6] as bool,
      known: j[7] as bool);
}

enum JuryStage { secme, egitim, son }

/// Yetiştirdiğin bir grup.
class JuryBand {
  final String name;
  final int position;
  final List<String> names;
  final List<int> faces;
  const JuryBand(this.name, this.position, this.names, this.faces);
  List<Object> toJson() => [name, position, names, faces];
  factory JuryBand.fromJson(List<dynamic> j) => JuryBand(j[0] as String,
      j[1] as int, (j[2] as List).cast<String>(), (j[3] as List).cast<int>());
}

class JuryState {
  final String name;
  final int portrait;
  final Skill eye; // kendi güçlü yönün: orada kimse seni kandıramaz
  List<String>? look;
  int season = 1, week = 1, slots = 2, questions = 4, respect = 50;
  JuryStage stage = JuryStage.secme;
  List<Rookie> line = [], team = []; // sıradakiler, seçtiklerin
  List<String> known = []; // kariyerinden tanıdıkların: ad|yüz
  String? event;
  List<String> seen = [];
  List<JuryBand> bands = [];
  JuryState(this.name, this.portrait, this.eye);

  String encode() => jsonEncode({
        'name': name,
        'portrait': portrait,
        'eye': eye.name,
        'look': look,
        'n': [season, week, slots, questions, respect],
        'stage': stage.name,
        'line': [for (final r in line) r.toJson()],
        'team': [for (final r in team) r.toJson()],
        'known': known,
        'event': event,
        'seen': seen,
        'bands': [for (final b in bands) b.toJson()],
      });

  static JuryState? decode(String? t) {
    if (t == null) return null;
    try {
      final j = jsonDecode(t) as Map<String, dynamic>;
      final n = (j['n'] as List).cast<int>();
      List<Rookie> l(String k) =>
          [for (final x in j[k] as List) Rookie.fromJson(x as List<dynamic>)];
      return JuryState(j['name'] as String, j['portrait'] as int,
          Skill.values.byName(j['eye'] as String))
        ..look = (j['look'] as List?)?.cast<String>()
        ..season = n[0]
        ..week = n[1]
        ..slots = n[2]
        ..questions = n[3]
        ..respect = n[4]
        ..stage = JuryStage.values.byName(j['stage'] as String)
        ..line = l('line')
        ..team = l('team')
        ..known = (j['known'] as List).cast<String>()
        ..event = j['event'] as String?
        ..seen = (j['seen'] as List).cast<String>().toList()
        ..bands = [
          for (final b in j['bands'] as List)
            JuryBand.fromJson(b as List<dynamic>)
        ];
    } catch (_) {
      return null;
    }
  }
}

class JuryChoice {
  final String label, text;
  final int mood, all, skill, respect; // skill: en iyi yeteneğine
  const JuryChoice(this.label, this.text,
      {this.mood = 0, this.all = 0, this.skill = 0, this.respect = 0});
}

class JuryEvent {
  final String key, title, text;
  final List<JuryChoice> choices;
  const JuryEvent(this.key, this.title, this.text, this.choices);
}

/// {a} olayın adayı, {b} başka bir aday, {n} sensin.
const List<JuryEvent> kJuryEvents = [
  JuryEvent(
      'taklit',
      'Aynadaki sen',
      '{a} aynanın karşısında senin eski dansını yapıyor. Hatasıyla birlikte.',
      [
        JuryChoice('"O hatayı ben de sevmezdim"',
            'Birlikte düzelttiniz. Yıllar sonra o adımı ilk kez doğru yaptın.',
            skill: 5, mood: 6),
        JuryChoice('"Bana benzeme"',
            '{a} durdu. Ertesi gün getirdiği dans kimseye benzemiyordu.',
            skill: 8, mood: -6),
      ]),
  JuryEvent('valiz', 'Kapıdaki valiz',
      'Sabaha karşı {a} elinde valizle kapıda. "Ben bunu yapamıyorum."', [
    JuryChoice('Kendi valizini anlat',
        'Senin valizin de o kapıda durmuştu. {a} fermuarı kapattı ve odasına döndü.',
        mood: 22),
    JuryChoice('"Sabah konuşalım, şimdi uyu"',
        'Sabah valiz yine kapıdaydı ama {a} provadaydı.',
        mood: 10),
  ]),
  JuryEvent('kavga', 'Aynı nakarat',
      '{a} ve {b} aynı bölümü istiyor. İkisi de sana bakıyor.', [
    JuryChoice(
        'İkisine de söylet', 'İki ses üst üste geldi. Bölüm artık ikisinin.',
        all: 5, skill: 2),
    JuryChoice('{a} söylesin', '{b} başını salladı ama gözlerini kaçırdı.',
        mood: 10, all: -4, skill: 3),
  ]),
  JuryEvent(
      'basin',
      'Başlık',
      'Gazete: "{n} artık seçemiyor." Öğrencilerin gazeteyi senden saklamaya çalışıyor.',
      [
        JuryChoice('Gazeteyi duvara as',
            'Altına herkes bir satır yazdı. En güzeli {a} yazdı.',
            all: 6, respect: 3),
        JuryChoice('Yanıt ver', 'Tek cümle yazdın: "Final gecesi görüşürüz."',
            respect: 7, all: -2),
      ]),
  JuryEvent('ses', 'Kısılan ses',
      'Prova sırasında {a} birden sustu. Sesi yok. Final üç hafta sonra.', [
    JuryChoice('Bir hafta sustur',
        'Bir hafta kâğıda yazarak konuştu. Döndüğünde sesi daha temizdi.',
        mood: -4, skill: 7),
    JuryChoice('Hafif çalıştır', 'Fısıltıyla çalıştı. İnat, bir yetenektir.',
        skill: 2, mood: 4),
  ]),
  JuryEvent('aile', 'Ön sıradaki baba',
      '{a} babasını çağırmış. Babası kapıda: "Bu iş meslek mi?"', [
    JuryChoice('"Oturun, izleyin"',
        'Şarkı bitince kimse konuşmadı. Sonra babası ayağa kalkıp alkışladı.',
        mood: 20),
    JuryChoice('"Benim annem de sormuştu"',
        'Uzun uzun konuştunuz. Çıkarken elini sıktı.',
        mood: 12, respect: 3),
  ]),
  JuryEvent('teklif', 'Fısıldayan zarf',
      'Bir yapımcı sana zarf uzattı: "{b} finale kalsın, gerisi sizin."', [
    JuryChoice('Zarfı kameraya göster', 'Salon ayağa kalktı. Zarf hâlâ müzede.',
        respect: 12),
    JuryChoice('Zarfı geri it', 'Kimse duymadı. Sen duydun, yetti.',
        respect: 4, all: 2),
  ]),
  JuryEvent(
      'gece',
      'Mutfakta ışık',
      'Gece üçte mutfakta altı kişi makarna yapıyor. {a} bir tabak da sana uzattı.',
      [
        JuryChoice(
            'Otur', 'Makarna kötüydü. O masayı ömürleri boyunca anlatacaklar.',
            all: 9),
        JuryChoice('"Yarın sekizde prova"',
            'Işık söndü, fısıltı sürdü. Sekizde hepsi oradaydı.',
            skill: 3, all: -3),
      ]),
];

const _tales = [
  'Üç şehir değiştirmiş, hepsinde seçmelere girmiş. Bu dördüncü.',
  'Annesi çamaşırhanede çalışıyor. Şarkıları makine sesine göre yazıyor.',
  'İlk kez sahneye çıkıyor. Ayakkabıları ödünç.',
  'Okul korosundan atılmış: "Sesin çok fazla duyuluyor."',
  'Kardeşini büyütmüş. Provaya onu da getiriyor.',
  'Bir kulağı az duyuyor. Ritmi yerden, ayaklarıyla alıyor.',
  'Beş yıl balık halinde bağırmış. Mikrofona ihtiyacı yok.',
  'Bir önceki sezon elenmiş. Aynı gün yeniden çalışmaya başlamış.',
  'Senin ilk konserindeydi. Bileti hâlâ cüzdanında.',
  'Konuşurken kekeliyor, rap yaparken hiç.',
];
const _names = [
  'Asu', 'Beril', 'Cemre', 'Dila', 'Elif', 'Feris', 'Güneş', 'Hazan', 'Ida', //
  'Jale', 'Kumsal', 'Leman', 'Maya', 'Nehir', 'Oya', 'Pera', 'Rana', 'Sahra',
  'Toprak', 'Umay', 'Vera', 'Yaren', 'Zümra', 'Arya', 'Bade', 'Çağla',
];

class JuryGame {
  final JuryState s;
  final Random _rng;
  JuryGame(this.s, [Random? rng]) : _rng = rng ?? Random();

  static const int teamSize = 5, lineSize = 12, weeks = 6;

  /// Biten kariyerden jüri koltuğuna.
  factory JuryGame.retire(SoloState old, [Random? rng]) {
    final g = JuryGame(
        JuryState(old.name, old.portrait, old.best)
          ..look = old.look
          ..respect = (40 + old.awards.length * 2).clamp(40, 80)
          ..known = [
            for (final p in old.cast)
              if (p.tie == 'kardes' || p.tie == 'cocukluk' || p.tie == 'kurs')
                '${p.name}|${p.face}'
          ],
        rng);
    g._openLine();
    return g;
  }

  void _openLine() {
    final names = _names.where((n) => n != s.name).toList()..shuffle(_rng);
    final faces = [
      for (var f = 1; f <= 60; f++)
        if (f != s.portrait) f
    ]..shuffle(_rng);
    final tales = [..._tales]..shuffle(_rng);
    Rookie make(int i, [String? who]) {
      final star = Skill.values[_rng.nextInt(3)];
      final w = who?.split('|');
      return Rookie(
          w?.first ?? names[i],
          w == null ? faces[i] : int.parse(w[1]),
          w == null
              ? tales[i % tales.length]
              : 'Seni uzun zamandır tanıyor. Formda "torpil" kutusuna kocaman bir çarpı koymuş.',
          2 + _rng.nextInt(7),
          {
            for (final k in Skill.values)
              k: (k == star ? 48 : 26) + _rng.nextInt(26)
          },
          known: w != null);
    }

    // Tanıdığın biri her sezon değil, sırayla gelir.
    final guest = s.known.length >= s.season ? s.known[s.season - 1] : null;
    s
      ..stage = JuryStage.secme
      ..questions = 4
      ..team = []
      ..line = [
        for (var i = 0; i < lineSize; i++)
          make(i, i == 3 && guest != null ? guest : null)
      ];
  }

  Rookie get now => s.line.first;

  /// Jürinin gördüğü: kendi alanında net, ötekilerde bulanık.
  String read(Rookie r, Skill k) {
    final v = r.skills[k]!;
    if (k == s.eye || r.asked) {
      return v >= 62
          ? 'çok iyi'
          : v >= 48
              ? 'iyi'
              : v >= 36
                  ? 'orta'
                  : 'zayıf';
    }
    return v >= 52 ? 'umut veriyor' : 'emin değilsin';
  }

  String promiseOf(Rookie r) => !r.asked
      ? '?'
      : r.promise >= 7
          ? 'çok hızlı öğrenir'
          : r.promise >= 4
              ? 'çalışınca öğrenir'
              : 'ağır ilerler';

  bool ask() {
    if (s.questions < 1 || now.asked) return false;
    s.questions--;
    now.asked = true;
    return true;
  }

  /// Kalanlar kadroya ancak yetiyorsa hayır denemez.
  bool get mustTake => s.line.length <= teamSize - s.team.length;

  /// Büyük Evet ya da Büyük Hayır. Kadro dolunca eğitim başlar.
  void judge(bool yes) {
    if (s.stage != JuryStage.secme || s.line.isEmpty) return;
    final r = s.line.removeAt(0);
    if (yes || s.line.length < teamSize - s.team.length) {
      s.team.add(r);
    }
    if (s.team.length == teamSize) {
      s
        ..line = []
        ..stage = JuryStage.egitim
        ..week = 1
        ..slots = 2;
    }
  }

  String teach(Rookie r, Skill k) {
    if (s.slots < 1 || s.event != null) return 'Bu hafta doldu.';
    s.slots--;
    // Kendi alanında daha iyi öğretirsin; morali düşük öğrenci zor öğrenir.
    final up = max(
        1,
        ((r.promise + 3 + (k == s.eye ? 3 : 0)) *
                (.5 + r.mood / 120) *
                (r.skills[k]! > 80 ? .5 : 1))
            .round());
    r.skills[k] = min(98, r.skills[k]! + up);
    r.mood = max(0, r.mood - 5);
    return '${r.name}: ${k.label} +$up.';
  }

  String talk(Rookie r) {
    if (s.slots < 1 || s.event != null) return 'Bu hafta doldu.';
    s.slots--;
    r.mood = min(100, r.mood + 18);
    return '${r.name} ile çay içtiniz. Morali yükseldi.';
  }

  JuryEvent? get event =>
      kJuryEvents.where((e) => e.key == s.event).firstOrNull;
  Rookie get _a => s.team[s.week % s.team.length];
  Rookie get _b => s.team[(s.week + 2) % s.team.length];
  int get faceOfEvent => _a.face;
  String fill(String t) => t
      .replaceAll('{a}', _a.name)
      .replaceAll('{b}', _b.name)
      .replaceAll('{n}', s.name);

  String choose(int i) {
    final c = event!.choices[i], a = _a;
    final text = fill(c.text);
    s.event = null;
    a
      ..mood = (a.mood + c.mood).clamp(0, 100)
      ..skills[a.best] = min(98, a.skills[a.best]! + c.skill);
    for (final r in s.team) {
      r.mood = (r.mood + c.all).clamp(0, 100);
    }
    s.respect = (s.respect + c.respect).clamp(0, 100);
    return text;
  }

  void endWeek() {
    if (s.stage != JuryStage.egitim || s.event != null) return;
    s
      ..week += 1
      ..slots = 2;
    for (final r in s.team) {
      r.mood = max(10, r.mood - 3);
      r.skills[r.best] = min(98, r.skills[r.best]! + 1);
    }
    if (s.week > weeks) {
      s.stage = JuryStage.son;
      return;
    }
    var pool = kJuryEvents.where((e) => !s.seen.contains(e.key)).toList();
    if (pool.isEmpty) {
      s.seen = [];
      pool = [...kJuryEvents];
    }
    final e = pool[_rng.nextInt(pool.length)];
    s
      ..event = e.key
      ..seen = [...s.seen, e.key];
  }

  /// Üç yetenek de temsil ediliyorsa grup dengelidir.
  bool get balanced => s.team.map((r) => r.best).toSet().length == 3;

  double get power =>
      s.team.fold(0.0, (t, r) => t + r.power) / teamSize +
      (balanced ? 6 : 0) +
      s.respect * .05;

  /// Final gecesi: grubun ilk şarkısının listedeki yeri.
  JuryBand debut(String name) {
    final pos = ((84 - power) * 1.5 + _rng.nextInt(9) - 4).round().clamp(1, 60);
    final b = JuryBand(name, pos, [for (final r in s.team) r.name],
        [for (final r in s.team) r.face]);
    s
      ..bands = [...s.bands, b]
      ..respect = (s.respect +
              (pos <= 5
                  ? 14
                  : pos <= 20
                      ? 6
                      : pos <= 40
                          ? -2
                          : -8))
          .clamp(0, 100)
      ..season += 1
      ..line = []
      ..team = [];
    _openLine();
    return b;
  }

  String get title => s.respect >= 85
      ? 'Yıldız yapan kişi'
      : s.respect >= 65
          ? 'Efsane jüri'
          : s.respect >= 40
              ? 'Saygın jüri'
              : 'Tartışılan jüri';
}

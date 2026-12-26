import 'dart:math';

import '../../pixel/gorunus.dart';
import 'solo_career_events.dart';
import 'solo_cast_events.dart';
import 'solo_course.dart';
import 'solo_events.dart';
import 'solo_home.dart';
import 'solo_lyrics.dart';
import 'solo_messages.dart';
import 'solo_people.dart';
import 'solo_road_events.dart';
import 'solo_state.dart';

part 'solo_band.dart';
part 'solo_career.dart';
part 'solo_cast.dart';
part 'solo_clip.dart';
part 'solo_club.dart';
part 'solo_family.dart';
part 'solo_style.dart';
part 'solo_fame.dart';
part 'solo_foe.dart';
part 'solo_health.dart';
part 'solo_house.dart';
part 'solo_invest.dart';
part 'solo_life.dart';
part 'solo_music.dart';
part 'solo_phone.dart';
part 'solo_places.dart';
part 'solo_secret.dart';
part 'solo_memory.dart';
part 'solo_social.dart';
part 'solo_tour.dart';
part 'solo_season.dart';

/// Haftalık etkinlikler. [place] sahnede gösterilen oda.
enum SoloAction {
  vokal('Vokal dersi', 'prova', 20, 300),
  dans('Dans dersi', 'prova', 24, 300),
  rap('Rap dersi', 'studyo', 20, 300),
  evde('Evde çalış', 'ev', 14, 0),
  is_('Kafede çalış', 'kafe', 22, 0),
  sosyal('Video çek', 'ev', 12, 0),
  arkadas('Arkadaşla buluş', 'kafe', 6, 100),
  dinlen('Dinlen', 'ev', 0, 0),
  beste('Şarkı yaz', 'studyo', 14, 0),
  yardim('Adaylara yardım et', 'prova', 14, 0),
  grup('Grupla vakit geçir', 'yatakhane', 8, 0),
  fan('Fan buluşması', 'sahne', 18, 0),
  reklam('Reklam çekimi', 'studyo', 20, 0);

  const SoloAction(this.label, this.place, this.energy, this.cost);
  final String label, place;
  final int energy, cost;
}

/// Jürinin sevdiği tavırlar.
enum Trait { azim, takim, cesaret, duygu }

class Agency {
  final String key, name, looksFor;
  final Map<Skill, double> weights;
  final int bar; // seçme barajı
  final Trait likes, dislikes;
  const Agency(this.key, this.name, this.looksFor, this.weights, this.bar,
      this.likes, this.dislikes);
}

const List<Agency> kAgencies = [
  Agency(
      'kozmik',
      'Kozmik',
      'Rap ve cesaret. Uslu cevapları sevmezler.',
      {Skill.rap: .7, Skill.dans: .2, Skill.vokal: .1},
      50,
      Trait.cesaret,
      Trait.takim),
  Agency(
      'gece_sefasi',
      'Gece Sefası',
      'Güçlü vokal ve samimiyet. Ezber cevap istemezler.',
      {Skill.vokal: .8, Skill.dans: .1, Skill.rap: .1},
      54,
      Trait.duygu,
      Trait.azim),
  Agency(
      'neon_kugu',
      'Neon Kuğu',
      'Kusursuz dans ve takım ruhu. Tek başına parlayana göre değil.',
      {Skill.dans: .7, Skill.vokal: .2, Skill.rap: .1},
      57,
      Trait.takim,
      Trait.cesaret),
  Agency(
      'manifesto',
      'Manifesto',
      'Her alanda iyi, çok çalışkan adaylar. En zor kapı.',
      {Skill.vokal: .34, Skill.dans: .33, Skill.rap: .33},
      61,
      Trait.azim,
      Trait.duygu),
];
Agency agencyOf(String key) => kAgencies.firstWhere((a) => a.key == key);

class JuryQuestion {
  final String text;
  final List<(String, Trait)> answers;
  const JuryQuestion(this.text, this.answers);
}

const List<JuryQuestion> kJuryQuestions = [
  JuryQuestion('Neden seni seçelim?', [
    ('Her sabah altıda provadayım, bir gün bile kaçırmadım.', Trait.azim),
    ('Çünkü beni izlemeden günü kapatamayacaksınız.', Trait.cesaret),
    ('Şarkı söylerken kendim olabiliyorum. Hepsi bu.', Trait.duygu),
  ]),
  JuryQuestion('Grupta biri adımları kaçırıyor. Ne yaparsın?', [
    ('Provadan sonra kalır, birlikte çalışırım.', Trait.takim),
    ('Ona göre daha sıkı bir program çıkarırım.', Trait.azim),
    ('Hatayı gösterişe çevirir, dansı değiştiririm.', Trait.cesaret),
  ]),
  JuryQuestion('Sahnede en büyük hatan neydi?', [
    ('Sözleri unuttum ve ağladım. Seyirci benimle söyledi.', Trait.duygu),
    ('Düştüm, kalktım, sonra yüz kez aynı adımı çalıştım.', Trait.azim),
    ('Arkadaşım elimden tuttu, birlikte bitirdik.', Trait.takim),
  ]),
  JuryQuestion('Beş yıl sonra neredesin?', [
    ('Dolu bir stadyumda, en önde.', Trait.cesaret),
    ('Aynı grupla, aynı kuliste.', Trait.takim),
    ('Bugünkünden iki kat daha iyi bir yerde.', Trait.azim),
  ]),
  JuryQuestion('Bize kendini tek cümleyle anlat.', [
    ('Kalabalıkta susan, sahnede konuşan biriyim.', Trait.duygu),
    ('Kuralları öğrenirim, sonra yenilerini yazarım.', Trait.cesaret),
    ('Yanımdakini parlatmayı severim.', Trait.takim),
  ]),
  JuryQuestion('Kötü bir yorum okudun. Tepkin?', [
    ('Haklıysa çalışırım, değilse geçerim.', Trait.azim),
    ('Üzülürüm. Sonra bunu bir şarkıya koyarım.', Trait.duygu),
    ('Sahnede cevap veririm.', Trait.cesaret),
  ]),
  JuryQuestion('Solo mu, grup mu?', [
    ('Grup. Alkış paylaşınca büyüyor.', Trait.takim),
    ('İkisi de. Neden seçeyim?', Trait.cesaret),
    ('Nerede içten söyleyebiliyorsam orası.', Trait.duygu),
  ]),
];

class SoloGame {
  final SoloState s;
  final Random _rng;
  SoloGame(this.s, [Random? rng]) : _rng = rng ?? Random();

  static const int evalEvery = 4;
  static const List<int> cuts = [8, 6, 5]; // değerlendirmeden sonra kalanlar
  static const _names = [
    'Ela', 'Mira', 'Defne', 'Naz', 'Lina', 'Asya', 'Duru', 'Beren', //
    'İpek', 'Rüya', 'Selin', 'Derin', 'Melis', 'Arya', 'Nehir', 'Ada',
  ];

  /// Yeni aday: arkadaş ve rakip de burada belirlenir.
  factory SoloGame.start(
      {required String name,
      required int portrait,
      required Skill strength,
      required Weakness weakness,
      String course = 'dans',
      Random? rng}) {
    final r = rng ?? Random();
    final clean = name.trim().isEmpty ? 'Yıldız' : name.trim();
    final s = SoloState(
        name: clean,
        portrait: portrait,
        strength: strength,
        weakness: weakness);
    final names = _names.where((n) => n != clean).toList()..shuffle(r);
    final faces = [
      for (var i = 1; i <= 60; i++)
        if (i != portrait) i
    ]..shuffle(r);
    s
      ..friend = names[0]
      ..rival = names[1]
      ..friendPortrait = faces[0]
      ..rivalPortrait = faces[1]
      ..flags.add('kurs:$course');
    final meet = kMeetings[r.nextInt(kMeetings.length)].key;
    s
      ..event = meet
      ..seen = {meet};
    return SoloGame(s, r);
  }

  int get hard => s.level.index;

  /// Ün büyüdükçe masraf da büyür (menajer modundaki takipçi çarpanı).
  double get costMult => (1 + s.fans / 450000).clamp(1.0, 5.0);
  int priced(int base) => (base * costMult / 10).round() * 10;
  int get coachWage => priced(SoloCoach.wage);
  int get crewWage => priced(kCrewWage);
  bool get trainee => s.phase == SoloPhase.stajyer;
  bool get career => s.phase == SoloPhase.kariyer;

  List<SoloAction> get actions => career
      ? [
          SoloAction.vokal, SoloAction.dans, SoloAction.rap, //
          SoloAction.beste, SoloAction.sosyal, SoloAction.fan,
          s.fans < adFans ? SoloAction.is_ : SoloAction.reklam,
          s.path == SoloPath.solo ? SoloAction.arkadas : SoloAction.grup,
          SoloAction.evde, SoloAction.dinlen,
        ]
      : trainee
          ? const [
              SoloAction.vokal, SoloAction.dans, SoloAction.rap, //
              SoloAction.beste, SoloAction.yardim, SoloAction.sosyal,
              SoloAction.arkadas, SoloAction.dinlen,
            ]
          : const [
              SoloAction.vokal, SoloAction.dans, SoloAction.rap, //
              SoloAction.evde, SoloAction.is_, SoloAction.sosyal,
              SoloAction.arkadas, SoloAction.dinlen,
            ];

  int energyCost(SoloAction a) =>
      a.energy + (s.weakness == Weakness.yorgun && a.energy > 0 ? 4 : 0);
  // Stajyerlikte ve kariyerde dersleri ajans karşılar.
  int cost(SoloAction a) =>
      trainee || career && a != SoloAction.arkadas ? 0 : a.cost;

  /// Yapılamıyorsa nedeni.
  String? blocked(SoloAction a) {
    if (s.event != null || s.pending.isNotEmpty) {
      return 'Önce seni bekleyen olaya karar ver.';
    }
    if (s.evaluationDue) return 'Değerlendirme günü geldi.';
    if (s.slots <= 0) return 'Bu hafta doldu. Haftayı bitir.';
    final ill = ailment;
    if (ill != null && ill.stops(a)) return '${ill.label}: ${ill.hint}.';
    if (s.energy < energyCost(a)) return 'Bunun için fazla yorgunsun. Dinlen.';
    if (a == SoloAction.reklam && s.used.contains('reklam')) {
      return 'Bu dönem reklam çektin. Yeni teklif bekle.';
    }
    // Borçluyken de ücretsiz işler yapılabilir.
    if (cost(a) > 0 && s.money < cost(a)) {
      return 'Paran yetmiyor. Kafede çalışabilirsin.';
    }
    return null;
  }

  int _learn(Skill k, double base0) {
    final base = (s.coaches.contains(k.name) ? base0 * 1.4 : base0) *
        lessonFreshness(k);
    final now = s.skills[k]!;
    final talent = k == s.strength ? 1.25 : 1.0;
    final spirit = s.mood < 30
        ? .6
        : s.mood > 75
            ? 1.15
            : 1.0;
    final gain = max(1,
        (base * talent * spirit * (1 - now / 135) + _rng.nextDouble()).round());
    s.skills[k] = min(100, now + gain);
    return s.skills[k]! - now;
  }

  /// Etkinliği yapar; oyuncuya gösterilecek özeti döndürür.
  String act(SoloAction a) {
    final why = blocked(a);
    if (why != null) return why;
    final before = (s.energy, s.mood, s.money);
    s.slots--;
    s.energy -= energyCost(a);
    s.money -= cost(a);
    s.lastPlace = trainee && a.place == 'ev' ? 'yatakhane' : a.place;
    if (a == SoloAction.grup || a == SoloAction.arkadas) _goOut();
    if (a == SoloAction.is_) s.last['mekan'] = 0;
    final out = <String>[];
    Skill? skill;
    var base = trainee ? 6.0 : 5.2;
    switch (a) {
      case SoloAction.vokal:
        skill = Skill.vokal;
      case SoloAction.dans:
        skill = Skill.dans;
      case SoloAction.rap:
        skill = Skill.rap;
      case SoloAction.evde:
        skill = s.best;
        base = s.items.contains('ayna') ? 3.0 : 2.4;
      case SoloAction.is_:
        s.money += 750;
        s.mood -= 4;
      case SoloAction.sosyal:
        final cam = s.items.contains('yayin') ? 1.3 : 1.0;
        final own = career ? 6 * sqrt(s.fans).round() : s.fans ~/ 8;
        final f = ((40 + s.charm * 6 + own + _rng.nextInt(120)) * cam).round();
        s.fans += f;
        s.charm = min(100, s.charm + 2);
        out.add('Takipçi +$f');
        out.add('Karizma +2');
      case SoloAction.arkadas:
        s.mood += 12;
        s.bond = min(100, s.bond + 8);
        _met('friend');
        out.add('${s.friend} ile bağın güçlendi');
      case SoloAction.dinlen:
        s.energy += 38;
        s.mood += 5;
      case SoloAction.beste:
        s.song += 6 + _rng.nextInt(4) + (s.items.contains('klavye') ? 3 : 0);
        s.mood += 3;
        out.add('Şarkı defteri doluyor (${s.song})');
      case SoloAction.yardim:
        s.lead += 7 + _rng.nextInt(3);
        s.charm = min(100, s.charm + 1);
        out.add('Adaylar sana güveniyor (${s.lead})');
      case SoloAction.grup:
        for (final p in s.mates) {
          _addRel(keyOf(s, p.name), 6);
        }
        _metAll();
        s.mood += 9;
        out.add('Grup uyumu ${harmonyOf(s)}');
      case SoloAction.fan:
        final f = 150 + 9 * sqrt(s.fans).round() + _rng.nextInt(150);
        s.fans += f;
        s.mood += 4;
        _addRel('hayran', 6);
        out.add('Takipçi +$f');
      case SoloAction.reklam:
        s.used.add('reklam');
        s.money += adPay;
        s.mood -= 3;
    }
    if (skill != null) {
      out.add('${skill.label} +${_learn(skill, base)}');
      s.mood -= 1;
    }
    _wear(a);
    _clamp();
    void diff(String n, int d) {
      if (d != 0) out.add('$n ${d > 0 ? '+' : '−'}${d.abs()}');
    }

    diff('Enerji', s.energy - before.$1);
    diff('Moral', s.mood - before.$2);
    diff('Para', s.money - before.$3);
    return out.join(' · ');
  }

  void _clamp() {
    s
      ..energy = s.energy.clamp(0, 100)
      ..mood = s.mood.clamp(0, 100)
      ..charm = s.charm.clamp(0, 100)
      ..bond = s.bond.clamp(0, 100)
      ..fear = s.fear.clamp(0, 100)
      ..fans = max(0, s.fans)
      ..lead = max(0, s.lead)
      ..song = max(0, s.song)
      ..image = s.image.clamp(0, 100);
  }

  /// Haftayı kapatır. Dönen notlar oyuncuya gösterilir.
  List<String> endWeek() {
    if (s.event != null ||
        s.evaluationDue ||
        s.pending.isNotEmpty ||
        s.phase == SoloPhase.son) {
      return const [];
    }
    if (career) return _endTurn();
    final notes = <String>[];
    healthTurn(notes);
    s.week++;
    s.energy += 22 + s.slots * 8; // boş zaman da dinlendirir
    s.slots = SoloState.weekSlots;
    s.used.clear();
    _fadeRelations();
    s.caffeine = max(0, s.caffeine - 1);
    _feed();
    _phone();
    if (!trainee) s.mood += min(5, comfortOf(s) ~/ 4);
    if (trainee) {
      s.traineeWeek++;
      for (final p in s.peers.where((p) => !p.out)) {
        p.score += 2.9 + _rng.nextDouble() * 1.8;
      }
      if (timed
          ? SoloSeason.campEvals.contains(s.traineeWeek)
          : s.traineeWeek % evalEvery == 0) {
        _drawMission();
        notes.add('Değerlendirme günü geldi!');
      }
    } else {
      final rent = priced(kHomes[s.home].rent);
      s.money -= rent;
      notes.add('Kira ve yol: −$rent₺');
      _maybeEvicted(notes);
      if (s.money < 0) {
        s.mood -= 10;
        notes.add('Borç içindesin, bu seni üzüyor.');
      }
    }
    _seasonTurn(notes);
    if (s.phase == SoloPhase.son) return notes;
    _clamp();
    if (!s.evaluationDue) {
      _maybeOffer();
      if (s.pending.isEmpty) _maybeEvent();
    }
    return notes;
  }

  static final _own = RegExp(r'^(k|ask|ex|tk|aile|kulup)_');

  void _maybeEvent() {
    final pool = [
      for (final e in career ? kCareerEvents : kSoloEvents)
        if (career
            // Geçmişinden gelen her an bir kez yaşanır.
            ? s.turn - (s.last[e.key] ?? -9999) >=
                    (e.key.startsWith('k_') ? 999 : 44) &&
                e.when(s) &&
                s.fans >= (kMinFans[e.key] ?? 0)
            : !s.seen.contains(e.key) && e.when(s))
          if (!s.flags.contains('anne_yok') || !e.key.startsWith('anne_')) e
    ];
    if (pool.isEmpty) return;
    final urgent = pool.where((e) => e.urgent).toList();
    final sudden = pool.where((e) => e.sudden).toList();
    // Ev halleri ayrı kuradan gelir; öteki olayları seyreltmez.
    final home = pool.where((e) => e.key.startsWith('ge_')).toList();
    final calm =
        pool.where((e) => !e.sudden && !e.key.startsWith('ge_')).toList();
    final shock = sudden.isNotEmpty && _rng.nextDouble() < .1;
    if (urgent.isEmpty && !shock) {
      if (calm.isEmpty || _rng.nextDouble() > (career ? .72 : .6)) return;
    }
    // Kendi hikâyesindeki insanlar sıradan olaylara karışıp kaybolmasın.
    final own = calm.where((e) => _own.hasMatch(e.key)).toList();
    // Sağlıksız ilişki kendini sık sık hatırlatır; hikâyesi yarım kalmaz.
    final hurt = calm.where((e) => e.key.startsWith('tk_')).toList();
    final from = urgent.isNotEmpty
        ? urgent
        : shock
            ? sudden
            : home.isNotEmpty && _rng.nextDouble() < .16
                ? home
                : hurt.isNotEmpty && _rng.nextDouble() < .5
                    ? hurt
                    : career && own.isNotEmpty && _rng.nextDouble() < .45
                        ? own
                        : calm;
    // Uzun süredir görülmeyenler önce gelir.
    final fresh = from.where((e) => !s.last.containsKey(e.key)).toList();
    final list = career && fresh.isNotEmpty ? fresh : from;
    final e = list[_rng.nextInt(list.length)];
    s.event = e.key;
    career ? s.last[e.key] = s.turn : s.seen.add(e.key);
    if (e.key.startsWith('k_')) s.kisi = personOf(s, e.key.split('_')[1])?.name;
    _castEvent(e);
  }

  SoloEvent? get event => s.event == null ? null : soloEventOf(s.event!);

  String get courseKey {
    final k = s.flags
        .firstWhere((f) => f.startsWith('kurs:'), orElse: () => 'kurs:dans')
        .substring(5);
    return kCourses.containsKey(k) ? k : 'dans';
  }

  String get courseName => kCourses[courseKey]!;

  String fill(String t) => t
      .replaceAll('{kurs}', courseName)
      .replaceAll('{name}', s.name)
      .replaceAll('{friend}', s.friend)
      .replaceAll('{rival}', s.rival)
      .replaceAll('{mate}', s.who ?? s.friend)
      .replaceAll('{mate2}', s.who2 ?? s.rival)
      .replaceAll('{group}', s.group)
      .replaceAll('{demo}', s.demo ?? 'Demo')
      .replaceAll('{partner}', s.partner ?? 'Rüzgâr')
      .replaceAll('{club}', s.club ?? 'Kulübün')
      .replaceAll('{kisi}', s.kisi ?? '')
      .replaceAll('{ex}', s.ex ?? s.partner ?? '')
      .replaceAll('{foegroup}', s.foe?.group ?? 'Kozmik')
      .replaceAll('{star}', s.star ?? 'Pelin')
      .replaceAll(
          '{agency}', s.agency == null ? 'ajans' : agencyOf(s.agency!).name);

  /// Olay seçimi; sonuç metnini ve etkileri döndürür.
  ({String text, String effects})? choose(int i, {double? duel}) {
    final e = event;
    if (e == null || i < 0 || i >= e.choices.length) return null;
    final c = e.choices[i];
    if (s.money < -c.fx.money && c.fx.money < 0) return null;
    s.event = null;
    _diarize(e, c);
    final ok = c.duel && duel != null && duel >= 0
        ? duel > .5
        : c.chance >= 1 || _rng.nextDouble() < c.chance;
    final parts = <String>[];
    void ch(String n, int v) {
      if (v != 0) parts.add('$n ${v > 0 ? '+' : '−'}${v.abs()}');
    }

    final f = ok ? c.fx : c.badFx!;
    // Basınla arası iyi olanın imajı daha az yıpranır.
    final img =
        f.image < 0 && relationOf(s, 'basin') >= 60 ? f.image ~/ 2 : f.image;
    s
      ..energy += f.energy
      ..mood += f.mood
      ..money += f.money
      ..charm += f.charm
      ..fans += f.fans
      ..bond += f.bond
      ..lead += f.lead
      ..song += f.song
      ..fear += f.fear
      ..image += img;
    f.rel.forEach(_eventRel);
    final k = f.skill == null ? null : (f.onBest ? s.best : s.strength);
    if (k != null) {
      s.skills[k] = min(100, s.skills[k]! + f.skill!);
      ch(k.label, f.skill!);
    }
    ch('Enerji', f.energy);
    ch('Moral', f.mood);
    ch('Para', f.money);
    ch('Karizma', f.charm);
    ch('Takipçi', f.fans);
    ch('Dostluk', f.bond);
    ch('Liderlik', f.lead);
    ch('Beste', f.song);
    ch('İmaj', img);
    f.rel.forEach((k, v) => ch(relLabel(k), v));
    if (f.fear < 0) parts.add('${s.weakness.label} azaldı');
    final text = fill(ok ? c.outcome : c.bad!);
    final flag = ok ? c.flag : c.badFlag;
    if (flag != null) _applyFlag(flag);
    _buzzAfter(fill(e.title), img);
    if (c.ending != null) _finish(c.ending!);
    _clamp();
    return (text: text, effects: parts.join(' · '));
  }

  bool canChoose(SoloChoice c) => c.fx.money >= 0 || s.money >= -c.fx.money;

  /// Düelloda rakibin gücü, 0..1. Zorluk da ekler.
  double duelPower(String name) {
    final p = s.peers.where((p) => p.name == name);
    return _power(p.isEmpty ? 55 : p.first.score);
  }

  double _power(num skill) => (skill / 100 + hard * .1).clamp(.2, .95);
  double get foeDancePower => _power(foeSkill(Skill.dans));

  // ── Seçme ──

  static const int auditionEnergy = 25;

  String? auditionBlocked(Agency a) {
    if (s.phase != SoloPhase.hazirlik) return 'Zaten bir ajanstasın.';
    if (s.event != null) return 'Önce seni bekleyen olaya karar ver.';
    final closed = seasonAuditionBlock(a);
    if (closed != null) return closed;
    final wait = timed ? 0 : (s.cooldown[a.key] ?? 0) - s.week;
    if (wait > 0) return '$wait hafta sonra yeniden başvurabilirsin.';
    if (s.slots < 2) return 'Seçme için haftada 2 boş zaman gerekir.';
    if (s.energy < auditionEnergy) return 'Seçmeye böyle yorgun gidilmez.';
    return null;
  }

  double skillFor(Agency a) =>
      a.weights.entries.fold(0, (t, e) => t + s.skills[e.key]! * e.value);

  List<JuryQuestion> questions() =>
      ([...kJuryQuestions]..shuffle(_rng)).take(3).toList();

  int answerPoints(Agency a, Trait t) => t == a.likes
      ? 1
      : t == a.dislikes
          ? 0
          : 1;

  /// [performance] 0..1; -1 ise ritim oyunu geçilmiştir.
  double performanceOf(double performance, Agency a) =>
      performance < 0 ? (skillFor(a) / 130).clamp(0.0, .6) : performance;

  double scoreFor(Agency a, double performance, int answers) {
    final stageFear = s.weakness == Weakness.sahne ? s.fear * .1 : 0;
    final shy = s.weakness == Weakness.utangac ? s.fear * .08 : 0;
    return skillFor(a) * .72 +
        performanceOf(performance, a) * 20 +
        answers * 2 +
        s.charm * .1 +
        stagePoints +
        (s.mood - 50) * .06 -
        stageFear -
        shy;
  }

  /// Oyuncunun önceden görebileceği kaba tahmin.
  String chanceLabel(Agency a) {
    final d = scoreFor(a, .6, 3) - a.bar - hard * 2;
    return d >= 5
        ? 'Hazırsın'
        : d >= -2
            ? 'Olabilir'
            : d >= -9
                ? 'Zor'
                : 'Henüz erken';
  }

  /// Seçmeyi sonuçlandırır. Kaybetmek de deneyim kazandırır.
  ({bool passed, String feedback}) audition(
      Agency a, double performance, int answers) {
    final score = scoreFor(a, performance, answers);
    s
      ..slots -= 2
      ..energy -= auditionEnergy
      ..auditions += 1
      ..fear -= 10
      ..lastPlace = 'sahne';
    if (timed) s.flags.add('secme:${a.key}');
    if (score >= a.bar + hard * 2 + (timed && seasonNo > 1 ? 3 : 0)) {
      _enter(a);
      _snap('kabul_${a.key}', '${a.name} kapıyı açtı', 'yatakhane');
      _clamp();
      return (
        passed: true,
        feedback: '${a.name} ajansından aradılar: "Pazartesi bavulunla gel."'
      );
    }
    s
      ..mood -= 8
      ..cooldown[a.key] = s.week + 4;
    final weak = a.weights.entries
        .where((e) => e.value >= .3)
        .map((e) => e.key)
        .reduce((x, y) => s.skills[y]! < s.skills[x]! ? y : x);
    final why = skillFor(a) * .72 < a.bar * .6
        ? '${weak.label} yeteneğin henüz yeterli değil.'
        : performanceOf(performance, a) < .5
            ? 'Performansın tutuktu. Ritmi biraz daha çalış.'
            : answers < 3
                ? 'Cevapların bizi ikna etmedi. Kimi aradığımızı iyi düşün.'
                : 'Çok yaklaştın. Bir dahaki sefere!';
    _clamp();
    return (passed: false, feedback: 'Jüri: "$why"');
  }

  void _enter(Agency a) {
    s
      ..phase = SoloPhase.stajyer
      ..agency = a.key
      ..traineeWeek = 0
      ..slots = SoloState.weekSlots
      ..mood += 15
      ..lastPlace = 'yatakhane';
    final faces = [
      for (var i = 1; i <= 60; i++)
        if (i != s.portrait &&
            i != s.friendPortrait &&
            i != s.rivalPortrait &&
            !s.cast.any((p) => p.face == i))
          i
    ]..shuffle(_rng);
    final names = _names
        .where((n) =>
            n != s.name &&
            n != s.friend &&
            n != s.rival &&
            !s.cast.any((p) => p.name == n))
        .toList()
      ..shuffle(_rng);
    s.seen.removeAll(kTraineeEventKeys);
    s.flags.removeAll(const {'demo', 'baris'});
    final joining = s.cast.where((p) => p.joins).toList();
    double base(double extra) =>
        a.bar - 1 + hard * 5 + extra + _rng.nextDouble() * 9;
    s.peers = [
      Peer(s.friend, s.friendPortrait, base(0)),
      Peer(s.rival, s.rivalPortrait, base(5)),
      for (final p in joining)
        Peer(p.name, p.face, base(p.tie == 'kurs' ? 4 : -1)),
      for (var i = 0; i < 7 - joining.length; i++)
        Peer(names[i], faces[i], base(-3)),
    ];
  }

  // ── Aylık değerlendirme ──

  int get evalNo => (timed
          ? SoloSeason.campEvals.where((w) => w <= s.traineeWeek).length
          : s.traineeWeek ~/ evalEvery)
      .clamp(1, cuts.length);

  /// Haftanın görevi ve üçlü takım belirlenir.
  void _drawMission() {
    s
      ..evaluationDue = true
      ..mission = Skill.values[_rng.nextInt(3)];
    final live = s.peers.where((p) => !p.out).toList()..shuffle(_rng);
    s
      ..who = live.isEmpty ? null : live[0].name
      ..who2 = live.length < 2 ? null : live[1].name;
  }

  double _myDay(double performance) {
    final a = agencyOf(s.agency!);
    return scoreFor(a, performance, 3) +
        min(6, s.lead * .12) +
        min(3, s.mvp) +
        ((s.skills[s.mission]! - skillFor(a)) * .06).clamp(-3, 3);
  }

  /// Sıralama ve sonuç. Az farkla kalan, son şans düellosuna çıkar.
  EvalResult evaluate(double performance) {
    final me = _myDay(performance);
    s
      ..evaluationDue = false
      ..fear -= 8
      ..energy -= 15
      ..lastPlace = 'sahne';
    final live = s.peers.where((p) => !p.out).toList();
    final day = {for (final p in live) p: p.score + _rng.nextDouble() * 6 - 3};
    // Takımın havası sonucu etkiler: gecenin en iyi ya da en zayıf grubu.
    final team = live.where((p) => p.name == s.who || p.name == s.who2);
    final teamAvg =
        (me + team.fold(0.0, (t, p) => t + day[p]!)) / (1 + team.length);
    final all = day.values.fold(me, (t, v) => t + v) / (1 + day.length);
    final yes = teamAvg > all + 1.5, no = teamAvg < all - 3;
    final lastNight = timed && evalNo == cuts.length;
    final mine = me +
        (lastNight ? min(3.0, s.fans / 4000) : 0) +
        (yes
            ? 2
            : no
                ? -1
                : 0);
    for (final p in team) {
      _addRel(
          keyOf(s, p.name),
          yes
              ? 8
              : no
                  ? -4
                  : 3);
    }
    live.sort((x, y) => day[y]!.compareTo(day[x]!));
    final rank = 1 + live.where((p) => day[p]! > mine).length;
    final keep = cuts[evalNo - 1];
    // Finalde jüri ara sıra planı bozup kadroya bir kişi fazla alır.
    final extra = lastNight && rank == keep + 1 && _rng.nextDouble() < .25;
    final passed = rank <= keep || extra;
    if (yes && rank == 1) s.mvp++;
    final gone = live.skip(passed && !extra ? keep - 1 : keep).toList();
    for (final p in gone) {
      p.out = true;
    }
    final duel = !passed && rank <= keep + 2;
    if (duel) {
      s
        ..pending = ['duello']
        ..who = live[keep - 1].name;
    } else {
      _settle(passed, rank, gone.any((p) => p.name == s.friend));
    }
    _clamp();
    return EvalResult(
        rank: rank,
        passed: passed,
        debut: career,
        duel: duel,
        bigYes: yes,
        bigNo: no,
        mvp: yes && rank == 1,
        out: [for (final p in gone) p.name]);
  }

  /// Son şans: kazanan kalır, kaybeden valizini toplar.
  EvalResult duel(double performance) {
    final foe = s.peers.firstWhere((p) => p.name == s.who);
    final power = performanceOf(performance, agencyOf(s.agency!)) +
        s.mood / 1000 -
        (s.weakness == Weakness.sahne ? s.fear / 1000 : 0);
    final won = power > .5 + hard * .05 + _rng.nextDouble() * .3;
    s.pending = [];
    if (won) foe.out = true;
    _addRel(keyOf(s, foe.name), won ? -4 : 4);
    _settle(won, cuts[evalNo - 1], won && foe.name == s.friend);
    _clamp();
    return EvalResult(
        rank: cuts[evalNo - 1],
        passed: won,
        debut: career,
        out: [if (won) foe.name]);
  }

  void _settle(bool passed, int rank, bool friendGone) {
    if (!passed) {
      _leaveAgency();
    } else if (evalNo == cuts.length) {
      _debut(rank);
    } else {
      s.mood += friendGone ? -2 : 8;
    }
  }

  /// Antrenörün tahtası: tahmini puanlarla sıralı liste.
  List<({String name, int portrait, double score, bool me})> standing() {
    return [
      (name: s.name, portrait: s.portrait, score: _myDay(.6), me: true),
      for (final p in s.peers)
        if (!p.out)
          (name: p.name, portrait: p.portrait, score: p.score, me: false),
    ]..sort((x, y) => y.score.compareTo(x.score));
  }

  Ending _debutEnding(int rank) {
    if (rank == 1 && s.fans >= 6000) return Ending.solo;
    if (s.song >= 35 && s.song >= s.lead) return Ending.besteci;
    if (s.lead >= 35) return Ending.lider;
    return switch (s.best) {
      Skill.vokal => Ending.vokal,
      Skill.dans => Ending.dans,
      Skill.rap => Ending.rap,
    };
  }

  // Elenmek oyunu bitirmez: yetenekler kalır, başka kapı çalınır.
  void _leaveAgency() {
    s
      ..cooldown[s.agency!] = s.week + 8
      ..phase = SoloPhase.hazirlik
      ..agency = null
      ..eliminations += 1
      ..peers = []
      ..mood -= 20
      ..money += 1000
      ..slots = SoloState.weekSlots
      ..lastPlace = 'ev';
  }

  void quit() => _finish(career ? careerEnding() : Ending.veda);

  void _finish(Ending e) {
    if (career) _snap('son', 'Son sahne', 'sahne', band: true);
    s
      ..phase = SoloPhase.son
      ..event = null
      ..evaluationDue = false
      ..pending = []
      ..ending = e;
  }

  String endingText() => [
        if (s.motto.isNotEmpty) 'Bu hikâye şöyle başlamıştı: "${s.motto}"',
        endingTextOf(s.ending!),
        if (s.love == 4)
          fill(
              'Eve döndüğünde kapıda iki isim yazıyordu: seninki ve {partner}.')
        else if (s.love == 3)
          fill('Kuliste seni {partner} bekliyordu. Hep beklediği yerde.')
        else if (s.love == 2)
          fill('Işıklar sönünce ilk mesaj yine {partner} adındandı.'),
        if (s.flags.contains('anne_yok'))
          'Ön sırada boş bir koltuk vardı. Üstünde bir kavanoz, içinde bir çiçek.',
        if (s.albums.any((a) => a.medal.isNotEmpty))
          'Duvarda bir plak asılı: "${s.albums.firstWhere((a) => a.medal.isNotEmpty).title}".',
        if (foeEnding case final f?) f,
      ].join('\n\n');

  /// Ajansın en çok önem verdiği yetenek.
  Skill topSkill(Agency a) =>
      a.weights.entries.reduce((x, y) => y.value > x.value ? y : x).key;
  String endingTextOf(Ending e) => fill(switch (e) {
        Ending.lider =>
          'Perde açılmadan önce beş el üst üste geldi ve herkes sana baktı. "Hazır mıyız?" dedin. Artık {agency} grubunun lideri {name}.',
        Ending.solo =>
          'Debüt gecesi salonun yarısı senin adını bağırıyordu. {agency} iki sözleşme uzattı: biri grup, biri solo. İkisini de imzaladın.',
        Ending.besteci =>
          'Debüt şarkısının altında küçük harflerle senin adın yazıyor. Kimse bilmiyordu; {friend} sahnede mikrofonu sana uzatana kadar.',
        Ending.vokal =>
          'Müzik sustu, yalnızca sesin kaldı. O uzun notadan sonra {agency} grubunun ana vokalinin kim olduğunu kimse sormadı.',
        Ending.dans =>
          'Işıklar yandı, ilk adım senindi. Ertesi sabah binlerce kişi {name} dansını deniyordu.',
        Ending.rap =>
          'Sekiz ölçün vardı, salonu ayağa kaldırdın. {agency} grubunun sözü artık sende.',
        Ending.menajer =>
          'Mikrofonu bıraktın ama kulisi bırakmadın. Bir masa, bir telefon ve elinde yeni adayların listesi. Şimdi sıra başkalarını parlatmakta.',
        Ending.veda =>
          'Son kez boş salona baktın ve gülümsedin. Bu yol sana göre değilmiş; ama şarkı söylemeyi hiç bırakmadın.',
        Ending.efsane =>
          'Yıllar sonra bir çocuk ilk seçmesinde senin şarkını söyledi. Jüri dinlerken gülümsedi: "Hepimiz onunla başladık."',
        Ending.solist =>
          'Işıklar söndü, tek bir spot kaldı. Altında sen vardın ve bu kez kimseyle paylaşman gerekmiyordu. Yine de en öne beş sandalye ayırdın.',
        Ending.grupca =>
          'Son konserde beş mikrofon yan yana kondu. {group} hiç dağılmadı; sadece bir süre sustu.',
        Ending.yapimci =>
          'Stüdyonun kapısında küçük bir tabela: "{name}". İçeride genç bir ses titriyor. "Bir daha" diyorsun, "bu kez kendin gibi."',
        Ending.sakin =>
          'Deniz kenarında küçük bir ev, duvarda birkaç plak. Bazen biri tanıyor. "Evet" diyorsun, "o bendim."',
      });
}

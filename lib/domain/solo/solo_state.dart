import 'dart:convert';

enum Skill {
  vokal('Vokal'),
  dans('Dans'),
  rap('Rap');

  const Skill(this.label);
  final String label;
}

enum Weakness {
  sahne('Sahne korkusu', 'Performansta heyecanlanırsın'),
  utangac('Utangaçlık', 'Jüri sorularında zorlanırsın'),
  yorgun('Çabuk yorulma', 'Her iş daha çok enerji ister'),
  parasiz('Boş cüzdan', 'Az parayla başlarsın');

  const Weakness(this.label, this.hint);
  final String label, hint;
}

enum SoloPhase { hazirlik, stajyer, kariyer, son }

/// Debütten sonraki yol: yalnız grup, grupla birlikte solo ya da yalnız solo.
enum SoloPath { grup, ikisi, solo }

enum Ending {
  lider('Lider', 'Grubun kaptanı sensin'),
  solo('Solo Yıldız', 'Gruptan taşan bir ışık'),
  besteci('Gizli Besteci', 'Şarkıların sahibi'),
  vokal('Ana Vokal', 'Grubun sesi'),
  dans('Baş Dansçı', 'Grubun ritmi'),
  rap('Ana Rapçi', 'Grubun sözü'),
  menajer('Masanın Öbür Yanı', 'Menajerliğe geçiş'),
  veda('Başka Bir Yol', 'Bu yol bana göre değilmiş'),
  efsane('Efsane', 'Adın tabelalarda kaldı'),
  solist('Kendi Sahnesi', 'Solo kariyerin zirvesi'),
  grupca('Dağılmayan Grup', 'Birlikte başladınız, birlikte bitirdiniz'),
  yapimci('Stüdyonun Sahibi', 'Artık şarkıları sen yazıyorsun'),
  sakin('Sakin Bir Hayat', 'Alkıştan sonra huzur');

  const Ending(this.label, this.hint);
  final String label, hint;
  bool get debut => index < 6;
}

/// Birlikte yarıştığın adaylar.
class Peer {
  final String name;
  final int portrait;
  double score;
  bool out;
  Peer(this.name, this.portrait, this.score, {this.out = false});

  Map<String, Object> toJson() =>
      {'n': name, 'p': portrait, 's': score, 'o': out};
  factory Peer.fromJson(Map<String, dynamic> j) =>
      Peer(j['n'] as String, j['p'] as int, (j['s'] as num).toDouble(),
          out: j['o'] as bool);
}

/// Şarkının bir bölümü ve onu söyleyen.
class LyricLine {
  final String part, text; // part: SongPart adı
  String singer;
  LyricLine(this.part, this.text, [this.singer = '']);
  Map<String, Object> toJson() => {'p': part, 't': text, 's': singer};
  factory LyricLine.fromJson(Map<String, dynamic> j) =>
      LyricLine(j['p'] as String, j['t'] as String, j['s'] as String);
}

List<LyricLine> _lines(Object? j) => [
      for (final x in (j as List?) ?? const [])
        LyricLine.fromJson(x as Map<String, dynamic>)
    ];

/// Üzerinde çalışılan şarkı.
class SongDraft {
  final String title, theme, style;
  final int hook; // 0 akılda kalıcı, 1 şiirsel, 2 iddialı
  final List<LyricLine> lines;
  double take; // kayıt mini oyunu 0..1, henüz yoksa -1
  SongDraft(this.title, this.theme, this.style, this.hook, this.lines,
      {this.take = -1});
  Map<String, Object> toJson() => {
        't': title,
        'th': theme,
        'st': style,
        'h': hook,
        'k': take,
        'l': [for (final x in lines) x.toJson()]
      };
  factory SongDraft.fromJson(Map<String, dynamic> j) => SongDraft(
      j['t'] as String,
      j['th'] as String,
      j['st'] as String,
      j['h'] as int,
      _lines(j['l']),
      take: (j['k'] as num).toDouble());
}

/// Çıkardığın şarkı.
class SongRecord {
  final String title;
  final int position, turn, share;
  final bool solo;
  final String theme;
  final int drift; // ayda kaç sıra düşer
  final List<LyricLine> lines;
  const SongRecord(this.title, this.position, this.turn, this.share,
      {this.solo = false,
      this.theme = '',
      this.drift = 3,
      this.lines = const []});

  /// Aynı kaydın [turn] döneminde yayınlanmış hâli.
  SongRecord at(int turn) => SongRecord(title, position, turn, share,
      solo: solo, theme: theme, drift: drift, lines: lines);
  Map<String, Object> toJson() => {
        't': title,
        'p': position,
        'w': turn,
        's': share,
        'o': solo,
        'th': theme,
        'd': drift,
        'l': [for (final x in lines) x.toJson()]
      };
  factory SongRecord.fromJson(Map<String, dynamic> j) =>
      SongRecord(j['t'] as String, j['p'] as int, j['w'] as int, j['s'] as int,
          solo: j['o'] as bool,
          theme: j['th'] as String? ?? '',
          drift: j['d'] as int? ?? 3,
          lines: _lines(j['l']));
}

class AlbumRecord {
  final String title, concept, lead;
  final int cover, turn, sales, position, score;
  final List<String> tracks;
  final bool solo;
  const AlbumRecord(this.title, this.concept, this.lead, this.cover, this.turn,
      this.sales, this.position, this.score, this.tracks, this.solo);
  String get medal => sales >= 300000
      ? 'Elmas'
      : sales >= 120000
          ? 'Platin'
          : sales >= 50000
              ? 'Altın'
              : '';
  List<Object> toJson() => [
        title, concept, lead, cover, turn, sales, position, score, tracks, //
        solo
      ];
  factory AlbumRecord.fromJson(List<dynamic> j) => AlbumRecord(
      j[0] as String,
      j[1] as String,
      j[2] as String,
      j[3] as int,
      j[4] as int,
      j[5] as int,
      j[6] as int,
      j[7] as int,
      (j[8] as List).cast<String>(),
      j[9] as bool);
}

/// Akıştaki gönderi ya da yorum.
class Post {
  final String kind, name, text;
  final int turn, likes;
  final int? portrait;
  int reply; // verilen cevabın sırası, yoksa -1
  String answer; // karşıdan gelen tepki
  Post(this.kind, this.name, this.text, this.turn, this.likes,
      {this.portrait, this.reply = -1, this.answer = ''});
  List<Object?> toJson() =>
      [kind, name, text, turn, likes, portrait, reply, answer];
  factory Post.fromJson(List<dynamic> j) => Post(
      j[0] as String, j[1] as String, j[2] as String, j[3] as int, j[4] as int,
      portrait: j[5] as int?, reply: j[6] as int, answer: j[7] as String);
}

/// Süren marka anlaşması.
class Deal {
  final String brand;
  final int pay, until;
  const Deal(this.brand, this.pay, this.until);
}

/// Oyuncunun geçmişine eklediği kişi. [tie] türü, [joins] yarışır mı.
class Person {
  final String name, tie;
  final int face;
  final bool joins;
  const Person(this.name, this.face, this.tie, this.joins);
  List<Object?> toJson() => [name, face, tie, joins];
  factory Person.fromJson(List<dynamic> j) =>
      Person(j[0] as String, j[1] as int, j[2] as String, j[3] as bool);
}

Person? personOf(SoloState s, String tie) =>
    s.cast.where((p) => p.tie == tie).firstOrNull;

class SongClip {
  final String title, place;
  final int turn, quality;
  int views;
  SongClip(this.title, this.place, this.turn, this.quality, this.views);
  List<Object> toJson() => [title, place, turn, quality, views];
  factory SongClip.fromJson(List<dynamic> j) => SongClip(
      j[0] as String, j[1] as String, j[2] as int, j[3] as int, j[4] as int);
}

/// Süren turne. [voice] sesinin, [bus] yolculuk havasının durumu.
class Tour {
  final String route;
  int stop, voice, bus, money, fans, full;
  String? road; // yolda bekleyen olay
  List<String> seen;
  Tour(this.route,
      {this.stop = 0,
      this.voice = 100,
      this.bus = 60,
      this.money = 0,
      this.fans = 0,
      this.full = 0,
      this.road,
      List<String>? seen})
      : seen = seen ?? [];
  List<Object?> toJson() =>
      [route, stop, voice, bus, money, fans, full, road, seen];
  factory Tour.fromJson(List<dynamic> j) => Tour(j[0] as String,
      stop: j[1] as int,
      voice: j[2] as int,
      bus: j[3] as int,
      money: j[4] as int,
      fans: j[5] as int,
      full: j[6] as int,
      road: j[7] as String?,
      seen: (j[8] as List).cast<String>().toList());
}

class FoeSong {
  final String title;
  final int position, turn;
  const FoeSong(this.title, this.position, this.turn);
}

/// Ezeli rakibin kariyeri. [mine] senin, [hers] onun galibiyetleri.
class Foe {
  String group;
  final Skill strength;
  int fans, mine, hers;
  List<FoeSong> songs;
  Foe(this.group, this.strength,
      {required this.fans,
      this.mine = 0,
      this.hers = 0,
      this.songs = const []});
  List<Object?> toJson() => [
        group, strength.name, fans, mine, hers, //
        [
          for (final x in songs) [x.title, x.position, x.turn]
        ]
      ];
  factory Foe.fromJson(List<dynamic> j) =>
      Foe(j[0] as String, Skill.values.byName(j[1] as String),
          fans: j[2] as int,
          mine: j[3] as int,
          hers: j[4] as int,
          songs: [
            for (final x in j[5] as List)
              FoeSong((x as List)[0] as String, x[1] as int, x[2] as int)
          ]);
}

/// Yakınındaki birinin sırrı. [state]: '' sürüyor, cozuldu, patladi,
/// kapandi, gitti.
class Secret {
  final String who, kind;
  int turn, clues, misses;
  String state;
  Secret(this.who, this.kind, this.turn,
      {this.clues = 0, this.misses = 0, this.state = ''});
  bool get open => state.isEmpty;
  List<Object?> toJson() => [who, kind, turn, clues, misses, state];
  factory Secret.fromJson(List<dynamic> j) =>
      Secret(j[0] as String, j[1] as String, j[2] as int,
          clues: j[3] as int, misses: j[4] as int, state: j[5] as String);
}

/// Kariyer albümündeki fotoğraf. [faces] içinde 0, oyuncunun kendisidir.
class Moment {
  final String key, title, date, room;
  final List<int> faces;
  const Moment(this.key, this.title, this.date, this.room, this.faces);
  List<Object?> toJson() => [key, title, date, room, faces];
  factory Moment.fromJson(List<dynamic> j) => Moment(
      j[0] as String,
      j[1] as String,
      j[2] as String,
      j[3] as String,
      (j[4] as List).cast<int>().toList());
}

/// Zorluk: adayların gücü, listeler, gelir ve ilişkiler.
enum Level {
  kolay('Kolay', 'Hikâyeyi yaşa, kapılar daha kolay açılır'),
  normal('Normal', 'Elenebilirsin, ikinci şans hep vardır'),
  zor('Zor', 'Adaylar güçlü, para az, ilişkiler kırılgan');

  const Level(this.label, this.hint);
  final String label, hint;
}

/// Aday modunun bütün kaydı. Menajer veritabanından bağımsızdır.
class SoloState {
  final String name;
  final int portrait;
  final Skill strength;
  final Weakness weakness;

  SoloPhase phase = SoloPhase.hazirlik;
  int week = 1;
  int slots = SoloState.weekSlots;
  Map<Skill, int> skills;
  int charm = 15, energy = 100, mood = 70, money = 1500, fans = 50;
  int bond = 20, lead = 0, song = 0;
  int health = 100, sick = 0; // sick: hastalığın kalan dönemi
  String? ailment;
  Map<String, int> ventures = {}; // yatırım -> ödediğin
  int fear = 50; // zayıflığın gücü; deneyimle azalır

  String friend = 'Ela', rival = 'Mira';
  int friendPortrait = 1, rivalPortrait = 2;

  String? agency;
  int traineeWeek = 0;
  List<Peer> peers = [];
  bool evaluationDue = false;

  Map<String, int> cooldown = {}; // ajans -> yeniden denenebilecek hafta
  int auditions = 0, eliminations = 0;
  Set<String> seen = {};
  Set<String> flags = {};
  String? event; // yanıt bekleyen olay
  Ending? ending;
  String lastPlace = 'ev';

  // ── Kariyer ──
  Map<String, int> rel = {}; // kişi anahtarı -> 0..100
  List<Peer> mates = []; // grup arkadaşları
  String group = 'Grup';
  Ending? role; // gruptaki rol
  SoloPath path = SoloPath.grup;
  int turn = 0; // debütten beri geçen yarım aylar
  int image = 50, salary = 1, contractEnd = 72;
  int share = 20; // sıradaki şarkıdaki payın (%)
  Skill concept = Skill.vokal; // solo şarkının tarzı
  int mvp = 0;
  Skill mission = Skill.vokal; // değerlendirme görevi
  List<SongRecord> songs = [];
  List<String> awards = [];
  List<String> pending = []; // sıradaki büyük anlar
  String? who, who2; // olayın kahramanları
  Map<String, int> last = {}; // olay -> son çıktığı tur
  Set<String> used = {}; // bu tur yapılan jest ve alışverişler

  // ── Hayat ──
  int love = 0; // 0 yok, 1 flört, 2 sevgili, 3 nişanlı
  String? partner;
  List<String> circle = []; // tanıştığın ünlüler
  String? star; // olaydaki ünlü
  List<Post> posts = [];
  SongDraft? draft;
  List<AlbumRecord> albums = [];
  List<Deal> deals = [];
  Set<String> coaches = {}, badges = {};
  List<String> bill = []; // geçen ayın hesabı
  int caffeine = 0;

  // ── Şöhret ──
  List<String> close = []; // düzenli ilgi isteyen yakınların
  List<SongRecord> vault = []; // albüm için bekleyen, çıkmamış kayıtlar
  String ride = ''; // seçtiğin araç
  String? offer; // masadaki teklif: tür|kimden|imza parası
  String? demo; // sızan kaydın adı

  // ── Telefon ve kişilik ──
  List<Post> chats = []; // kind: mesajın anahtarı, reply -2: cevapsız kaldı
  Map<String, int> traits = {}; // asi, sadik, hirsli

  Level level = Level.kolay;

  // ── Kendi hikâyen ──
  List<Person> cast = [];
  String origin = 'kasaba', motto = '';
  List<String> diary = []; // tarih|metin, yeniden eskiye
  String? kisi; // olaydaki tanıdık
  String? ex; // son ayrıldığın kişi

  // ── Gardırop, klip, kulüp, aile ──
  List<String>? look, stage; // null: yüzün kendi görünüşü / günlük kıyafet
  Set<String> owned = {};
  List<SongClip> clips = [];
  String? club;
  int clubColor = 0, birth = 4; // doğduğun ay, 0 ocak
  List<String> fanLine = [], fanSeen = [];

  // ── Sırlar ve kariyer albümü ──
  List<Secret> secrets = [];
  List<Moment> album = [];

  // ── Turne ve ezeli rakip ──
  Tour? tour;
  Foe? foe;

  // ── Ev ──
  int home = 1, lux = 0;
  Set<String> items = {'ayna'};

  static const int weekSlots = 3;

  SoloState({
    required this.name,
    required this.portrait,
    required this.strength,
    required this.weakness,
  }) : skills = {for (final s in Skill.values) s: s == strength ? 32 : 18} {
    if (weakness == Weakness.parasiz) {
      money = 200;
      home = 0;
    }
  }

  Skill get best =>
      Skill.values.reduce((a, b) => skills[b]! > skills[a]! ? b : a);

  String encode() => jsonEncode({
        'v': 1,
        'name': name,
        'portrait': portrait,
        'strength': strength.name,
        'weakness': weakness.name,
        'phase': phase.name,
        'week': week,
        'slots': slots,
        'health': health,
        'sick': sick,
        'ailment': ailment,
        'ventures': ventures,
        'skills': {for (final e in skills.entries) e.key.name: e.value},
        'charm': charm,
        'energy': energy,
        'mood': mood,
        'money': money,
        'fans': fans,
        'bond': bond,
        'lead': lead,
        'song': song,
        'fear': fear,
        'friend': friend,
        'rival': rival,
        'friendPortrait': friendPortrait,
        'rivalPortrait': rivalPortrait,
        'agency': agency,
        'traineeWeek': traineeWeek,
        'peers': [for (final p in peers) p.toJson()],
        'evaluationDue': evaluationDue,
        'cooldown': cooldown,
        'auditions': auditions,
        'eliminations': eliminations,
        'seen': seen.toList(),
        'flags': flags.toList(),
        'event': event,
        'ending': ending?.name,
        'lastPlace': lastPlace,
        'rel': rel,
        'mates': [for (final p in mates) p.toJson()],
        'group': group,
        'role': role?.name,
        'path': path.name,
        'turn': turn,
        'image': image,
        'salary': salary,
        'contractEnd': contractEnd,
        'share': share,
        'concept': concept.name,
        'mvp': mvp,
        'mission': mission.name,
        'songs': [for (final x in songs) x.toJson()],
        'awards': awards,
        'pending': pending,
        'who': who,
        'who2': who2,
        'last': last,
        'used': used.toList(),
        'home': home,
        'lux': lux,
        'items': items.toList(),
        'love': love,
        'partner': partner,
        'circle': circle,
        'star': star,
        'posts': [for (final p in posts) p.toJson()],
        'draft': draft?.toJson(),
        'albums': [for (final a in albums) a.toJson()],
        'deals': [
          for (final d in deals) [d.brand, d.pay, d.until]
        ],
        'coaches': coaches.toList(),
        'badges': badges.toList(),
        'bill': bill,
        'caffeine': caffeine,
        'close': close,
        'vault': [for (final x in vault) x.toJson()],
        'ride': ride,
        'offer': offer,
        'demo': demo,
        'chats': [for (final c in chats) c.toJson()],
        'traits': traits,
        'tour': tour?.toJson(),
        'foe': foe?.toJson(),
        'cast': [for (final p in cast) p.toJson()],
        'origin': origin,
        'look': look,
        'stage': stage,
        'owned': owned.toList(),
        'clips': [for (final c in clips) c.toJson()],
        'club': club,
        'clubColor': clubColor,
        'birth': birth,
        'fanLine': fanLine,
        'fanSeen': fanSeen,
        'level': level.name,
        'secrets': [for (final x in secrets) x.toJson()],
        'album': [for (final m in album) m.toJson()],
        'motto': motto,
        'diary': diary,
        'kisi': kisi,
        'ex': ex,
      });

  /// Bozuk ya da tanınmayan kayıtta null döner.
  static SoloState? decode(String? text) {
    if (text == null) return null;
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      if (j['v'] != 1) return null;
      final s = SoloState(
          name: j['name'] as String,
          portrait: j['portrait'] as int,
          strength: Skill.values.byName(j['strength'] as String),
          weakness: Weakness.values.byName(j['weakness'] as String));
      s
        ..phase = SoloPhase.values.byName(j['phase'] as String)
        ..week = j['week'] as int
        ..slots = j['slots'] as int
        // 1.10.0 öncesi kayıtta sağlık ve yatırım yoktur.
        ..health = j['health'] as int? ?? 100
        ..sick = j['sick'] as int? ?? 0
        ..ailment = j['ailment'] as String?
        ..ventures =
            (j['ventures'] as Map<String, dynamic>? ?? const {}).cast<String, int>()
        ..skills = {
          for (final e in (j['skills'] as Map<String, dynamic>).entries)
            Skill.values.byName(e.key): e.value as int
        }
        ..charm = j['charm'] as int
        ..energy = j['energy'] as int
        ..mood = j['mood'] as int
        ..money = j['money'] as int
        ..fans = j['fans'] as int
        ..bond = j['bond'] as int
        ..lead = j['lead'] as int
        ..song = j['song'] as int
        ..fear = j['fear'] as int
        ..friend = j['friend'] as String
        ..rival = j['rival'] as String
        ..friendPortrait = j['friendPortrait'] as int
        ..rivalPortrait = j['rivalPortrait'] as int
        ..agency = j['agency'] as String?
        ..traineeWeek = j['traineeWeek'] as int
        ..peers = [
          for (final p in j['peers'] as List)
            Peer.fromJson(p as Map<String, dynamic>)
        ]
        ..evaluationDue = j['evaluationDue'] as bool
        ..cooldown = (j['cooldown'] as Map<String, dynamic>).cast<String, int>()
        ..auditions = j['auditions'] as int
        ..eliminations = j['eliminations'] as int
        ..seen = (j['seen'] as List).cast<String>().toSet()
        ..flags = (j['flags'] as List).cast<String>().toSet()
        ..event = j['event'] as String?
        ..ending = j['ending'] == null
            ? null
            : Ending.values.byName(j['ending'] as String)
        ..lastPlace = j['lastPlace'] as String
        // 1.7.0 öncesi kayıtta ikisi de yoktur.
        ..tour =
            j['tour'] == null ? null : Tour.fromJson(j['tour'] as List<dynamic>)
        ..foe =
            j['foe'] == null ? null : Foe.fromJson(j['foe'] as List<dynamic>)
        ..cast = [
          for (final p in j['cast'] as List? ?? const [])
            Person.fromJson(p as List<dynamic>)
        ]
        ..origin = j['origin'] as String? ?? 'kasaba'
        ..level = Level.values.byName(j['level'] as String? ?? 'kolay')
        ..look = (j['look'] as List?)?.cast<String>()
        ..stage = (j['stage'] as List?)?.cast<String>()
        ..owned = (j['owned'] as List? ?? const []).cast<String>().toSet()
        ..clips = [
          for (final c in j['clips'] as List? ?? const [])
            SongClip.fromJson(c as List<dynamic>)
        ]
        ..club = j['club'] as String?
        ..clubColor = j['clubColor'] as int? ?? 0
        ..birth = j['birth'] as int? ?? 4
        ..fanLine = (j['fanLine'] as List? ?? const []).cast<String>().toList()
        ..fanSeen = (j['fanSeen'] as List? ?? const []).cast<String>().toList()
        ..secrets = [
          for (final x in j['secrets'] as List? ?? const [])
            Secret.fromJson(x as List<dynamic>)
        ]
        ..album = [
          for (final m in j['album'] as List? ?? const [])
            Moment.fromJson(m as List<dynamic>)
        ]
        ..motto = j['motto'] as String? ?? ''
        ..diary = (j['diary'] as List? ?? const []).cast<String>().toList()
        ..kisi = j['kisi'] as String?
        ..ex = j['ex'] as String?;
      if (j['rel'] == null) {
        // 1.2.0 kaydı: ev o sürümde dolu görünüyordu.
        s.items = {'ayna', 'poster', 'isik', 'yayin'};
        return s;
      }
      s
        ..rel = (j['rel'] as Map<String, dynamic>).cast<String, int>()
        ..mates = [
          for (final p in j['mates'] as List)
            Peer.fromJson(p as Map<String, dynamic>)
        ]
        ..group = j['group'] as String
        ..role =
            j['role'] == null ? null : Ending.values.byName(j['role'] as String)
        ..path = SoloPath.values.byName(j['path'] as String)
        ..turn = j['turn'] as int
        ..image = j['image'] as int
        ..salary = j['salary'] as int
        ..contractEnd = j['contractEnd'] as int
        ..share = j['share'] as int
        ..concept = Skill.values.byName(j['concept'] as String)
        ..mvp = j['mvp'] as int
        ..mission = Skill.values.byName(j['mission'] as String)
        ..songs = [
          for (final x in j['songs'] as List)
            SongRecord.fromJson(x as Map<String, dynamic>)
        ]
        ..awards = (j['awards'] as List).cast<String>().toList()
        ..pending = (j['pending'] as List).cast<String>().toList()
        ..who = j['who'] as String?
        ..who2 = j['who2'] as String?
        ..last = (j['last'] as Map<String, dynamic>).cast<String, int>()
        ..used = (j['used'] as List).cast<String>().toSet()
        ..home = j['home'] as int
        ..lux = j['lux'] as int
        ..items = (j['items'] as List).cast<String>().toSet();
      if (j['love'] == null) return s; // 1.3.0 kaydı
      s
        ..love = j['love'] as int
        ..partner = j['partner'] as String?
        ..circle = (j['circle'] as List).cast<String>().toList()
        ..star = j['star'] as String?
        ..posts = [
          for (final p in j['posts'] as List) Post.fromJson(p as List<dynamic>)
        ]
        ..draft = j['draft'] == null
            ? null
            : SongDraft.fromJson(j['draft'] as Map<String, dynamic>)
        ..albums = [
          for (final a in j['albums'] as List)
            AlbumRecord.fromJson(a as List<dynamic>)
        ]
        ..deals = [
          for (final d in j['deals'] as List)
            Deal((d as List)[0] as String, d[1] as int, d[2] as int)
        ]
        ..coaches = (j['coaches'] as List).cast<String>().toSet()
        ..badges = (j['badges'] as List).cast<String>().toSet()
        ..bill = (j['bill'] as List).cast<String>().toList()
        ..caffeine = j['caffeine'] as int;
      if (j['close'] == null) return s; // 1.4.0 kaydı
      s
        ..close = (j['close'] as List).cast<String>().toList()
        ..vault = [
          for (final x in j['vault'] as List)
            SongRecord.fromJson(x as Map<String, dynamic>)
        ]
        ..ride = j['ride'] as String
        ..offer = j['offer'] as String?
        ..demo = j['demo'] as String?;
      if (j['chats'] == null) return s; // 1.5.0 kaydı
      s
        ..chats = [
          for (final c in j['chats'] as List) Post.fromJson(c as List<dynamic>)
        ]
        ..traits = (j['traits'] as Map<String, dynamic>).cast<String, int>();
      return s;
    } catch (_) {
      return null;
    }
  }
}

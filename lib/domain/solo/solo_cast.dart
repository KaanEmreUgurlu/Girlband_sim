part of 'solo_game.dart';

// Oyuncunun kendi kurduğu hikâye: kişiler, geçmiş ve günlük.

extension SoloCast on SoloGame {
  static const int castMax = 5;

  /// Ad boşsa, uzunsa ya da başkasınınsa nedeni.
  String? castBlocked(String name, String tie, {bool editing = false}) {
    final n = name.trim();
    if (n.isEmpty) return 'Bir ad yaz.';
    if (n.length > 12) return 'Ad en çok 12 harf olsun.';
    final old = editing ? personOf(s, tie)?.name : null;
    if (n != old && _nameTaken(n)) return 'Bu ad hikâyende zaten var.';
    if (!editing) {
      if (personOf(s, tie) != null) return 'Bu kişi zaten hikâyende.';
      if (s.cast.length >= castMax) {
        return 'En çok $castMax kişi ekleyebilirsin.';
      }
    }
    return null;
  }

  bool _nameTaken(String n) =>
      n == s.name ||
      n == s.friend ||
      n == s.rival ||
      contactOf(n) != null ||
      const {'Annen', 'Menajer', 'Antrenör'}.contains(n) ||
      s.cast.any((p) => p.name == n) ||
      [...s.peers, ...s.mates].any((p) => p.name == n);

  String freeName() => SoloGame._names.followedBy(const [
        'Ekin',
        'Umut',
        'Deren',
        'Özgür',
        'Yağmur',
        'Ilgaz'
      ]).firstWhere((n) => !_nameTaken(n),
          orElse: () => 'Kişi ${s.cast.length + 1}');

  bool addPerson(String tie, String name, int face, {bool joins = false}) {
    if (castBlocked(name, tie) != null) return false;
    final n = name.trim();
    s.cast = [...s.cast, Person(n, face, tie, joins && tieOf(tie).joins)];
    s.rel['k:$n'] = tieOf(tie).start;
    return true;
  }

  /// Yalnızca hazırlıkta çıkarılabilir; sonrası artık yaşanmıştır.
  bool dropPerson(String tie) {
    final p = personOf(s, tie);
    if (p == null || s.phase != SoloPhase.hazirlik) return false;
    s.cast = [
      for (final x in s.cast)
        if (x != p) x
    ];
    s.rel.remove('k:${p.name}');
    if (soloEventOf(s.event ?? '')?.key.startsWith('k_${tie}_') ?? false) {
      s.event = null;
    }
    return true;
  }

  /// Dostunun ve rakibinin adını ve yüzünü de oyuncu belirler (baştan).
  bool rename(
      {String? friend, int? friendFace, String? rival, int? rivalFace}) {
    for (final (n, old) in [(friend, s.friend), (rival, s.rival)]) {
      if (n == null || n.trim() == old) continue;
      if (n.trim().isEmpty || n.trim().length > 12 || _nameTaken(n.trim())) {
        return false;
      }
    }
    s
      ..friend = friend?.trim() ?? s.friend
      ..friendPortrait = friendFace ?? s.friendPortrait
      ..rival = rival?.trim() ?? s.rival
      ..rivalPortrait = rivalFace ?? s.rivalPortrait;
    return true;
  }

  // ── Günlük ──

  static const int diaryMax = 80;

  void note(String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    s.diary = [
      '$dateLabel|${t.length > 160 ? t.substring(0, 160) : t}',
      ...s.diary.take(diaryMax - 1)
    ];
  }

  // Kişisel anlar günlüğe kendiliğinden düşer.
  void _diarize(SoloEvent e, SoloChoice c) {
    if (RegExp(r'^(k|ex|tk|ask|ezeli|anne|yas|rival|friend|aile|kulup)_')
        .hasMatch(e.key)) {
      note('${fill(e.title)}: ${fill(c.label)}');
    }
  }

  // ── Aşkın iniş çıkışı ──

  static const double toxicChance = .28;

  /// Sevgili olunca bir kez belirlenir ve söylenmez; işaretlerden anlaşılır.
  void _maybeToxic(String name) {
    if (s.flags.contains('hafif') || s.flags.contains('tanidik:$name')) return;
    s.flags.add('tanidik:$name');
    if (_rng.nextDouble() < toxicChance) s.flags.add('toksik:$name');
  }

  void _becomeLover(String name) {
    s
      ..love = 2
      ..partner = name
      ..ex = null;
    s.last['ask'] = s.turn;
    s.last.remove('toksik_n');
  }

  String? reuniteBlocked() => s.ex == null || s.love > 0
      ? 'Barışacak kimse yok.'
      : s.event != null || s.pending.isNotEmpty
          ? 'Önce seni bekleyen olaya karar ver.'
          : s.used.contains('barisma')
              ? 'Bu dönem denedin. Zaman ver.'
              : s.slots < 1
                  ? 'Bu dönem doldu.'
                  : null;

  /// Kapısına gitmek: aranız ne kadar iyiyse o kadar olası.
  ({bool ok, String text})? tryReunite() {
    if (reuniteBlocked() != null) return null;
    final n = s.ex!, key = keyOf(s, n);
    s
      ..slots -= 1
      ..used.add('barisma');
    final ok = _rng.nextDouble() <
        (.25 + relationOf(s, key) / 130 - (s.last['barisma_n'] ?? 0) * .08)
            .clamp(.08, .85);
    if (ok) {
      _reunite();
      note('$n ile barıştık.');
    } else {
      s.mood -= 8;
      _addRel(key, 6);
    }
    _clamp();
    return (
      ok: ok,
      text: ok
          ? '$n kapıyı açtı ve uzun süre baktı. "Ayakkabını çıkar" dedi. Barıştınız.'
          : '$n kapıyı araladı: "Henüz değil." Henüz, hiç demek değil.'
    );
  }

  void _reunite() {
    final n = s.ex;
    if (n == null) return;
    _becomeLover(n);
    s.last['barisma_n'] = (s.last['barisma_n'] ?? 0) + 1;
    s.rel[keyOf(s, n)] = max(48, relationOf(s, keyOf(s, n)));
    s.flags.remove('hayir:$n');
  }

  /// Oyuncu istediği an ayrılabilir.
  String? leavePartner() {
    final n = s.partner;
    if (n == null || s.event != null || s.pending.isNotEmpty) return null;
    final toxic = s.flags.contains('toksik:$n');
    _breakUp();
    s.mood += toxic ? 4 : -12;
    note('$n ile ayrıldık.');
    _clamp();
    return toxic
        ? '$n bağırdı, sonra sustu. Kapıyı arkandan kapatınca omuzların indi.'
        : '"Bunu hak etmiyorsun" dedin. $n başını salladı. İkiniz de haklıydınız.';
  }
}

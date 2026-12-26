import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/database/app_database.dart';
import 'solo_jury.dart';
import 'solo_state.dart';

/// Biten bir kariyerin özet kartı.
class CareerCard {
  final String name, group, ending, best, motto;
  final int portrait, turns, songs, ones, awards, fans, star;
  final List<String>? look;
  final List<Moment> album;
  const CareerCard(
      {required this.name,
      required this.group,
      required this.ending,
      required this.best,
      required this.motto,
      required this.portrait,
      required this.turns,
      required this.songs,
      required this.ones,
      required this.awards,
      required this.fans,
      required this.star,
      required this.look,
      required this.album});

  factory CareerCard.of(SoloState s) {
    final top = [...s.songs]..sort((a, b) => a.position.compareTo(b.position));
    return CareerCard(
        name: s.name,
        group: s.role == null
            ? ''
            : s.path == SoloPath.solo
                ? 'Solo sanatçı'
                : s.group,
        ending: s.ending?.label ?? '',
        best: top.isEmpty
            ? ''
            : '"${top.first.title}" ${top.first.position}. sıra',
        motto: s.motto,
        portrait: s.portrait,
        turns: s.turn,
        songs: s.songs.length,
        ones: s.songs.where((x) => x.position == 1).length,
        awards: s.awards.length,
        fans: s.fans,
        star: s.last['yildiz'] ?? 0,
        look: s.look,
        album: s.album);
  }

  List<Object?> toJson() => [
        name, group, ending, best, motto, portrait, turns, songs, ones, //
        awards, fans, star, look,
        [for (final m in album) m.toJson()]
      ];

  static CareerCard? decode(String t) {
    try {
      final j = jsonDecode(t) as List;
      return CareerCard(
          name: j[0] as String,
          group: j[1] as String,
          ending: j[2] as String,
          best: j[3] as String,
          motto: j[4] as String,
          portrait: j[5] as int,
          turns: j[6] as int,
          songs: j[7] as int,
          ones: j[8] as int,
          awards: j[9] as int,
          fans: j[10] as int,
          star: j[11] as int,
          look: (j[12] as List?)?.cast<String>(),
          album: [
            for (final m in j[13] as List) Moment.fromJson(m as List<dynamic>)
          ]);
    } catch (_) {
      return null;
    }
  }
}

/// Aday modunun cihazdaki kaydı: üç oyun yeri, açılan sonlar, debüt edenler
/// ve biten kariyerlerin kartları.
class SoloStore {
  final SharedPreferences prefs;

  /// Bu deponun okuyup yazdığı kayıt yeri. Verilmezse son oynanan.
  final int slot;
  SoloStore(this.prefs, [int? slot]) : slot = slot ?? _active(prefs);

  static const int slots = 3, maxCards = 10;

  // Birinci yerin adı eski sürümlerle aynıdır; eski kayıt orada açılır.
  static String _key(int i) => i == 0 ? _save : '$_save${i + 1}';

  // Son oynanan boşaldıysa dolu olan ilk yer sürer.
  static int _active(SharedPreferences p) {
    final a = (p.getInt(_slot) ?? 0).clamp(0, slots - 1);
    if (p.containsKey(_key(a))) return a;
    for (var i = 0; i < slots; i++) {
      if (p.containsKey(_key(i))) return i;
    }
    return a;
  }

  Future<void> select() => prefs.setInt(_slot, slot);
  Future<void> remove() => prefs.remove(_key(slot));

  List<CareerCard> cards() => [
        for (final t in prefs.getStringList(_cards) ?? const <String>[])
          if (CareerCard.decode(t) case final c?) c
      ];

  static const _save = 'soloSave',
      _endings = 'soloEndings',
      _stars = 'soloStars',
      _jury = 'juriSave',
      _slot = 'soloSlot',
      _cards = 'soloCards';

  JuryState? jury() => JuryState.decode(prefs.getString(_jury));
  Future<void> saveJury(JuryState s) => prefs.setString(_jury, s.encode());
  Future<void> closeJury() => prefs.remove(_jury);

  SoloState? load() => SoloState.decode(prefs.getString(_key(slot)));
  Future<void> save(SoloState s) => prefs.setString(_key(slot), s.encode());

  Set<Ending> endings() => {
        for (final n in prefs.getStringList(_endings) ?? const <String>[])
          for (final e in Ending.values)
            if (e.name == n) e
      };

  Future<void> _found(Ending e) => prefs.setStringList(
      _endings, {...endings(), e}.map((x) => x.name).toList());

  /// Debüt: rolü rafa koyar; karakter artık menajer seçmelerine girebilir.
  Future<void> debuted(SoloState s) async {
    await _found(s.role!);
    final star = jsonEncode({
      'name': s.name,
      'portrait': s.portrait,
      'skills': [for (final k in Skill.values) s.skills[k]],
      'charm': s.charm,
      'best': s.best.name,
    });
    final old = prefs.getStringList(_stars) ?? const <String>[];
    await prefs.setStringList(_stars, [star, ...old].take(5).toList());
  }

  /// Biten oyunu kaydeder.
  Future<void> finish(SoloState s) async {
    // Kart bir kez yazılır; kayıt silindikten sonra tekrarlanmaz.
    if (prefs.containsKey(_key(slot))) {
      final old = prefs.getStringList(_cards) ?? const <String>[];
      final card = jsonEncode(CareerCard.of(s).toJson());
      await prefs.remove(_key(slot));
      await prefs.setStringList(_cards, [card, ...old].take(maxCards).toList());
    }
    await _found(s.ending!);
  }

  Future<void> clear() async {
    for (final k in [
      for (var i = 0; i < slots; i++) _key(i),
      _endings,
      _stars,
      _jury,
      _slot,
      _cards
    ]) {
      await prefs.remove(k);
    }
  }

  /// Aday modunda debüt edenlerin sonuncusunu yeni menajer kariyerinin
  /// seçmelerine koyar. Kadro sayısı değişmez.
  Future<String?> joinAuditions(AppDatabase db, int careerId) async {
    final stars = prefs.getStringList(_stars) ?? const <String>[];
    if (stars.isEmpty) return null;
    final j = jsonDecode(stars.first) as Map<String, dynamic>;
    final name = j['name'] as String;
    final image = 'assets/idols/${j['portrait']}.png';
    final sk = (j['skills'] as List).cast<int>();
    final roster = await (db.select(db.generatedCharacters)
          ..where((t) => t.careerId.equals(careerId)))
        .get();
    if (roster.isEmpty) return null;
    final target = roster.firstWhere((c) => c.imagePath == image,
        orElse: () => roster.first);
    int pot(int v) => (v + 12).clamp(40, 97);
    int start(int v) => (v ~/ 2).clamp(10, 45);
    await db.transaction(() async {
      // Aynı isimli başka aday varsa isimleri değiş tokuş et
      for (final c in roster) {
        if (c.name == name && c.id != target.id) {
          await (db.update(db.generatedCharacters)
                ..where((t) => t.id.equals(c.id)))
              .write(GeneratedCharactersCompanion(name: Value(target.name)));
        }
      }
      await (db.update(db.generatedCharacters)
            ..where((t) => t.id.equals(target.id)))
          .write(GeneratedCharactersCompanion(
        name: Value(name),
        imagePath: Value(image),
        vocalSkill: Value(start(sk[0])),
        danceSkill: Value(start(sk[1])),
        rapSkill: Value(start(sk[2])),
        vocalPotential: Value(pot(sk[0])),
        dancePotential: Value(pot(sk[1])),
        rapPotential: Value(pot(sk[2])),
        primaryDiscipline: Value(const {
          'vokal': 'vocal',
          'dans': 'dance',
          'rap': 'rap'
        }[j['best']]!),
        claimedRole: Value(const {
          'vokal': 'Vokalist',
          'dans': 'Dansçı',
          'rap': 'Rapçi'
        }[j['best']]!),
        charisma: Value((j['charm'] as int).clamp(30, 100)),
        auditionScore: const Value(88),
        startingFame: const Value(60),
        bioSnippet: const Value(
            'İdol Kariyeri\'nden tanıdık bir yüz: "Bu sahneye çok uzun yoldan geldim."'),
      ));
    });
    return name;
  }
}

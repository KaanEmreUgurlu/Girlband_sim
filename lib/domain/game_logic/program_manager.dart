import 'dart:math';
import 'package:drift/drift.dart';
import '../../data/database/app_database.dart';
import 'group_manager.dart';
import 'perks.dart';

/// Üyenin haftayı geçirdiği yer. [key] veritabanında saklanır.
enum Activity {
  practice('prova', 'Prova', 'Yetenek artar, yorar'),
  studio('studyo', 'Stüdyo', 'Sıradaki şarkıya kalite puanı, yorar'),
  rest('yatakhane', 'Dinlenme', 'Yorgunluk düşer, moral artar'),
  fan('kafe', 'Fan buluşması', 'Fandom sadakati ve takipçi'),
  tv('ofis', 'TV çekimi', 'Bireysel ün ve takipçi, kıskançlık riski');

  const Activity(this.key, this.label, this.hint);
  final String key;
  final String label;
  final String hint;

  static Activity of(String? key) =>
      values.firstWhere((a) => a.key == key, orElse: () => practice);
}

/// Haftalık program: kim nerede, hafta sonunda ne kazanıldı.
class ProgramManager {
  final AppDatabase db;
  final Random _rng;
  ProgramManager(this.db, [Random? rng]) : _rng = rng ?? Random();

  static const int maxStudioPoints = 12;
  static const int tiredAt = 60;

  /// Kayıtlı program (kaydı olmayan üye provadadır).
  Future<Map<int, Activity>> plan(int careerId) async => {
        for (final r in await (db.select(db.weeklyPlans)
              ..where((t) => t.careerId.equals(careerId)))
            .get())
          r.idolId: Activity.of(r.activity)
      };

  Future<void> assign(int careerId, Iterable<int> idolIds, Activity a) =>
      db.batch((b) => b.insertAllOnConflictUpdate(db.weeklyPlans, [
            for (final id in idolIds)
              WeeklyPlansCompanion.insert(
                  idolId: Value(id), careerId: careerId, activity: a.key)
          ]));

  /// Yorgun üyeleri dinlenmeye gönderir; kaç kişi olduğunu döndürür.
  Future<int> restTired(int careerId) async {
    final ids = [
      for (final m in await _members(careerId))
        if (m.fatigue >= tiredAt) m.id
    ];
    if (ids.isNotEmpty) await assign(careerId, ids, Activity.rest);
    return ids.length;
  }

  Future<int> studioPoints(int careerId) async =>
      (await (db.select(db.agencyStates)
                ..where((t) => t.careerId.equals(careerId)))
              .getSingleOrNull())
          ?.studioPoints ??
      0;

  /// Birikmiş stüdyo puanını sıfırlar ve verir (şarkı çıkınca).
  Future<int> takeStudioPoints(int careerId) async {
    final p = await studioPoints(careerId);
    if (p > 0) await _setPoints(careerId, 0);
    return p;
  }

  Future<void> _setPoints(int careerId, int v) => db
      .into(db.agencyStates)
      .insertOnConflictUpdate(AgencyStatesCompanion.insert(
          careerId: Value(careerId), studioPoints: Value(v)));

  Future<List<PlayerIdol>> _members(int careerId) async {
    final g = await GroupManager(db).getActiveGroup(careerId);
    if (g == null) return const [];
    return [
      for (final m in await GroupManager(db).membersFull(g.id))
        if (m.idol.status == 'active') m.idol
    ];
  }

  /// Provada OLMAYAN üyeler (haftalık eğitimin dışında kalırlar).
  Future<Set<int>> awayFromPractice(int careerId) async {
    final p = await plan(careerId);
    return {
      for (final m in await _members(careerId))
        if ((p[m.id] ?? Activity.practice) != Activity.practice) m.id
    };
  }

  /// Haftanın sonuçlarını işler ve oyuncuya gösterilecek notları döndürür.
  /// Eğitimden SONRA çağrılır. Herkes provadaysa hiçbir şey değişmez.
  Future<List<String>> applyWeek(int careerId) async {
    final group = await GroupManager(db).getActiveGroup(careerId);
    if (group == null) return const [];
    final p = await plan(careerId);
    final members = await _members(careerId);
    final perks = await PerkBook(db).forIdols(members.map((m) => m.id));
    final notes = <String>[];
    final at = <Activity, List<PlayerIdol>>{};
    for (final m in members) {
      at.putIfAbsent(p[m.id] ?? Activity.practice, () => []).add(m);
    }

    var followers = 0;
    for (final m in members) {
      final own = perks[m.id] ?? const <Perk>{};
      final (fat, mood, fame) = switch (p[m.id] ?? Activity.practice) {
        Activity.practice => (0, 0, 0),
        Activity.studio => (7, 0, 0),
        Activity.rest => (-20, 6, 0),
        Activity.fan => (4, 1, 0),
        Activity.tv => (8, 0, own.contains(Perk.sahne) ? 2 : 1),
      };
      final fatigue = fat - (own.contains(Perk.dayanikli) ? 2 : 0);
      final moral = mood + (own.contains(Perk.huzur) ? 1 : 0);
      if (fatigue == 0 && moral == 0 && fame == 0) continue;
      await (db.update(db.playerIdols)..where((t) => t.id.equals(m.id)))
          .write(PlayerIdolsCompanion(
        fatigue: Value((m.fatigue + fatigue).clamp(0, 100)),
        mood: Value((m.mood + moral).clamp(0, 100)),
        popularityBonus: Value(m.popularityBonus + fame),
      ));
    }

    final studio = at[Activity.studio] ?? const [];
    if (studio.isNotEmpty) {
      final old = await studioPoints(careerId);
      final now = min(maxStudioPoints, old + studio.length);
      await _setPoints(careerId, now);
      notes.add('Stüdyo: sıradaki şarkıya +$now kalite');
    }

    final fan = at[Activity.fan] ?? const [];
    var loyalty = 0;
    if (fan.isNotEmpty) {
      loyalty = min(3, (fan.length + 1) ~/ 2) +
          (fan.any((m) => perks[m.id]?.contains(Perk.fanDostu) ?? false)
              ? 1
              : 0);
      followers += fan.length * (300 + group.socialFollowers ~/ 1200);
    }
    final tv = at[Activity.tv] ?? const [];
    if (tv.isNotEmpty) {
      followers += tv.length * (500 + group.socialFollowers ~/ 900);
    }
    if (followers > 0 || loyalty > 0) {
      await (db.update(db.groups)..where((t) => t.id.equals(group.id)))
          .write(GroupsCompanion(
        socialFollowers: Value(group.socialFollowers + followers),
        fandomLoyalty: Value((group.fandomLoyalty + loyalty).clamp(0, 100)),
      ));
      notes.add('Kafe ve TV: +$followers takipçi'
          '${loyalty > 0 ? ', fandom sadakati +$loyalty' : ''}');
    }

    // Kıskançlık: ekrana çıkan üye başına %10
    for (final star in tv) {
      final others = members.where((m) => m.id != star.id).toList();
      if (others.isEmpty || _rng.nextDouble() >= .10) continue;
      final o = others[_rng.nextInt(others.length)];
      final fresh = await (db.select(db.playerIdols)
            ..where((t) => t.id.equals(o.id)))
          .getSingle();
      await (db.update(db.playerIdols)..where((t) => t.id.equals(o.id)))
          .write(PlayerIdolsCompanion(mood: Value(max(0, fresh.mood - 5))));
      await changeChemistry(db, star.id, o.id, -4);
      notes.add('${await nameOf(db, o.id)}, TV\'ye çıkan '
          '${await nameOf(db, star.id)} yüzünden biraz kırıldı');
    }
    return notes;
  }
}

Future<String> nameOf(AppDatabase db, int idolId) async {
  final row = await (db.select(db.playerIdols).join([
    innerJoin(db.generatedCharacters,
        db.generatedCharacters.id.equalsExp(db.playerIdols.characterId)),
  ])
        ..where(db.playerIdols.id.equals(idolId)))
      .getSingleOrNull();
  return row?.readTable(db.generatedCharacters).name ?? 'Üye';
}

Future<void> changeChemistry(AppDatabase db, int a, int b, int delta) async {
  final rel = await (db.select(db.chemistryRelations)
        ..where((t) =>
            (t.idolAId.equals(a) & t.idolBId.equals(b)) |
            (t.idolAId.equals(b) & t.idolBId.equals(a)))
        ..limit(1))
      .getSingleOrNull();
  if (rel == null) return;
  await (db.update(db.chemistryRelations)..where((t) => t.id.equals(rel.id)))
      .write(ChemistryRelationsCompanion(
          chemistryScore:
              Value((rel.chemistryScore + delta).clamp(-100, 100))));
}

import 'dart:math';
import 'package:drift/drift.dart';
import '../../data/database/app_database.dart';
import 'group_manager.dart';
import 'perks.dart';
import 'program_manager.dart' show changeChemistry;
import 'story_catalog.dart';

typedef StoryMember = ({
  PlayerIdol idol,
  GeneratedCharacter char,
  String position
});

/// Birkaç hafta süren üye hikâyeleri. Bölümler normal "karar" olayı olarak
/// gelir; seçim bir sonraki bölümü belirler.
class StoryManager {
  final AppDatabase db;
  final Random _rng;
  StoryManager(this.db, [Random? rng]) : _rng = rng ?? Random();

  static const int chapterGap = 2; // hafta
  static const int restAfterStory = 5; // hafta

  Future<StoryArc?> active(int careerId) => (db.select(db.storyArcs)
        ..where((t) => t.careerId.equals(careerId) & t.status.equals('active'))
        ..limit(1))
      .getSingleOrNull();

  /// Haftalık: sırası gelen bölümü ya da yeni hikâyeyi başlatır.
  Future<String?> advanceWeek(int careerId, int absWeek, int absMonth) async {
    final group = await GroupManager(db).getActiveGroup(careerId);
    if (group == null) return null;
    final waiting = await (db.select(db.events)
          ..where((t) =>
              t.careerId.equals(careerId) &
              t.requiresDecision.equals(true) &
              t.resolved.equals(false))
          ..limit(1))
        .getSingleOrNull();
    if (waiting != null) return null;

    final members = await GroupManager(db).membersFull(group.id);
    final arc = await active(careerId);
    if (arc != null) {
      final me = members.where((m) => m.idol.id == arc.idolId).firstOrNull;
      final other =
          members.where((m) => m.idol.id == arc.partnerId).firstOrNull;
      if (me == null || (arc.partnerId != null && other == null)) {
        await _close(arc.id, 'cancelled', absWeek); // üye gruptan ayrıldı
        return null;
      }
      if (absWeek < arc.nextWeek) return null;
      return _present(careerId, group.id, arc, me, other, absMonth);
    }

    if (absMonth <= group.formationMonth) return null;
    final past = await (db.select(db.storyArcs)
          ..where((t) => t.careerId.equals(careerId)))
        .get();
    final lastEnd = past.fold<int>(-99, (a, s) => max(a, s.nextWeek));
    if (absWeek - lastEnd < restAfterStory || _rng.nextDouble() >= .3) {
      return null;
    }
    final done = past.map((s) => s.storyKey).toSet();
    final options = <(Story, StoryMember, StoryMember?)>[];
    for (final s in kStories) {
      if (done.contains(s.key)) continue;
      final pick = await _cast(s, members);
      if (pick != null) options.add((s, pick.$1, pick.$2));
    }
    if (options.isEmpty) return null;
    final (story, me, other) = options[_rng.nextInt(options.length)];
    final row = await db.into(db.storyArcs).insertReturning(
        StoryArcsCompanion.insert(
            careerId: careerId,
            storyKey: story.key,
            idolId: me.idol.id,
            partnerId: Value(other?.idol.id),
            node: story.nodes.keys.first,
            nextWeek: absWeek));
    return _present(careerId, group.id, row, me, other, absMonth);
  }

  /// Hikâyeye en uygun üyeyi (gerekiyorsa eşini) seçer.
  Future<(StoryMember, StoryMember?)?> _cast(
      Story s, List<StoryMember> members) async {
    final fit = members.where(s.fits).toList();
    if (fit.isEmpty) return null;
    if (!s.pair) return (fit[_rng.nextInt(fit.length)], null);
    // İkili hikâye: arası en bozuk çift
    final ids = members.map((m) => m.idol.id).toList();
    final rels = await (db.select(db.chemistryRelations)
          ..where((t) => t.idolAId.isIn(ids) & t.idolBId.isIn(ids))
          ..orderBy([(t) => OrderingTerm(expression: t.chemistryScore)])
          ..limit(1))
        .get();
    if (rels.isEmpty || rels.first.chemistryScore > 10) return null;
    StoryMember by(int id) => members.firstWhere((m) => m.idol.id == id);
    return (by(rels.first.idolAId), by(rels.first.idolBId));
  }

  Future<String> _present(int careerId, int groupId, StoryArc arc,
      StoryMember me, StoryMember? other, int absMonth) async {
    final story = storyOf(arc.storyKey)!;
    final node = story.nodes[arc.node]!;
    String fill(String s) => fillNames(s, me.char.name, other?.char.name);
    final id = await db.into(db.events).insert(EventsCompanion.insert(
        careerId: careerId,
        groupId: Value(groupId),
        eventType: storyEventType(story.key, arc.node),
        category: const Value('story'),
        title: fill('${story.title}: ${node.title}'),
        description: Value(fill(node.text)),
        monthOccurred: absMonth,
        requiresDecision: const Value(true)));
    for (final m in [me, if (other != null) other]) {
      await db.into(db.eventAffectedIdols).insert(
          EventAffectedIdolsCompanion.insert(eventId: id, idolId: m.idol.id));
    }
    return '📖 ${fill(story.title)}: ${fill(node.title)}';
  }

  /// Karar verildikten sonra hikâyeyi ilerletir. Kazanılan özelliği döndürür.
  Future<Perk?> onResolved(Event ev, int choice) async {
    final ref = parseStoryType(ev.eventType);
    if (ref == null) return null;
    final arc = await active(ev.careerId);
    if (arc == null || arc.storyKey != ref.$1 || arc.node != ref.$2) {
      return null;
    }
    final c = storyOf(ref.$1)!.nodes[ref.$2]!.choices[choice];
    if (arc.partnerId != null && c.bond != 0) {
      await changeChemistry(db, arc.idolId, arc.partnerId!, c.bond);
    }
    final career = await (db.select(db.playerCareers)
          ..where((t) => t.id.equals(ev.careerId)))
        .getSingle();
    final week = ((career.currentYear - 1) * 12 + career.currentMonth - 1) * 4 +
        career.currentWeek;
    if (c.next != null) {
      await (db.update(db.storyArcs)..where((t) => t.id.equals(arc.id))).write(
          StoryArcsCompanion(
              node: Value(c.next!), nextWeek: Value(week + chapterGap)));
      return null;
    }
    await _close(arc.id, 'done', week);
    if (c.perk != null) await PerkBook(db).grant(arc.idolId, c.perk!);
    return c.perk;
  }

  Future<void> _close(int id, String status, int week) =>
      (db.update(db.storyArcs)..where((t) => t.id.equals(id))).write(
          StoryArcsCompanion(status: Value(status), nextWeek: Value(week)));
}

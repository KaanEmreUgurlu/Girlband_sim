// Öğrenci No: 202313171033
import 'package:drift/drift.dart';
import '../../data/database/app_database.dart';

/// Grup kurma, grup istatistikleri (güç + kimya), rakip karşılaştırması
/// ve aylık popülarite trajektorisi.
class GroupManager {
  final AppDatabase db;
  GroupManager(this.db);

  Future<Group?> getActiveGroup(int careerId) {
    return (db.select(db.groups)
          ..where((t) => t.careerId.equals(careerId) & t.status.equals('active'))
          ..limit(1))
        .getSingleOrNull();
  }

  // ---------------- GRUP KURMA ----------------
  // Pozisyonlar yeteneğe göre otomatik atanır (v1).
  Future<int> createGroupAuto({
    required int careerId,
    required String name,
    required int month,
    required List<int> idolIds,
  }) async {
    final rows = await (db.select(db.playerIdols).join([
      innerJoin(db.generatedCharacters,
          db.generatedCharacters.id.equalsExp(db.playerIdols.characterId))
    ])
          ..where(db.playerIdols.id.isIn(idolIds)))
        .get();

    final infos = rows.map((r) {
      final idol = r.readTable(db.playerIdols);
      final ch = r.readTable(db.generatedCharacters);
      return _PickInfo(
        id: idol.id,
        vocal: ch.vocalSkill + idol.vocalBonus,
        dance: ch.danceSkill + idol.danceBonus,
        rap: ch.rapSkill + idol.rapBonus,
        visual: ch.visualScore,
        charisma: ch.charisma,
      );
    }).toList();

    final Map<int, String> positions = {};
    void assignMax(String pos, int Function(_PickInfo) sel) {
      final remaining =
          infos.where((i) => !positions.containsKey(i.id)).toList();
      if (remaining.isEmpty) return;
      remaining.sort((a, b) => sel(b).compareTo(sel(a)));
      positions[remaining.first.id] = pos;
    }

    assignMax('leader', (i) => i.charisma);
    assignMax('main_vocal', (i) => i.vocal);
    assignMax('lead_dancer', (i) => i.dance);
    assignMax('rapper', (i) => i.rap);
    assignMax('visual', (i) => i.visual);
    for (final i in infos) {
      positions.putIfAbsent(i.id, () => 'member');
    }

    final groupId = await db.into(db.groups).insert(GroupsCompanion.insert(
          careerId: careerId,
          groupName: name,
          formationMonth: month,
        ));

    await db.batch((b) {
      for (final i in infos) {
        b.insert(
          db.groupMembers,
          GroupMembersCompanion.insert(
            groupId: groupId,
            idolId: i.id,
            position: positions[i.id]!,
            joinMonth: month,
          ),
        );
      }
    });

    return groupId;
  }

  // ---------------- İSTATİSTİK YARDIMCILARI ----------------

  Future<List<({PlayerIdol idol, GeneratedCharacter char, String position})>>
      membersFull(int groupId) async {
    final rows = await (db.select(db.groupMembers).join([
      innerJoin(db.playerIdols,
          db.playerIdols.id.equalsExp(db.groupMembers.idolId)),
      innerJoin(db.generatedCharacters,
          db.generatedCharacters.id.equalsExp(db.playerIdols.characterId)),
    ])
          ..where(db.groupMembers.groupId.equals(groupId) &
              db.groupMembers.leaveMonth.isNull()))
        .get();

    return rows.map((r) {
      final gm = r.readTable(db.groupMembers);
      return (
        idol: r.readTable(db.playerIdols),
        char: r.readTable(db.generatedCharacters),
        position: gm.position,
      );
    }).toList();
  }

  int memberOverall(PlayerIdol idol, GeneratedCharacter ch) {
    final v = ch.vocalSkill + idol.vocalBonus;
    final d = ch.danceSkill + idol.danceBonus;
    final r = ch.rapSkill + idol.rapBonus;
    final skill = (v + d + r) / 3.0;
    final star = (ch.visualScore + ch.charisma) / 2.0;
    return (skill * 0.7 + star * 0.3).round();
  }

  Future<int> avgChemistryForIds(List<int> ids) async {
    if (ids.length < 2) return 0;
    final rels = await (db.select(db.chemistryRelations)
          ..where((t) => t.idolAId.isIn(ids) & t.idolBId.isIn(ids)))
        .get();
    final pairCount = ids.length * (ids.length - 1) ~/ 2;
    final sum = rels.fold<int>(0, (s, r) => s + r.chemistryScore);
    return (sum / pairCount).round();
  }

  /// Rakip popülaritesini milestone'lar arasında doğrusal interpolasyonla bulur.
  Future<({String name, int popularity})> rivalStatusAt(int month) async {
    final rival = await (db.select(db.rivals)..limit(1)).getSingleOrNull();
    if (rival == null) return (name: 'Rakip', popularity: 0);

    final stones = await (db.select(db.rivalMilestones)
          ..where((t) => t.rivalId.equals(rival.id))
          ..orderBy([(t) => OrderingTerm(expression: t.month)]))
        .get();
    if (stones.isEmpty) return (name: rival.rivalName, popularity: 0);

    if (month <= stones.first.month) {
      return (name: rival.rivalName, popularity: stones.first.popularityValue);
    }
    if (month >= stones.last.month) {
      return (name: rival.rivalName, popularity: stones.last.popularityValue);
    }
    for (int i = 0; i < stones.length - 1; i++) {
      final a = stones[i];
      final b = stones[i + 1];
      if (month >= a.month && month <= b.month) {
        final t = (month - a.month) / (b.month - a.month);
        final pop = a.popularityValue +
            ((b.popularityValue - a.popularityValue) * t).round();
        return (name: rival.rivalName, popularity: pop);
      }
    }
    return (name: rival.rivalName, popularity: stones.last.popularityValue);
  }

  // ---------------- AYLIK TRAJEKTORİ ----------------
  // Popülarite: (güç × 400 × kimya_çarpanı) + şarkı bonusu
  // (Dengelendi — rakibe ulaşmak uzun soluklu bir hedef olsun diye yavaşlatıldı.)
  Future<void> advanceGroupTrajectory(int careerId, int month,
      {int songBonus = 0}) async {
    final g = await getActiveGroup(careerId);
    if (g == null) return;

    final members = await membersFull(g.id);
    if (members.isEmpty) return;

    final ids = members.map((m) => m.idol.id).toList();
    final power = members
            .map((m) => memberOverall(m.idol, m.char))
            .fold<int>(0, (s, o) => s + o) /
        members.length;

    final chem = await avgChemistryForIds(ids);
    final double mult = 1.0 + (chem / 333.0);

    // Star power: en popüler üye (center) grubu hızlandırır
    int maxFame = 0;
    for (final m in members) {
      final f = m.char.startingFame + m.idol.popularityBonus;
      if (f > maxFame) maxFame = f;
    }
    final int starBonus = maxFame * 120;

    int delta = (power * 400 * mult).round() + songBonus + starBonus;
    if (delta < 0) delta = 0;

    final newPop = g.totalPopularity + delta;
    await (db.update(db.groups)..where((t) => t.id.equals(g.id))).write(
      GroupsCompanion(
        totalPopularity: Value(newPop),
        fanbaseSize: Value(newPop * 10),
      ),
    );
  }

  // ---------------- BİREYSEL ŞÖHRET & İÇ REKABET ----------------
  // Her ay: üyeler pozisyon+yeteneğe göre bireysel şöhret kazanır.
  // Şöhret uçurumu büyükse kıskançlık → kimya ve moral düşer.
  Future<void> updateMemberPopularityAndRivalry(int careerId, int month) async {
    final g = await getActiveGroup(careerId);
    if (g == null) return;
    final members = await membersFull(g.id);
    if (members.isEmpty) return;

    // 1) Şöhret kazanımı
    for (final m in members) {
      final w = _positionFameWeight(m.position);
      final overall = memberOverall(m.idol, m.char);
      final gain = (w * (2 + overall / 30.0)).round();
      await (db.update(db.playerIdols)..where((t) => t.id.equals(m.idol.id)))
          .write(PlayerIdolsCompanion(
        popularityBonus: Value(m.idol.popularityBonus + gain),
      ));
    }

    // 2) Kıskançlık: en popüler üye ortalamanın çok üstündeyse gerilim
    final fames = members
        .map((m) => m.char.startingFame + m.idol.popularityBonus)
        .toList();
    final maxFame = fames.reduce((a, b) => a > b ? a : b);
    final avgFame = fames.fold<int>(0, (s, f) => s + f) / fames.length;

    if (avgFame > 0 && maxFame > avgFame * 1.6 && members.length >= 2) {
      // Center'ı bul
      int centerIdolId = members.first.idol.id;
      int best = -1;
      for (final m in members) {
        final f = m.char.startingFame + m.idol.popularityBonus;
        if (f > best) {
          best = f;
          centerIdolId = m.idol.id;
        }
      }
      // Diğer üyelerin morali düşer (favorileştirme algısı)
      for (final m in members) {
        if (m.idol.id == centerIdolId) continue;
        await (db.update(db.playerIdols)..where((t) => t.id.equals(m.idol.id)))
            .write(PlayerIdolsCompanion(
          mood: Value((m.idol.mood - 3).clamp(0, 100)),
        ));
      }
      // Center'ın diğerleriyle kimyası gerilir
      final otherIds =
          members.where((m) => m.idol.id != centerIdolId).map((m) => m.idol.id);
      for (final oid in otherIds) {
        final a = centerIdolId < oid ? centerIdolId : oid;
        final b = centerIdolId < oid ? oid : centerIdolId;
        final rel = await (db.select(db.chemistryRelations)
              ..where((t) => t.idolAId.equals(a) & t.idolBId.equals(b))
              ..limit(1))
            .getSingleOrNull();
        if (rel != null) {
          await (db.update(db.chemistryRelations)
                ..where((t) => t.id.equals(rel.id)))
              .write(ChemistryRelationsCompanion(
            chemistryScore: Value((rel.chemistryScore - 3).clamp(-100, 100)),
          ));
        }
      }
    }
  }

  double _positionFameWeight(String position) {
    switch (position) {
      case 'visual':
        return 1.3;
      case 'main_vocal':
        return 1.2;
      case 'leader':
        return 1.15;
      case 'rapper':
      case 'lead_dancer':
        return 1.0;
      default:
        return 0.8;
    }
  }

  // ---------------- ÇÖKME MEKANİĞİ ----------------

  /// Maaş ödenemediyse grup üyelerinin loyalitisini ve moralini düşürür.
  /// Herhangi bir üyenin loyaliti 20'nin altına düşerse grubu dağıtır.
  /// Grubu dağıttıysa true döner.
  Future<bool> handleDebtAndCheckDisband(int careerId, int month) async {
    final g = await getActiveGroup(careerId);
    if (g == null) return false;

    final memberRows = await (db.select(db.groupMembers)
          ..where(
              (t) => t.groupId.equals(g.id) & t.leaveMonth.isNull()))
        .get();

    bool shouldDisband = false;
    for (final m in memberRows) {
      final idol = await (db.select(db.playerIdols)
            ..where((t) => t.id.equals(m.idolId)))
          .getSingleOrNull();
      if (idol == null) continue;
      final newLoyalty = (idol.loyalty - 20).clamp(0, 100);
      final newMood = (idol.mood - 15).clamp(0, 100);
      await (db.update(db.playerIdols)
            ..where((t) => t.id.equals(idol.id)))
          .write(PlayerIdolsCompanion(
        loyalty: Value(newLoyalty),
        mood: Value(newMood),
      ));
      if (newLoyalty < 20) shouldDisband = true;
    }

    if (shouldDisband) {
      await disbandGroup(
        groupId: g.id,
        careerId: careerId,
        month: month,
        reason: 'Maaşlar ödenemedi. İdoller morallerini kaybederek grubu terk etti.',
      );
      return true;
    }
    return false;
  }

  /// Sadakati çok düşen üyeler gruptan ayrılır. Aktif üye 3'ün altına düşerse
  /// grup tamamen dağılır. Ayrılan üyelerin adlarını ve dağılma bilgisini döner.
  Future<({List<String> departed, bool disbanded})> checkMemberDepartures(
      int careerId, int month) async {
    final g = await getActiveGroup(careerId);
    if (g == null) return (departed: const <String>[], disbanded: false);

    final rows = await (db.select(db.groupMembers).join([
      innerJoin(
          db.playerIdols, db.playerIdols.id.equalsExp(db.groupMembers.idolId)),
      innerJoin(db.generatedCharacters,
          db.generatedCharacters.id.equalsExp(db.playerIdols.characterId)),
    ])
          ..where(db.groupMembers.groupId.equals(g.id) &
              db.groupMembers.leaveMonth.isNull()))
        .get();

    final departed = <String>[];
    int remaining = rows.length;
    for (final row in rows) {
      final gm = row.readTable(db.groupMembers);
      final idol = row.readTable(db.playerIdols);
      final ch = row.readTable(db.generatedCharacters);
      if (idol.loyalty < 12) {
        await (db.update(db.groupMembers)..where((t) => t.id.equals(gm.id)))
            .write(GroupMembersCompanion(leaveMonth: Value(month)));
        await (db.update(db.playerIdols)..where((t) => t.id.equals(idol.id)))
            .write(const PlayerIdolsCompanion(status: Value('released')));
        departed.add(ch.name);
        remaining--;

        await db.into(db.events).insert(EventsCompanion.insert(
              careerId: careerId,
              groupId: Value(g.id),
              eventType: 'member_left',
              category: const Value('intra_group'),
              title: '${ch.name} Gruptan Ayrıldı',
              description: Value(
                  '${ch.name} sadakatini tamamen yitirdi ve grubu terk etti.'),
              monthOccurred: month,
              impactValue: const Value(-50),
              resolved: const Value(true),
            ));
      }
    }

    if (remaining < 3) {
      await disbandGroup(
        groupId: g.id,
        careerId: careerId,
        month: month,
        reason:
            'Çok fazla üye ayrıldı; grup ayakta kalamadı ve dağıldı.',
      );
      return (departed: departed, disbanded: true);
    }
    return (departed: departed, disbanded: false);
  }

  Future<void> disbandGroup({
    required int groupId,
    required int careerId,
    required int month,
    required String reason,
  }) async {
    await (db.update(db.groups)..where((t) => t.id.equals(groupId)))
        .write(const GroupsCompanion(status: Value('disbanded')));

    final memberRows = await (db.select(db.groupMembers)
          ..where(
              (t) => t.groupId.equals(groupId) & t.leaveMonth.isNull()))
        .get();

    for (final m in memberRows) {
      await (db.update(db.groupMembers)
            ..where((t) => t.id.equals(m.id)))
          .write(GroupMembersCompanion(leaveMonth: Value(month)));
      await (db.update(db.playerIdols)
            ..where((t) => t.id.equals(m.idolId)))
          .write(const PlayerIdolsCompanion(status: Value('released')));
    }

    await db.into(db.events).insert(EventsCompanion.insert(
      careerId: careerId,
      groupId: Value(groupId),
      eventType: 'group_disbanded',
      title: 'Grup Dağıldı!',
      description: Value(reason),
      monthOccurred: month,
      impactValue: const Value(-100),
    ));
  }
}

class _PickInfo {
  final int id;
  final int vocal, dance, rap, visual, charisma;
  _PickInfo({
    required this.id,
    required this.vocal,
    required this.dance,
    required this.rap,
    required this.visual,
    required this.charisma,
  });
}

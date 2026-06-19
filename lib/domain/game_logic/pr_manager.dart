// Öğrenci No: 202313171033
import 'dart:math';
import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import '../../data/database/app_database.dart';
import 'event_engine.dart';

/// Oyuncunun parayla başlatabildiği PR / sosyal medya kampanyaları.
class PRCampaign {
  final String key;
  final String name;
  final String description;
  final int cost;
  final IconData icon;
  final Color color;
  final EventEffect effect;        // başarı durumunda
  final double backfireChance;     // ters tepme ihtimali
  final EventEffect backfireEffect;
  final bool needsScandal;         // sadece skandal varken anlamlı

  const PRCampaign({
    required this.key,
    required this.name,
    required this.description,
    required this.cost,
    required this.icon,
    required this.color,
    required this.effect,
    this.backfireChance = 0.0,
    this.backfireEffect = const EventEffect(),
    this.needsScandal = false,
  });
}

class PRResult {
  final bool success;       // false = yetersiz bütçe
  final bool backfired;
  final String message;
  final EventEffect? applied;
  const PRResult({
    required this.success,
    this.backfired = false,
    required this.message,
    this.applied,
  });
}

class PRManager {
  final AppDatabase db;
  final Random _rng = Random();
  PRManager(this.db);

  static const List<PRCampaign> campaigns = [
    PRCampaign(
      key: 'ad_deal',
      name: 'Reklam Anlaşması',
      description: 'Bir markayla reklam çek. Hızlı gelir ama imaj biraz ticarileşir.',
      cost: 0,
      icon: Icons.handshake,
      color: Colors.green,
      effect: EventEffect(money: 3500, followers: 4000, reputation: -2),
      backfireChance: 0.10,
      backfireEffect: EventEffect(money: 1500, reputation: -6, scandalHeat: 8),
    ),
    PRCampaign(
      key: 'fan_meeting',
      name: 'Fan Buluşması',
      description: 'Hayranlarla yüz yüze etkinlik. Sadakat ve itibar yükselir.',
      cost: 1500,
      icon: Icons.groups_2,
      color: Colors.pink,
      effect: EventEffect(followers: 6000, reputation: 5, loyaltyAll: 8, moodAll: 5),
    ),
    PRCampaign(
      key: 'variety_show',
      name: 'Varyete Programı',
      description: 'Popüler bir TV programına çık. Geniş kitleye ulaş.',
      cost: 1000,
      icon: Icons.tv,
      color: Colors.deepPurple,
      effect: EventEffect(followers: 16000, reputation: 6, popularity: 45000),
      backfireChance: 0.15,
      backfireEffect: EventEffect(followers: 5000, reputation: -8, scandalHeat: 12),
    ),
    PRCampaign(
      key: 'social_campaign',
      name: 'Sosyal Medya Kampanyası',
      description: 'Hashtag ve içerik dalgası. Takipçi patlaması hedefler.',
      cost: 2000,
      icon: Icons.tag,
      color: Colors.blue,
      effect: EventEffect(followers: 28000, popularity: 25000),
      backfireChance: 0.08,
      backfireEffect: EventEffect(followers: 6000, scandalHeat: 10),
    ),
    PRCampaign(
      key: 'charity',
      name: 'Hayır İşi / Bağış',
      description: 'Bir sosyal sorumluluk projesi. İtibarı güçlü şekilde artırır.',
      cost: 3000,
      icon: Icons.volunteer_activism,
      color: Colors.teal,
      effect: EventEffect(reputation: 15, followers: 8000, moodAll: 3),
    ),
    PRCampaign(
      key: 'comeback_teaser',
      name: 'İmaj Tazeleme (Teaser)',
      description: 'Yeni konsept fragmanı yayınla. Heyecan ve popülarite yarat.',
      cost: 1500,
      icon: Icons.auto_awesome,
      color: Colors.orange,
      effect: EventEffect(popularity: 55000, followers: 10000, moodAll: 2),
    ),
    PRCampaign(
      key: 'crisis_pr',
      name: 'Kriz Yönetimi',
      description: 'Profesyonel PR ekibiyle skandalı söndür. Sadece kriz anında işe yarar.',
      cost: 2500,
      icon: Icons.local_fire_department,
      color: Colors.red,
      effect: EventEffect(scandalHeat: -45, reputation: 8),
      needsScandal: true,
    ),
  ];

  /// Kampanyayı çalıştırır. Bütçe yetmezse success=false döner.
  Future<PRResult> runCampaign(int careerId, int month, PRCampaign c) async {
    final group = await (db.select(db.groups)
          ..where((t) =>
              t.careerId.equals(careerId) & t.status.equals('active'))
          ..limit(1))
        .getSingleOrNull();
    if (group == null) {
      return const PRResult(success: false, message: 'Önce bir grup kurmalısın.');
    }

    final wallet = await (db.select(db.currencyWallets)
          ..where((t) => t.careerId.equals(careerId)))
        .getSingleOrNull();
    if (wallet == null || wallet.fanPoints < c.cost) {
      return PRResult(
          success: false,
          message: 'Yetersiz bütçe. Gerekli: ${c.cost}₺, mevcut: ${wallet?.fanPoints ?? 0}₺');
    }

    // Maliyeti düş
    await (db.update(db.currencyWallets)
          ..where((t) => t.careerId.equals(careerId)))
        .write(CurrencyWalletsCompanion(
            fanPoints: Value(wallet.fanPoints - c.cost)));

    // Başarı mı, ters mi?
    final backfired = _rng.nextDouble() < c.backfireChance;
    final eff = backfired ? c.backfireEffect : c.effect;

    await _applyEffect(careerId, group.id, eff);

    final msg = backfired
        ? '${c.name} ters tepti! ${_describe(eff)}'
        : '${c.name} başarılı! ${_describe(eff)}';

    // Akışa kaydet
    await db.into(db.events).insert(EventsCompanion.insert(
          careerId: careerId,
          groupId: Value(group.id),
          eventType: 'pr_${c.key}',
          category: const Value('pr'),
          title: backfired ? '${c.name} (Ters Tepti)' : c.name,
          description: Value(msg),
          monthOccurred: month,
          impactValue: Value(eff.popularity),
          resolved: const Value(true),
          resolutionOutcome: Value(_describe(eff)),
        ));

    return PRResult(
        success: true, backfired: backfired, message: msg, applied: eff);
  }

  // EventEngine ile aynı mantık (tekrar etmemek için sade kopya).
  Future<void> _applyEffect(int careerId, int groupId, EventEffect e) async {
    if (e.money != 0) {
      final w = await (db.select(db.currencyWallets)
            ..where((t) => t.careerId.equals(careerId)))
          .getSingleOrNull();
      if (w != null) {
        await (db.update(db.currencyWallets)
              ..where((t) => t.careerId.equals(careerId)))
            .write(CurrencyWalletsCompanion(
                fanPoints: Value((w.fanPoints + e.money).clamp(0, 1 << 31))));
      }
    }

    final g = await (db.select(db.groups)..where((t) => t.id.equals(groupId)))
        .getSingleOrNull();
    if (g == null) return;

    await (db.update(db.groups)..where((t) => t.id.equals(groupId))).write(
      GroupsCompanion(
        totalPopularity: Value((g.totalPopularity + e.popularity).clamp(0, 1 << 31)),
        reputation: Value((g.reputation + e.reputation).clamp(0, 100)),
        socialFollowers: Value((g.socialFollowers + e.followers).clamp(0, 1 << 31)),
        scandalHeat: Value((g.scandalHeat + e.scandalHeat).clamp(0, 100)),
      ),
    );

    if (e.moodAll != 0 || e.loyaltyAll != 0) {
      final members = await (db.select(db.groupMembers)
            ..where(
                (t) => t.groupId.equals(groupId) & t.leaveMonth.isNull()))
          .get();
      for (final m in members) {
        final idol = await (db.select(db.playerIdols)
              ..where((t) => t.id.equals(m.idolId)))
            .getSingleOrNull();
        if (idol == null) continue;
        await (db.update(db.playerIdols)..where((t) => t.id.equals(idol.id)))
            .write(PlayerIdolsCompanion(
          mood: Value((idol.mood + e.moodAll).clamp(0, 100)),
          loyalty: Value((idol.loyalty + e.loyaltyAll).clamp(0, 100)),
        ));
      }
    }
  }

  String _describe(EventEffect e) =>
      e.badges.map((b) => b.text).join('  •  ');
}

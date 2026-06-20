// Öğrenci No: 202313171033
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import '../../data/database/app_database.dart';
import '../../providers/database_provider.dart';
import 'character_generator.dart';
import 'training_manager.dart';
import 'chemistry_calculator.dart';
import 'group_manager.dart';
import 'song_manager.dart';
import 'event_engine.dart';

final gameClockProvider = Provider<GameClock>((ref) {
  return GameClock(ref.watch(databaseProvider));
});

class GameClock {
  final AppDatabase db;
  late final CharacterGenerator _generator;
  late final TrainingManager _training;
  late final ChemistryCalculator _chemistry;
  late final GroupManager _group;
  late final SongManager _songs;
  late final EventEngine _events;
  final Random _random = Random();

  static const int monthlyTraineeCount = 5;
  static const int startingCapital = 6000; // başlangıç sermayesi

  GameClock(this.db) {
    _generator = CharacterGenerator(db);
    _training = TrainingManager(db);
    _chemistry = ChemistryCalculator(db);
    _group = GroupManager(db);
    _songs = SongManager(db);
    _events = EventEngine(db);
  }

  Future<int> startNewCareer({String agencyName = 'Yıldız Ajans'}) async {
    // Aktif kariyer(ler)i önce arşivle, sonra kapat
    final actives = await (db.select(db.playerCareers)
          ..where((t) => t.status.equals('active')))
        .get();
    for (final a in actives) {
      await _group.archiveCareer(a.id);
    }
    await (db.update(db.playerCareers)..where((t) => t.status.equals('active')))
        .write(const PlayerCareersCompanion(status: Value('ended')));

    final lastCareer = await (db.select(db.playerCareers)
          ..orderBy([(t) => OrderingTerm.desc(t.careerNumber)])
          ..limit(1))
        .getSingleOrNull();
    final int nextNumber = (lastCareer?.careerNumber ?? 0) + 1;

    final cleanName =
        agencyName.trim().isEmpty ? 'Yıldız Ajans' : agencyName.trim();
    final newCareerId = await db.into(db.playerCareers).insert(
          PlayerCareersCompanion.insert(
            careerNumber: nextNumber,
            agencyName: Value(cleanName),
            startedAt: DateTime.now(),
            status: const Value('active'),
          ),
        );

    // Başlangıç sermayesini cüzdana koy
    await db.into(db.currencyWallets).insert(
          CurrencyWalletsCompanion.insert(
            careerId: newCareerId,
            fanPoints: const Value(startingCapital),
          ),
        );

    // Stajyer kadrosu + paket havuzu + koç havuzu
    await _generator.generateRosterForCareer(newCareerId);

    return newCareerId;
  }

  Future<PlayerCareer?> getActiveCareer() async {
    return await (db.select(db.playerCareers)
          ..where((t) => t.status.equals('active'))
          ..limit(1))
        .getSingleOrNull();
  }

  /// Bir HAFTA ilerletir.
  /// - Her hafta: chart ilerlemesi + olaylar (grup varsa).
  /// - Ay sınırında (her 4. hafta): eğitim, maaş, gelir, kimya, popülarite,
  ///   sezon hesabı, borç/çöküş kontrolü.
  /// Eğitim/olay özetini döndürür.
  Future<TrainingReport> advanceWeek(PlayerCareer currentCareer) async {
    int nextWeek = currentCareer.currentWeek + 1;
    int nextMonth = currentCareer.currentMonth;
    int nextYear = currentCareer.currentYear;
    bool isNewMonth = false;
    if (nextWeek > 4) {
      nextWeek = 1;
      isNewMonth = true;
      nextMonth += 1;
      if (nextMonth > 12) {
        nextMonth = 1;
        nextYear += 1;
      }
    }

    final report = TrainingReport();
    report.isNewMonth = isNewMonth;

    // ── AY SINIRI: ekonomi, eğitim, kimya, popülarite ──
    if (isNewMonth) {
      final monthReport =
          await _training.runMonthlyTraining(currentCareer.id, nextMonth);
      _copyMonthlyInto(report, monthReport);

      await _chemistry.updateMonthlyChemistry(currentCareer.id, nextMonth);

      if (report.idolSalaryDebt > 0) {
        report.groupDisbanded = await _group.handleDebtAndCheckDisband(
            currentCareer.id, nextMonth);
      }

      if (!report.groupDisbanded) {
        // Önce bireysel şöhret + iç rekabet, sonra trajektori (star power için)
        await _group.updateMemberPopularityAndRivalry(
            currentCareer.id, nextMonth);
        final songBonus =
            await _songs.computeMonthlySongPopBonus(currentCareer.id);
        await _group.advanceGroupTrajectory(currentCareer.id, nextMonth,
            songBonus: songBonus);

        // Yıl sonu (yeni yıla geçildi) → ödül töreni
        if (nextMonth == 1) {
          final award =
              await _group.runYearEndAwards(currentCareer.id, nextMonth, nextYear);
          report.awardWon = award.won;
          report.awardTitle = award.title;
        }
      }
    }

    // ── PRE-DEBUT: stajyer pazarı (popüler aday başka ajansa kaçabilir) ──
    await _processTraineeMarket(currentCareer.id, nextMonth);

    // ── HER HAFTA: chart + olaylar ──
    if (!report.groupDisbanded) {
      await _songs.advanceWeeklyCharts(currentCareer.id, nextMonth);

      final evt = await _events.generateWeeklyEvents(currentCareer.id,
          nextMonth, isNewMonth);
      report.eventHeadlines = evt.headlines;
      report.pendingDecisions = evt.pending;

      // Ay sınırında düşük sadakatli üyeler ayrılabilir / grup dağılabilir
      if (isNewMonth) {
        final dep = await _group.checkMemberDepartures(
            currentCareer.id, nextMonth);
        report.departedMembers = dep.departed;
        if (dep.disbanded) report.groupDisbanded = true;

        // Skandal ısısı kritikse grup dağılır
        if (!report.groupDisbanded) {
          final scandalDead =
              await _group.checkScandalCollapse(currentCareer.id, nextMonth);
          if (scandalDead) report.groupDisbanded = true;
        }
      }
    }

    // Takvimi ilerlet
    await (db.update(db.playerCareers)
          ..where((t) => t.id.equals(currentCareer.id)))
        .write(PlayerCareersCompanion(
      currentWeek: Value(nextWeek),
      currentMonth: Value(nextMonth),
      currentYear: Value(nextYear),
    ));

    return report;
  }

  /// Debüt öncesi: alınmayan POPÜLER aday (%18/hafta) başka ajansa gider
  /// ve şirketi sosyal medyada eleştirir. Grup kurulduysa ya da kadro
  /// dolduysa pazar kapanır.
  Future<void> _processTraineeMarket(int careerId, int month) async {
    final group = await (db.select(db.groups)
          ..where((t) =>
              t.careerId.equals(careerId) & t.status.equals('active'))
          ..limit(1))
        .getSingleOrNull();
    if (group != null) return; // grup kuruldu → pazar kapalı

    // Şirketteki idol sayısı (kadro dolduysa pazar kapanır)
    final hired = await (db.select(db.playerIdols)
          ..where((t) => t.careerId.equals(careerId)))
        .get();
    if (hired.length >= 20) return;
    final hiredCharIds = hired.map((i) => i.characterId).toSet();

    if (_random.nextDouble() > 0.18) return;

    // Alınmamış, müsait, ünlü (fame>=70) adaylar
    final famous = await (db.select(db.generatedCharacters)
          ..where((t) =>
              t.careerId.equals(careerId) &
              t.recruitStatus.equals('available') &
              t.startingFame.isBiggerOrEqualValue(70)))
        .get();
    final pool = famous.where((c) => !hiredCharIds.contains(c.id)).toList();
    if (pool.isEmpty) return;

    // En ünlüsü gider
    pool.sort((a, b) => b.startingFame.compareTo(a.startingFame));
    final leaver = pool.first;
    await (db.update(db.generatedCharacters)
          ..where((t) => t.id.equals(leaver.id)))
        .write(const GeneratedCharactersCompanion(
            recruitStatus: Value('left')));

    await db.into(db.events).insert(EventsCompanion.insert(
          careerId: careerId,
          eventType: 'trainee_left',
          category: const Value('social'),
          title: '${leaver.name} Başka Ajansa İmza Attı',
          description: Value(
              '${leaver.name} (popülerlik ${leaver.startingFame}) seni beklemedi ve rakip bir ajansa katıldı. Sosyal medyada şirketin hakkında olumsuz konuştu.'),
          monthOccurred: month,
          impactValue: const Value(-5),
          resolved: const Value(true),
        ));
  }

  void _copyMonthlyInto(TrainingReport dst, TrainingReport src) {
    dst.broadcastIncome = src.broadcastIncome;
    dst.isStreamIncome = src.isStreamIncome;
    dst.totalSalaryPaid = src.totalSalaryPaid;
    dst.idolSalaryPaid = src.idolSalaryPaid;
    dst.idolSalaryDebt = src.idolSalaryDebt;
    dst.totalGain = src.totalGain;
    dst.endingBalance = src.endingBalance;
    dst.quitCoaches = src.quitCoaches;
  }
}

/// Sezon: aydan türetilir. Yaz=hareketli türler, Kış=slow türler avantajlı.
enum Season { ilkbahar, yaz, sonbahar, kis }

Season seasonForMonth(int month) {
  if (month >= 3 && month <= 5) return Season.ilkbahar;
  if (month >= 6 && month <= 8) return Season.yaz;
  if (month >= 9 && month <= 11) return Season.sonbahar;
  return Season.kis;
}

String seasonLabel(Season s) {
  switch (s) {
    case Season.ilkbahar:
      return 'İlkbahar 🌸';
    case Season.yaz:
      return 'Yaz ☀️';
    case Season.sonbahar:
      return 'Sonbahar 🍂';
    case Season.kis:
      return 'Kış ❄️';
  }
}

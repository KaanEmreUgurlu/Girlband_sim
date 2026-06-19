// Öğrenci No: 202313171033
import 'package:drift/drift.dart';
import '../../data/database/app_database.dart';
import 'song_manager.dart';

/// Aylık eğitim motoru. game_clock.advanceMonth içinden çağrılır.
/// - Tutulan her koçun maaşı bütçeden düşer (bütçe yetmezse koç işten ayrılır).
/// - Her koç, kendi disiplininde TÜM aktif idollere artış uygular.
/// - Artış farklıdır: kalan potansiyel boşluğu + yatkınlık + ruh hali belirler.
///   Böylece potansiyel hiç gösterilmeden, kimin büyümeye devam ettiğinden anlaşılır.
class TrainingManager {
  final AppDatabase db;
  TrainingManager(this.db);

  /// Bir ay ilerlerken çağrılır. Eğitim özetini döndürür (UI'da gösterilebilir).
  Future<TrainingReport> runMonthlyTraining(int careerId, int month) async {
    final report = TrainingReport();

    // 1) Bütçeyi al
    final wallet = await (db.select(db.currencyWallets)
          ..where((w) => w.careerId.equals(careerId)))
        .getSingleOrNull();
    if (wallet == null) return report;
    int balance = wallet.fanPoints;

    // --- GELİR: yayın (debut öncesi) + stream (debut sonrası) ---
    final songMgr = SongManager(db);
    final streamIncome = await songMgr.computeMonthlyStreamIncome(careerId);
    if (streamIncome > 0) {
      // Grup varsa stream geliri; broadcast gelirini tamamen geçer
      balance += streamIncome;
      report.broadcastIncome = streamIncome;
      report.isStreamIncome = true;
    } else {
      final income = await _computeBroadcastIncome(careerId);
      balance += income;
      report.broadcastIncome = income;
    }

    // --- GİDER: idol maaşları (sadece aktif gruptaki üyeler) ---
    final idolSalary = await songMgr.computeIdolSalaries(careerId);
    if (idolSalary > 0) {
      if (balance >= idolSalary) {
        balance -= idolSalary;
        report.idolSalaryPaid = idolSalary;
      } else {
        report.idolSalaryPaid = balance;
        report.idolSalaryDebt = idolSalary - balance;
        balance = 0;
      }
    }

    // 2) Tutulan koçlar
    final hiredCoaches = await (db.select(db.coaches)
          ..where((c) => c.careerId.equals(careerId) & c.isHired.equals(true)))
        .get();
    if (hiredCoaches.isEmpty) {
      // Koç tutulmasa bile yayın geliri kasaya işlenmeli.
      await (db.update(db.currencyWallets)
            ..where((w) => w.careerId.equals(careerId)))
          .write(CurrencyWalletsCompanion(fanPoints: Value(balance)));
      report.endingBalance = balance;
      return report;
    }

    // 3) Şirketteki aktif idoller + karakter verileri (join)
    final rows = await (db.select(db.playerIdols).join([
      innerJoin(db.generatedCharacters,
          db.generatedCharacters.id.equalsExp(db.playerIdols.characterId))
    ])..where(db.playerIdols.careerId.equals(careerId) &
            db.playerIdols.status.equals('active')))
        .get();

    final idols = rows
        .map((r) => (
              idol: r.readTable(db.playerIdols),
              char: r.readTable(db.generatedCharacters),
            ))
        .toList();

    // Birikecek güncellemeleri idol bazında topla (tek yazma için)
    final Map<int, _IdolDelta> deltas = {};
    _IdolDelta deltaFor(int idolId) =>
        deltas.putIfAbsent(idolId, () => _IdolDelta());

    // 4) Her koç için: maaş öde, sonra herkese eğit
    for (final coach in hiredCoaches) {
      if (balance < coach.monthlySalary) {
        // Bütçe yetmiyor → koç işten ayrılır, bu ay eğitmez
        await (db.update(db.coaches)..where((c) => c.id.equals(coach.id)))
            .write(const CoachesCompanion(isHired: Value(false)));
        report.quitCoaches.add(coach.name);
        continue;
      }
      balance -= coach.monthlySalary;
      report.totalSalaryPaid += coach.monthlySalary;

      for (final e in idols) {
        final gain = _computeGain(coach, e.idol, e.char);
        if (gain <= 0) continue;
        final d = deltaFor(e.idol.id);
        switch (coach.discipline) {
          case 'vocal':
            d.vocal += gain;
            d.revealVocal = true;
            break;
          case 'dance':
            d.dance += gain;
            d.revealDance = true;
            break;
          case 'rap':
            d.rap += gain;
            d.revealRap = true;
            break;
        }
        d.fatigue += 4; // her seans biraz yorar
        report.totalGain += gain;
      }
    }

    // 5) Aylık doğal dinlenme (-10 fatigue) + eğitim yorgunluğu, sonra yaz
    for (final e in idols) {
      final d = deltas[e.idol.id];
      final idol = e.idol;

      // fatigue: önce dinlenme, sonra eğitim yorgunluğu, 0..100 sınırla
      int newFatigue = idol.fatigue - 10 + (d?.fatigue ?? 0);
      newFatigue = newFatigue.clamp(0, 100);

      // BIG5 — Nevrotiklik ruh halini yönetir.
      // Dinlenmişse moral artar, aşırı yorgunsa düşer; nevrotikte düşüş büyür.
      final int newMood =
          _computeMood(idol.mood, newFatigue, e.char.neuroticism);

      if (d == null) {
        // Sadece dinlenme + ruh hali değişti
        await (db.update(db.playerIdols)..where((t) => t.id.equals(idol.id)))
            .write(PlayerIdolsCompanion(
          fatigue: Value(newFatigue),
          mood: Value(newMood),
        ));
        continue;
      }

      await (db.update(db.playerIdols)..where((t) => t.id.equals(idol.id)))
          .write(PlayerIdolsCompanion(
        vocalBonus: Value(idol.vocalBonus + d.vocal),
        danceBonus: Value(idol.danceBonus + d.dance),
        rapBonus: Value(idol.rapBonus + d.rap),
        fatigue: Value(newFatigue),
        mood: Value(newMood),
      ));

      // Yetenek açma bayrakları generated_characters üzerinde
      final reveal = GeneratedCharactersCompanion(
        isVocalRevealed:
            d.revealVocal ? const Value(true) : const Value.absent(),
        isDanceRevealed:
            d.revealDance ? const Value(true) : const Value.absent(),
        isRapRevealed: d.revealRap ? const Value(true) : const Value.absent(),
      );
      await (db.update(db.generatedCharacters)
            ..where((t) => t.id.equals(e.char.id)))
          .write(reveal);
    }

    // 6) Bütçeyi güncelle
    await (db.update(db.currencyWallets)
          ..where((w) => w.careerId.equals(careerId)))
        .write(CurrencyWalletsCompanion(fanPoints: Value(balance)));

    report.endingBalance = balance;
    return report;
  }

  /// Yayın geliri = taban + reyting bonusu (yüksek notlu stajyer) + ŞÖHRET bonusu.
  /// Şirketteki popüler idoller reytingi yükseltir → popüler aday almak kârlıdır.
  Future<int> _computeBroadcastIncome(int careerId) async {
    const int baseBroadcast = 600;
    const int perHighGrade = 70;
    const int ratingsCap = 2000;
    const int highGradeThreshold = 75; // auditionScore eşiği

    final highGrade = await (db.select(db.generatedCharacters)
          ..where((t) =>
              t.careerId.equals(careerId) &
              t.auditionScore.isBiggerOrEqualValue(highGradeThreshold)))
        .get();

    int bonus = highGrade.length * perHighGrade;
    if (bonus > ratingsCap) bonus = ratingsCap;

    // ŞÖHRET bonusu: şirkete alınmış idollerin toplam şöhreti reytinge döner
    final hired = await (db.select(db.playerIdols).join([
      innerJoin(db.generatedCharacters,
          db.generatedCharacters.id.equalsExp(db.playerIdols.characterId)),
    ])
          ..where(db.playerIdols.careerId.equals(careerId) &
              db.playerIdols.status.equals('active')))
        .get();
    int fameBonus = 0;
    for (final row in hired) {
      final ch = row.readTable(db.generatedCharacters);
      final idol = row.readTable(db.playerIdols);
      fameBonus += ((ch.startingFame + idol.popularityBonus) * 6);
    }
    if (fameBonus > 3000) fameBonus = 3000;

    return baseBroadcast + bonus + fameBonus;
  }

  /// Yorgunluk ve nevrotikliğe göre yeni ruh hali (0..100).
  int _computeMood(int mood, int fatigue, int neuroticism) {
    int delta;
    if (fatigue >= 70) {
      delta = -6; // aşırı çalışma
    } else if (fatigue <= 35) {
      delta = 4; // dinlenmiş ve mutlu
    } else {
      delta = 1;
    }
    // Nevrotiklik: negatif kayışı büyütür, pozitif toparlanmayı yavaşlatır
    if (delta < 0) {
      delta = (delta * (1 + neuroticism / 100.0)).round();
    } else {
      delta = (delta * (1 - neuroticism / 250.0)).round();
    }
    return (mood + delta).clamp(0, 100);
  }

  /// Tek bir koçun tek bir idole bu ay vereceği artış.
  int _computeGain(Coach coach, PlayerIdol idol, GeneratedCharacter char) {
    final int base;
    final int bonus;
    final int potential;
    switch (coach.discipline) {
      case 'vocal':
        base = char.vocalSkill;
        bonus = idol.vocalBonus;
        potential = char.vocalPotential;
        break;
      case 'dance':
        base = char.danceSkill;
        bonus = idol.danceBonus;
        potential = char.dancePotential;
        break;
      case 'rap':
      default:
        base = char.rapSkill;
        bonus = idol.rapBonus;
        potential = char.rapPotential;
        break;
    }

    final int current = base + bonus;
    final int room = potential - current;
    if (room <= 0) return 0; // tavan → plato (büyüme durur, fark burada görünür)

    // Azalan verim: tavana yakınken küçülür (0.15..1.0)
    final double diminishing = (room / 50).clamp(0.15, 1.0);
    // Yatkınlık: birincil disiplinde daha hızlı öğrenir
    final double affinity = (char.primaryDiscipline == coach.discipline) ? 1.3 : 1.0;
    // Ruh hali ve yorgunluk öğrenmeyi etkiler
    final double moodF = idol.mood / 100.0;
    final double fatigueF = (100 - idol.fatigue) / 100.0;
    // BIG5 — Özdisiplin: disiplinli idoller daha verimli çalışır (0.8x..1.2x)
    final double conscF = 0.8 + char.conscientiousness / 250.0;

    double raw = coach.quality * affinity * diminishing * moodF * fatigueF * conscF;
    int gain = raw.round();

    // Oda varsa en az 1 ilerlesin (yavaş da olsa kıpırdasın), ama tavanı aşma
    if (gain < 1 && room > 0 && moodF > 0.2) gain = 1;
    if (gain > room) gain = room;
    return gain;
  }
}

class _IdolDelta {
  int vocal = 0;
  int dance = 0;
  int rap = 0;
  int fatigue = 0;
  bool revealVocal = false;
  bool revealDance = false;
  bool revealRap = false;
}

class TrainingReport {
  bool isNewMonth = false; // bu tik ay sınırı mı (ekonomi işledi mi)
  int broadcastIncome = 0;
  bool isStreamIncome = false;
  int totalSalaryPaid = 0;  // koç maaşı
  int idolSalaryPaid = 0;   // idol maaşı (ödenen kısım)
  int idolSalaryDebt = 0;   // idol maaşı (ödenemeyen kısım → çöküş tetikler)
  bool groupDisbanded = false;
  int totalGain = 0;
  int endingBalance = 0;
  List<String> quitCoaches = [];
  // Olay motoru çıktısı
  List<String> eventHeadlines = [];
  int pendingDecisions = 0;
  List<String> departedMembers = [];
}

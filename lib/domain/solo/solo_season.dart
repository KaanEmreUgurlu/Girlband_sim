part of 'solo_game.dart';

// Takvim: 12 hafta hazırlık, 8 hafta kamp. Yalnızca 'takvim' işaretli kayıtlar.

/// Ajansların tek seçme günü (sezon haftası).
const Map<String, int> kAuditionWeek = {
  'kozmik': 7,
  'gece_sefasi': 9,
  'neon_kugu': 11,
  'manifesto': 12,
};

/// Sezon haftasındaki sahne: hocanın gösterisi ya da yarışma.
const Map<int, String> kStageWeek = {
  3: 'gosteri',
  4: 'yarisma',
  8: 'gosteri',
  10: 'yarisma',
};

extension SoloSeason on SoloGame {
  static const int prepWeeks = 12, campWeeks = 8, contestEnergy = 20;
  static const List<int> campEvals = [4, 6, 8];

  bool get timed => s.flags.contains('takvim');
  int get seasonNo => s.last['sezon'] ?? 1;
  int get seasonWeek => s.week - (s.last['sezon_bas'] ?? 0);

  /// Bu haftanın sahnesi; yoksa ya da çıkıldıysa null.
  String? get stageNow {
    if (!timed || s.phase != SoloPhase.hazirlik) return null;
    final kind = kStageWeek[seasonWeek];
    return kind == null || s.used.contains('sahne_etkinlik') ? null : kind;
  }

  String? stageBlocked() => stageNow == null
      ? 'Bu hafta sahne yok.'
      : s.event != null
          ? 'Önce seni bekleyen olaya karar ver.'
          : s.slots < 1
              ? 'Bu hafta doldu.'
              : s.energy < contestEnergy
                  ? 'Sahneye böyle yorgun çıkılmaz.'
                  : null;

  /// Sahneye çıkar. [performance] 0..1; -1 ise mini oyun geçilmiştir.
  String stage(double performance) {
    final why = stageBlocked();
    if (why != null) return why;
    final contest = stageNow == 'yarisma';
    final p = performance < 0 ? .4 : performance;
    final score = skillFor(agencyOf('manifesto')) +
        p * 30 +
        s.charm * .2 +
        _rng.nextInt(10);
    final won = score >= (contest ? 62 : 45) + hard * 4;
    s
      ..slots -= 1
      ..energy -= contestEnergy
      ..used.add('sahne_etkinlik')
      ..fear -= 12
      ..charm += contest ? 4 : 2
      ..lastPlace = 'sahne';
    s.last['sahne'] = (s.last['sahne'] ?? 0) + 1;
    final fans = contest ? (won ? 400 : 80) : (won ? 60 : 20);
    s.fans += fans;
    s.mood += won ? 10 : -4;
    if (contest && won) s.money += 1500;
    _clamp();
    final head = contest
        ? (won ? 'Yarışmayı kazandın: +1500₺.' : 'Bu kez olmadı ama sahnedeydin.')
        : (won ? 'Hoca ilk kez seni alkışladı.' : 'Hoca: "Heyecanını yen."');
    return '$head Takipçi +$fans · Sahne deneyimi arttı';
  }

  /// Sahne görmüş aday jüri karşısında daha rahat.
  int get stagePoints => timed ? min(6, (s.last['sahne'] ?? 0) * 2) : 0;

  String? seasonAuditionBlock(Agency a) {
    if (!timed) return null;
    final at = kAuditionWeek[a.key]!;
    if (s.flags.contains('secme:${a.key}') || seasonWeek > at) {
      return 'Bu sezonluk kapı kapandı.';
    }
    return seasonWeek < at ? 'Seçme $at. haftada.' : null;
  }

  /// Üst üste aynı ders giderek az öğretir.
  double lessonFreshness(Skill k) {
    if (!timed || career) return 1;
    final same = s.last['seri'] == k.index;
    final n = same ? (s.last['seri_n'] ?? 0) + 1 : 0;
    s.last['seri'] = k.index;
    s.last['seri_n'] = n;
    return 1 / (1 + .35 * n);
  }

  // Sezon biterse bir sezon daha; ikincisi de biterse hikâye kapanır.
  void _seasonTurn(List<String> notes) {
    if (!timed || trainee || seasonWeek <= prepWeeks) return;
    if (seasonNo >= 2) {
      _finish(Ending.veda);
      notes.add('İki sezon geçti, kapılar kapandı.');
      return;
    }
    s.last['sezon'] = 2;
    s.last['sezon_bas'] = s.week - 1;
    s.flags.removeWhere((f) => f.startsWith('secme:'));
    s.mood -= 10;
    notes.add('Sezon bitti. Bir sezon daha var; bu kez baraj daha yüksek.');
  }

  /// Kampta sıradaki değerlendirmeye kalan hafta.
  int get weeksToEval => !timed
      ? SoloGame.evalEvery - s.traineeWeek % SoloGame.evalEvery
      : (campEvals.firstWhere((w) => w > s.traineeWeek,
              orElse: () => campWeeks) -
          s.traineeWeek);

  int get nextCut => SoloGame.cuts[!timed
      ? (s.traineeWeek ~/ SoloGame.evalEvery).clamp(0, 2)
      : campEvals.where((w) => w <= s.traineeWeek).length.clamp(0, 2)];
}

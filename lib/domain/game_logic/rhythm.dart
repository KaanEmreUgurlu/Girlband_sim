import 'dart:math';

enum Verdict { perfect, good, miss }

enum RhythmLevel {
  kolay('Kolay', 1, .08),
  normal('Normal', 2, .12),
  zor('Zor', 3, .15);

  const RhythmLevel(this.label, this.density, this.maxBonus);
  final String label;
  final int density;
  final double maxBonus; // konser hasılatına en fazla katkı
}

class RhythmNote {
  final int ms, lane;
  Verdict? verdict;
  RhythmNote(this.ms, this.lane);
}

/// Ritim oyununun kuralları; ekrandan ve sesten bağımsızdır.
class RhythmJudge {
  static const int perfectMs = 75, goodMs = 150;

  final RhythmLevel level;
  final List<RhythmNote> notes;
  int combo = 0, bestCombo = 0;
  RhythmJudge(this.level, List<(int, int, int)> chart)
      : notes = [
          for (final n in chart)
            if (n.$3 <= level.density) RhythmNote(n.$1, n.$2)
        ];

  /// Şeride dokunma. Yakında nota yoksa null (ceza da yok).
  Verdict? hit(int lane, int ms) {
    RhythmNote? best;
    for (final n in notes) {
      if (n.verdict != null || n.lane != lane) continue;
      if ((n.ms - ms).abs() > goodMs) continue;
      if (best == null || (n.ms - ms).abs() < (best.ms - ms).abs()) best = n;
    }
    if (best == null) return null;
    final v =
        (best.ms - ms).abs() <= perfectMs ? Verdict.perfect : Verdict.good;
    best.verdict = v;
    bestCombo = max(bestCombo, ++combo);
    return v;
  }

  /// Süresi geçen notaları kaçırıldı sayar; kaç tane olduğunu döndürür.
  int sweep(int ms) {
    var missed = 0;
    for (final n in notes) {
      if (n.verdict == null && ms - n.ms > goodMs) {
        n.verdict = Verdict.miss;
        missed++;
      }
    }
    if (missed > 0) combo = 0;
    return missed;
  }

  int count(Verdict v) => notes.where((n) => n.verdict == v).length;

  /// 0..1; yarıda bırakılırsa çalınmayan notalar sıfır sayılır.
  double get accuracy => notes.isEmpty
      ? 0
      : (count(Verdict.perfect) + count(Verdict.good) * .6) / notes.length;

  double get bonus => accuracy * level.maxBonus;

  int get stars => accuracy >= .9
      ? 3
      : accuracy >= .65
          ? 2
          : accuracy >= .35
              ? 1
              : 0;
}

part of 'solo_game.dart';

/// Kariyer yatırımları: dönem başı gelir getirir, ara sıra zarar yazar.
enum Venture {
  ev('Kiralık daire', 'Az ama düzenli kira', 40000, 900, 900, .05),
  mekan('Prova kafesi', 'Dolarsa güzel, boşsa gider yazar', 90000, 2800, 3000,
      .2),
  moda('Moda hattı', 'Ünün sattırır; tutmayan sezon pahalıya patlar', 180000,
      7000, 6000, .32);

  const Venture(
      this.label, this.text, this.price, this.gain, this.loss, this.risk);
  final String label, text;
  final int price, gain, loss;
  final double risk;
}

extension SoloInvest on SoloGame {
  int venturePrice(Venture v) => priced(v.price);

  String? investBlocked(Venture v) => !career
      ? 'Yatırım için önce debüt et.'
      : s.ventures.containsKey(v.name)
          ? 'Bu zaten senin.'
          : s.money < venturePrice(v)
              ? 'Paran yetmiyor.'
              : null;

  bool invest(Venture v) {
    if (investBlocked(v) != null) return false;
    final price = venturePrice(v);
    s
      ..money -= price
      ..ventures = {...s.ventures, v.name: price};
    return true;
  }

  /// Ödediğinin %70'i döner.
  int saleValue(Venture v) => (s.ventures[v.name] ?? 0) * 7 ~/ 10;

  void sell(Venture v) {
    if (!s.ventures.containsKey(v.name)) return;
    s
      ..money += saleValue(v)
      ..ventures = ({...s.ventures}..remove(v.name));
  }

  void ventureTurn(List<String> notes) {
    for (final v in Venture.values) {
      if (!s.ventures.containsKey(v.name)) continue;
      if (_rng.nextDouble() < v.risk) {
        s.money -= v.loss;
        notes.add('${v.label} zarar etti: −${v.loss}₺.');
      } else {
        final gain = v == Venture.moda ? priced(v.gain) : v.gain;
        s.money += gain;
        notes.add('${v.label}: +$gain₺.');
      }
    }
  }
}

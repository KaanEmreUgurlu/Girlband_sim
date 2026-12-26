part of 'solo_game.dart';

/// Yorgun yorgun çalışmanın bedeli. Hasta olan ilgili işi yapamaz.
enum Ailment {
  ses('Ses kısıklığı', 'Vokal ve rap dersi kapalı'),
  sakatlik('Sakatlık', 'Dans dersi kapalı'),
  tukenmislik('Tükenmişlik', 'Beste, buluşma ve reklam kapalı');

  const Ailment(this.label, this.hint);
  final String label, hint;

  bool stops(SoloAction a) => switch (this) {
        ses => a == SoloAction.vokal || a == SoloAction.rap,
        sakatlik => a == SoloAction.dans,
        tukenmislik => a == SoloAction.beste ||
            a == SoloAction.fan ||
            a == SoloAction.reklam,
      };
}

extension SoloHealth on SoloGame {
  Ailment? get ailment =>
      s.ailment == null ? null : Ailment.values.byName(s.ailment!);

  void fallIll(Ailment a) {
    s
      ..ailment = a.name
      ..sick = 3;
    s.health = min(s.health, 45);
  }

  // Etkinlikten sonra: yorgunken çalışmak yıpratır, dinlenmek toparlar.
  void _wear(SoloAction a) {
    if (a == SoloAction.dinlen) {
      s.health = min(100, s.health + 15);
      if (s.sick > 1) s.sick--;
    } else if (a.energy > 0 && s.energy < 30) {
      s.health = max(0, s.health - 9);
    }
  }

  void healthTurn(List<String> notes) {
    if (s.ailment != null) {
      s.mood = max(0, s.mood - 2);
      if (--s.sick <= 0) {
        s
          ..sick = 0
          ..ailment = null
          ..health = max(s.health, 65);
        notes.add('İyileştin.');
      }
      return;
    }
    if (s.health < 50 && _rng.nextInt(100) < 50 - s.health) {
      final a = Ailment.values[_rng.nextInt(Ailment.values.length)];
      fallIll(a);
      notes.add('${a.label}: ${a.hint}. Dinlen.');
      return;
    }
    s.health = min(100, s.health + 3);
  }

  /// Hastayken sahneye çıkmak: puan düşer, hastalık uzar. -1 oynanmadı demektir.
  double hurtShow(double p) {
    if (s.ailment == null) return p;
    s
      ..sick = min(6, s.sick + 1)
      ..health = max(0, s.health - 10);
    return p < 0 ? p : p * .6;
  }

  /// Acıya rağmen çıkmak yerine dinlen. [kind]: 'sahne' ya da 'konser'.
  void restStage(String kind) {
    if (kind == 'sahne') {
      s.last.remove('ek'); // istediğin ek bölüm de iptal
      release(0);
    } else {
      s.pending.remove(kind);
      s.image = max(0, s.image - 4);
    }
    s
      ..sick = max(1, s.sick - 1)
      ..health = min(100, s.health + 10);
  }
}

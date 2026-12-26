import 'dart:math';

import 'solo_lyrics.dart';

/// Nota Avı: basılı tutunca ses yükselir, bırakınca iner. Işıklı yolda kal.
class VoiceGame {
  static const int lengthMs = 20000;
  static const double band = .14;
  final List<double> _notes;
  double pitch = .5, _v = 0;
  int ms = 0;
  double _good = 0, _all = 0;
  VoiceGame(Random r)
      : _notes = [
          .5,
          for (var i = 0; i < 15; i++) .16 + r.nextDouble() * .68,
        ];

  /// Notadan notaya yumuşak geçen hedef.
  double target(int at) {
    final x = (at / 1500).clamp(0, _notes.length - 1.001).toDouble();
    final i = x.floor(), f = x - i;
    final t = f < .45 ? 0.0 : (f - .45) / .55;
    final e = t * t * (3 - 2 * t);
    return _notes[i] + (_notes[i + 1] - _notes[i]) * e;
  }

  bool get inTune => (pitch - target(ms)).abs() <= band;
  bool get done => ms >= lengthMs;
  double get score => _all == 0 ? 0 : (_good / _all / .85).clamp(0.0, 1.0);

  void step(int dt, bool hold) {
    final d = dt / 1000;
    _v = (_v + (hold ? 2.6 : -2.6) * d).clamp(-.62, .62);
    pitch += _v * d;
    if (pitch < 0 || pitch > 1) {
      pitch = pitch.clamp(0.0, 1.0);
      _v = 0;
    }
    ms += dt;
    if (ms > 1200) {
      _all += dt;
      if (inTune) _good += dt;
    }
  }
}

/// Koreografi: gösterilen adımları aynı sırayla tekrarla.
class DanceGame {
  static const int rounds = 5;
  final Random _r;
  final List<int> steps = [];
  int round = 0, lives = 2, _at = 0;
  DanceGame(this._r) {
    _grow(3);
  }

  void _grow(int n) {
    for (var i = 0; i < n; i++) {
      steps.add(_r.nextInt(4));
    }
  }

  int get entered => _at;
  bool get done => round >= rounds || lives <= 0;
  double get score => round / rounds;

  /// true doğru, false yanlış. Tur bitince [entered] sıfırlanır.
  bool press(int pad) {
    if (done) return false;
    if (steps[_at] != pad) {
      lives--;
      _at = 0;
      return false;
    }
    if (++_at == steps.length) {
      _at = 0;
      round++;
      if (!done) _grow(1);
    }
    return true;
  }
}

/// Kafiye Savaşı: satırı tamamlayan kelimeyi süre bitmeden seç.
class RhymeGame {
  static const int rounds = 6, timeMs = 8000;
  final List<({String line, List<String> words, String right})> deck;
  int index = 0, correct = 0;
  double _points = 0;
  RhymeGame(Random r)
      : deck = [
          for (final (line, w) in ([...kRhymes]..shuffle(r)).take(rounds))
            (line: line, words: [...w]..shuffle(r), right: w.first)
        ];

  bool get done => index >= deck.length;
  double get score => _points / rounds;

  /// [word] null ise süre dolmuştur.
  bool pick(String? word, int usedMs) {
    if (done) return false;
    final ok = word == deck[index].right;
    if (ok) {
      correct++;
      _points += .7 + .3 * (1 - (usedMs / timeMs).clamp(0, 1));
    }
    index++;
    return ok;
  }
}

/// Sahne Akışı: üyeler yer değiştirir, sen kendi ışığını takip edersin.
/// Işık merkeze gelince bölüm senindir ve iki kat sayılır.
class FlowGame {
  static const int legs = 10, legMs = 2300, moveMs = 1000;
  static const int lengthMs = legs * legMs;
  static const double radius = .13, speed = 1.15; // saniyede sahne boyu
  static const slots = [(.5, .3), (.16, .36), (.84, .36), (.3, .78), (.7, .78)];

  /// Her adımda kimin nerede olduğu; 0. sıra sensin.
  final List<List<int>> _plan;
  int ms = 0;
  double x, y, aimX, aimY;
  double _good = 0, _all = 0;

  FlowGame(Random r)
      : _plan = _route(r),
        x = slots[3].$1,
        y = slots[3].$2,
        aimX = slots[3].$1,
        aimY = slots[3].$2;

  static List<List<int>> _route(Random r) {
    var now = [3, 0, 1, 2, 4];
    final out = [now];
    for (var i = 1; i <= legs; i++) {
      final open = [
        for (var k = 0; k < 5; k++)
          if (k != now[0]) k
      ];
      // Üç adımda bir mutlaka merkez.
      final to = i % 3 == 0 && now[0] != 0 ? 0 : open[r.nextInt(open.length)];
      final who = now.indexOf(to);
      now = [...now]
        ..[who] = now[0]
        ..[0] = to;
      out.add(now);
    }
    return out;
  }

  /// [i]. üyenin [at] anındaki yeri (0 senin ışığın).
  (double, double) spot(int i, int at) {
    final leg = (at ~/ legMs).clamp(0, legs - 1);
    final t = ((at - leg * legMs - (legMs - moveMs)) / moveMs).clamp(0.0, 1.0);
    final e = t * t * (3 - 2 * t);
    final (ax, ay) = slots[_plan[leg][i]];
    final (bx, by) = slots[_plan[leg + 1][i]];
    // Diğerleri biraz kavis çizer, çarpışma olmaz.
    final bend = i == 0 || _plan[leg][i] == _plan[leg + 1][i]
        ? 0.0
        : .12 * 4 * e * (1 - e);
    return (ax + (bx - ax) * e + bend, ay + (by - ay) * e - bend * .6);
  }

  bool get centre => _plan[(ms ~/ legMs).clamp(0, legs)][0] == 0;
  bool get inLight {
    final (tx, ty) = spot(0, ms);
    return (x - tx) * (x - tx) + (y - ty) * (y - ty) <= radius * radius;
  }

  bool get done => ms >= lengthMs;
  double get score => _all == 0 ? 0 : (_good / _all / .88).clamp(0.0, 1.0);

  void aim(double ax, double ay) {
    aimX = ax.clamp(.04, .96);
    aimY = ay.clamp(.06, .94);
  }

  void step(int dt) {
    final dx = aimX - x, dy = aimY - y;
    final d = sqrt(dx * dx + dy * dy), go = speed * dt / 1000;
    if (d <= go) {
      x = aimX;
      y = aimY;
    } else {
      x += dx / d * go;
      y += dy / d * go;
    }
    ms += dt;
    final w = dt * (centre ? 2 : 1);
    _all += w;
    if (inLight) _good += w;
  }
}

/// Dans Düellosu: sıra rakipte, sonra sende. Kendi ışığına yetişince ok çıkar,
/// o yöne kaydırırsın. İbre kimin önde olduğunu gösterir.
class DuelGame {
  static const int turns = 6, turnMs = 4000, lengthMs = turns * turnMs;
  static const int hopMs = 1500, moveMs = 500, arrowMs = 1100, gapMs = 650;
  static const double radius = .15, speed = 1.3;
  static const slots = [(.5, .45), (.18, .25), (.82, .25), (.2, .8), (.8, .8)];

  /// Rakibin gücü, 0..1.
  final double rival;
  final Random _r;
  final List<int> _route = [3];
  int ms = 0, hits = 0, _left = 0, _wait = gapMs;
  int? arrow; // 0 yukarı, 1 aşağı, 2 sol, 3 sağ
  double x = .5, y = .9, aimX = .5, aimY = .9, meter = 0;

  DuelGame(this._r, {required this.rival}) {
    while (_route.length <= lengthMs ~/ hopMs + 1) {
      final next = _r.nextInt(slots.length);
      if (next != _route.last) _route.add(next);
    }
  }

  bool get myTurn => (ms ~/ turnMs).isOdd;
  bool get done => ms >= lengthMs;
  double get score => (meter + 1) / 2;

  /// Işığının [at] anındaki yeri.
  (double, double) spot(int at) {
    final i = (at ~/ hopMs).clamp(0, _route.length - 2);
    final t = ((at - i * hopMs - (hopMs - moveMs)) / moveMs).clamp(0.0, 1.0);
    final e = t * t * (3 - 2 * t);
    final (ax, ay) = slots[_route[i]];
    final (bx, by) = slots[_route[i + 1]];
    return (ax + (bx - ax) * e, ay + (by - ay) * e);
  }

  bool get inLight {
    final (tx, ty) = spot(ms);
    return (x - tx) * (x - tx) + (y - ty) * (y - ty) <= radius * radius;
  }

  void aim(double ax, double ay) {
    aimX = ax.clamp(.04, .96);
    aimY = ay.clamp(.06, .94);
  }

  void _push(double v) => meter = (meter + v).clamp(-1.0, 1.0);

  /// true doğru hamle. Ok yokken hiçbir şey olmaz.
  bool swipe(int dir) {
    final a = arrow;
    if (a == null || done) return false;
    arrow = null;
    _wait = gapMs;
    final ok = a == dir;
    if (ok) hits++;
    _push(ok ? .08 : -.05);
    return ok;
  }

  void step(int dt) {
    final dx = aimX - x, dy = aimY - y;
    final d = sqrt(dx * dx + dy * dy), go = speed * dt / 1000;
    if (d <= go) {
      x = aimX;
      y = aimY;
    } else {
      x += dx / d * go;
      y += dy / d * go;
    }
    ms += dt;
    if (!myTurn) {
      arrow = null;
      _wait = gapMs ~/ 2;
      _push(-rival * .35 * dt / turnMs);
      return;
    }
    if (arrow != null) {
      _left -= dt;
      if (_left <= 0) {
        arrow = null;
        _wait = gapMs;
        _push(-.03);
      }
    } else {
      _wait -= dt;
      if (_wait <= 0 && inLight && !done) {
        arrow = _r.nextInt(4);
        _left = arrowMs;
      }
    }
  }
}

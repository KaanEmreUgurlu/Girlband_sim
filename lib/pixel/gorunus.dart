import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'gorunus_veri.dart';

/// Oyuncunun seçtiği görünüş. Alan sırası [kFaceLooks] ile aynıdır.
class Look {
  final List<String> v;
  const Look(this.v);
  factory Look.ofFace(int face) =>
      Look(kFaceLooks[(face - 1).clamp(0, kFaceLooks.length - 1)]);

  String get skin => v[0];
  String get hair => v[1];
  String get hairColor => v[2];
  String get outfit => v[3];
  String get color => v[4];
  String get color2 => v[5];
  String get accessory => v[6];

  Look copy(
          {String? skin,
          String? hair,
          String? hairColor,
          String? outfit,
          String? color,
          String? color2,
          String? accessory}) =>
      Look([
        skin ?? v[0], hair ?? v[1], hairColor ?? v[2], outfit ?? v[3], //
        color ?? v[4], color2 ?? v[5], accessory ?? v[6]
      ]);

  /// Eski ya da bozuk kayıtta geçersiz alan varsa null.
  static Look? parse(List<String>? v) => v != null &&
          v.length == 7 &&
          kSkinInk.containsKey(v[0]) &&
          kHairStyles.contains(v[1]) &&
          kHairInk.containsKey(v[2]) &&
          kOutfitKeys.contains(v[3]) &&
          kClothInk.containsKey(v[4]) &&
          kClothInk.containsKey(v[5]) &&
          (v[6].isEmpty || kAccessoryKeys.contains(v[6]))
      ? Look(v)
      : null;

  @override
  bool operator ==(Object other) => other is Look && listEquals(v, other.v);
  @override
  int get hashCode => Object.hashAll(v);
}

typedef LookImages = ({ui.Image portrait, ui.Image mini});

/// Katmanları boyayıp birleştirir; portreler ve küçük karakterler
/// boyanmış hâli buradan alır. Hazır olana dek yüzün kendi görseli çizilir.
class LookStore extends ChangeNotifier {
  LookStore._();
  static final LookStore I = LookStore._();

  final Map<int, LookImages> _done = {};
  final Map<int, Look> _want = {};
  static Map<String, _Sheet>? _sheets;

  LookImages? of(int? face) => _done[face];

  /// Bu yüz için seçilmiş, boyanan ya da boyanmış görünüş.
  Look? wanted(int face) => _want[face];

  Object? _owner;

  Future<void> set(int face, Look? look, {Object? owner}) async {
    _owner = owner;
    if (look == null || look == Look.ofFace(face)) {
      _want.remove(face);
      if (_done.remove(face) != null) notifyListeners();
      return;
    }
    if (_want[face] == look) return;
    _want[face] = look;
    try {
      final img = await paint(face, look);
      if (_want[face] != look) return; // bu arada değişti
      _done[face] = img;
      notifyListeners();
    } catch (e) {
      debugPrint('Görünüş boyanamadı: $e');
      _want.remove(face);
    }
  }

  /// Yalnızca son kullanan ekran temizler: kapanan ekran, yerine açılanın
  /// görünüşünü silmesin.
  void clear(Object owner) {
    if (_owner != owner) return;
    _want.clear();
    if (_done.isEmpty) return;
    _done.clear();
    notifyListeners();
  }

  static Future<Map<String, _Sheet>> _load() async => _sheets ??= {
        for (final n in ['yuz', 'sac', 'kiyafet', 'aksesuar', 'mini'])
          n: await _Sheet.load('assets/pixel/g_$n.png')
      };

  static Future<LookImages> paint(int face, Look l) async {
    final sh = await _load();
    final ink = [
      const <int>[],
      kHairInk[l.hair == '' ? 'siyah' : l.hairColor]!,
      kSkinInk[l.skin]!,
      kClothInk[l.color]!,
      kClothInk[l.color2]!,
    ];
    final skin = ink[2][3];
    int mix(int s, int c) => (((skin >> s) & 255) * .55 + c * .45).toInt();
    final blush = mix(16, 0xE8) << 16 | mix(8, 0x58) << 8 | mix(0, 0x6A);

    // İşaret pikselini boyaya çevirir; -1 boş.
    int read(_Sheet t, int x, int y) {
      final i = (y * t.w + x) * 4;
      if (t.px[i + 3] == 0) return -1;
      final g = t.px[i], v = t.px[i + 1], b = t.px[i + 2];
      if (b == 7 && v < 5) {
        if (g >= 1 && g <= 4) return ink[g][v];
        if (g == 5) return blush;
      }
      return g << 16 | v << 8 | b;
    }

    final style = kHairStyles.indexOf(l.hair);
    final cloth = kOutfitKeys.indexOf(l.outfit);
    final acc = kAccessoryKeys.indexOf(l.accessory);

    final p = _Buffer(320, 64);
    final hair = sh['sac']!, faces = sh['yuz']!, wear = sh['kiyafet']!;
    for (var m = 0; m < 5; m++) {
      for (var y = 0; y < 64; y++) {
        for (var x = 0; x < 64; x++) {
          p.put(m * 64 + x, y, read(hair, x, style * 64 + y));
          p.put(m * 64 + x, y, read(wear, x, kOutfitKeys.length * 64 + y));
          p.put(m * 64 + x, y, read(wear, x, cloth * 64 + y));
          var c = read(faces, m * 64 + x, (face - 1) * 64 + y);
          // Ön saçın gölgesi yüze düşer.
          if ((c == ink[2][3] || c == ink[2][4]) &&
              y > 16 &&
              x > 0 &&
              read(hair, 64 + x - 1, style * 64 + y - 2) >= 0) {
            c = ink[2][2];
          }
          p.put(m * 64 + x, y, c);
          p.put(m * 64 + x, y, read(hair, 64 + x, style * 64 + y));
          if (acc >= 0) {
            p.put(m * 64 + x, y, read(sh['aksesuar']!, x, acc * 64 + y));
          }
        }
      }
    }
    const mw = 784, mh = 60;
    final k = _Buffer(mw, mh);
    final mini = sh['mini']!;
    for (final row in [
      style,
      kHairStyles.length + cloth,
      kHairStyles.length + kOutfitKeys.length + style, // ön saç
      if (acc >= 0) kHairStyles.length * 2 + kOutfitKeys.length + acc,
      // Kalkan kol saçın önünden geçer.
      kHairStyles.length * 2 +
          kOutfitKeys.length +
          kAccessoryKeys.length +
          cloth,
    ]) {
      for (var y = 0; y < mh; y++) {
        for (var x = 0; x < mw; x++) {
          k.put(x, y, read(mini, x, row * mh + y));
        }
      }
    }
    return (portrait: await p.image(), mini: await k.image());
  }
}

class _Sheet {
  final Uint8List px;
  final int w;
  _Sheet(this.px, this.w);
  static Future<_Sheet> load(String asset) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final img = (await codec.getNextFrame()).image;
    final raw =
        await img.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    final out = _Sheet(raw!.buffer.asUint8List(), img.width);
    img.dispose();
    return out;
  }
}

class _Buffer {
  final int w, h;
  final Uint8List px;
  _Buffer(this.w, this.h) : px = Uint8List(w * h * 4);
  void put(int x, int y, int c) {
    if (c < 0) return;
    final i = (y * w + x) * 4;
    px[i] = c >> 16 & 255;
    px[i + 1] = c >> 8 & 255;
    px[i + 2] = c & 255;
    px[i + 3] = 255;
  }

  Future<ui.Image> image() {
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(px, w, h, ui.PixelFormat.rgba8888, done.complete);
    return done.future;
  }
}

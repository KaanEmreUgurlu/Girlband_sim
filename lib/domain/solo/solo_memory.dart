part of 'solo_game.dart';

extension SoloMemory on SoloGame {
  static const int albumMax = 40;

  /// Kariyer albümüne bir fotoğraf koyar; aynı [key] bir kez çekilir.
  void _snap(String key, String title, String place,
      {bool band = false, List<int> faces = const [], String? room}) {
    if (s.album.any((m) => m.key == key)) return;
    s.album = [
      ...s.album,
      Moment(key, title, dateLabel, room ?? venue(place).room, [
        if (band && career && !boss)
          for (final p in s.mates.take(2)) p.portrait,
        0, // sen
        if (band && career && !boss)
          for (final p in s.mates.skip(2).take(2)) p.portrait,
        ...faces,
      ])
    ];
    // Dolunca ilk kare (kabul, debüt) kalır, ortadakiler seyrelir.
    if (s.album.length > albumMax) s.album = [...s.album]..removeAt(4);
  }
}

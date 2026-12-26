part of 'solo_game.dart';

/// Bir mekân: iç çizimi, dış cephesi ve oraya giden sokak.
class Venue {
  final String room, front, name;
  final String street; // sehir, mahalle, sahil
  const Venue(this.room, this.front, this.name, [this.street = 'sehir']);
}

/// Sıfırıncı yer iş yerindir; ötekilerde arkadaşlarla buluşulur.
const List<Venue> kCafes = [
  Venue('kafe_neon', 'kafe_neon', 'Neon Kafe'),
  Venue('kafe_kitap', 'kafe_kitap', 'Kitap Kafe', 'mahalle'),
  Venue('kafe_sahil', 'kafe_sahil', 'Sahil Kafe', 'sahil'),
  Venue('kafe_oyun', 'kafe_oyun', 'Atari Salonu'),
  Venue('park', 'park', 'Kiraz Parkı', 'mahalle'),
  Venue('kafe_cati', 'kafe_cati', 'Teras'),
];

extension SoloPlaces on SoloGame {
  // Buluşmalar sırayla başka mekânlarda olur; aynı yere üst üste gidilmez.
  void _goOut() {
    s.lastPlace = 'kafe';
    s.last['mekan'] = (s.last['mekan_n'] ?? 0) % (kCafes.length - 1) + 1;
    s.last['mekan_n'] = (s.last['mekan_n'] ?? 0) + 1;
  }

  /// Sahnede gösterilecek yer. Ev ve grup evi ayrıca çizilir.
  Venue venue(String place) {
    final when = career ? s.turn ~/ 2 : s.week ~/ 2;
    switch (place) {
      case 'kafe':
        return kCafes[(s.last['mekan'] ?? 0) % kCafes.length];
      case 'studyo':
        const ev = Venue('studyo_ev', 'studyo_ev', 'Ev stüdyosu', 'mahalle'),
            neon = Venue('studyo_neon', 'studyo_neon', 'Neon Kayıt'),
            kule = Venue('studyo_kule', 'studyo_kule', 'Kule Stüdyo');
        if (!career) return trainee ? neon : ev;
        final pool = s.flags.contains('al:studyo')
            ? const [kule]
            : star >= 4
                ? const [kule, neon]
                : star >= 2
                    ? const [neon, ev, neon]
                    : const [ev, neon];
        return pool[when % pool.length];
      case 'prova':
        if (!career && !trainee) {
          // Her kursun kendi salonu ve binası var.
          final c = courseKey == 'dans' ? '' : '_$courseKey';
          return Venue('prova_mahalle$c', 'kurs$c', courseName, 'mahalle');
        }
        final front =
            kAgencies.any((a) => a.key == s.agency) ? s.agency! : 'studyo_neon';
        return star >= 4 && career
            ? Venue('prova_kule', front, 'Kule prova salonu')
            : Venue('prova', front, 'Prova salonu');
      case 'yatakhane':
        return Venue('yatakhane_buyuk', s.agency ?? 'studyo_neon', 'Yatakhane');
      case 'ofis':
        return Venue('ofis_buyuk', s.agency ?? 'studyo_neon', 'Ajans');
      case 'sahne':
        if (!career) return Venue('sahne', s.agency ?? 'salon', 'Sahne');
        if (s.pending.any((p) => p == 'odul' || p == 'kapisma')) {
          return const Venue('sahne_tv', 'tv', 'Canlı yayın');
        }
        return switch (star) {
          1 => const Venue('sahne_kulup', 'kulup', 'Kulüp sahnesi'),
          5 => const Venue('sahne_stadyum', 'arena', 'Stadyum'),
          _ => when.isEven
              ? const Venue('sahne', 'salon', 'Konser salonu')
              : const Venue('sahne_tv', 'tv', 'Canlı yayın'),
        };
      default:
        return inHouse
            ? Venue('grup_salon$houseLevel', 'grup$houseLevel', 'Grup evi',
                houseLevel == 2 ? 'sahil' : 'mahalle')
            : Venue(
                'ev${s.home}',
                'ev${s.home}',
                kHomes[s.home].name,
                s.home == 5
                    ? 'sahil'
                    : s.home < 2
                        ? 'mahalle'
                        : 'sehir');
    }
  }
}

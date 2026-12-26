part of 'solo_game.dart';

/// Grup evinin odaları; sıra binadaki yerleridir.
enum HouseRoom {
  teras('Teras'),
  yatak('Yatakhane'),
  salon('Salon'),
  mutfak('Mutfak'),
  prova('Prova odası'),
  hazirlik('Hazırlık odası');

  const HouseRoom(this.label);
  final String label;
}

const List<String> kHouseNames = ['Grup dairesi', 'Grup evi', 'Grup villası'];

/// Evde küçük bir an: {mate} odadaki üyedir.
class HouseMoment {
  final String text;
  final Fx fx;
  const HouseMoment(this.text, this.fx);
}

const _near = {'who': 9};
const Map<HouseRoom, List<HouseMoment>> kHouseMoments = {
  HouseRoom.teras: [
    HouseMoment(
        '{mate} ile aşağıdan geçenlere hayat hikâyesi uydurdunuz. Şapkalı adam artık bir casus.',
        Fx(mood: 7, rel: _near)),
    HouseMoment(
        'Gece ikide {mate} "Sence bizi yirmi yıl sonra hatırlarlar mı?" dedi. Cevabı birlikte aradınız.',
        Fx(mood: 5, song: 3, rel: _near)),
    HouseMoment(
        'Çiçekleri suladın. Biri sana doğru eğilmiş, belki de hayranındır.',
        Fx(mood: 6, energy: 4)),
    HouseMoment(
        '{mate} telefonla ağlıyordu. Yanına oturdun, hiçbir şey sormadın.',
        Fx(lead: 4, rel: {'who': 13})),
  ],
  HouseRoom.yatak: [
    HouseMoment(
        'Işıklar kapandı, fısıltı başladı. {mate} ilk kez neden şarkı söylediğini anlattı.',
        Fx(mood: 5, rel: {'who': 12})),
    HouseMoment('Yarım saatlik uyku dört saat sürdü. Kimse uyandırmamış.',
        Fx(energy: 16, rel: {'all': 1})),
    HouseMoment(
        '{mate} uykusunda koreografiyi saydı: "Beş, altı, yedi, sekiz." Yataktan alkışladınız.',
        Fx(mood: 9, rel: _near)),
    HouseMoment('Yorganın altında bir nakarat yazdın.', Fx(song: 6, mood: 2)),
  ],
  HouseRoom.salon: [
    HouseMoment(
        'Film gecesi. {mate} filmin sonunu ilk dakikada söyledi ve yastık yağmuruna tutuldu.',
        Fx(mood: 9, rel: {'all': 4})),
    HouseMoment(
        'Kendi klibinizi izlediniz. {mate} bir hatasını yakaladı, siz dokuz tane daha buldunuz.',
        Fx(mood: 4, rel: {'all': 4})),
    HouseMoment(
        'Kumanda kavgası oyla çözüldü. {mate} kaybetti ama patlamış mısır onda kaldı.',
        Fx(mood: 6, rel: _near)),
    HouseMoment(
        'Kanepede beş kişi, bir battaniye. Kimse konuşmadı, kimse kalkmadı.',
        Fx(mood: 8, energy: 5, rel: {'all': 3})),
  ],
  HouseRoom.mutfak: [
    HouseMoment(
        'Annenin çorbasını denedin. Aynısı olmadı ama {mate} üç tabak içti.',
        Fx(mood: 7, rel: _near)),
    HouseMoment(
        'Tencere yandı, alarm çaldı, itfaiyeci imza istedi. {mate} hâlâ gülüyor.',
        Fx(mood: 8, fans: 150, rel: _near)),
    HouseMoment(
        'Gece yarısı buzdolabının ışığında {mate} ile karşılaştınız. İkiniz de "Ben yemedim" dediniz.',
        Fx(mood: 7, energy: 4, rel: _near)),
    HouseMoment('Herkese kahvaltı hazırladın. Bulaşığı da herkes yıkadı.',
        Fx(lead: 5, energy: -3, rel: {'all': 5})),
  ],
  HouseRoom.prova: [
    HouseMoment('{mate} zor geçişi sana yavaş yavaş gösterdi. Sonunda oturdu.',
        Fx(skill: 1, onBest: true, rel: _near)),
    HouseMoment(
        'Müziği yanlış hızda açtınız. O hâlini kayda aldınız, daha iyi olmuş.',
        Fx(song: 5, mood: 5, rel: {'all': 2})),
    HouseMoment('Tek başına bir saat çalıştın. Ayna buğulandı.',
        Fx(skill: 2, onBest: true, energy: -6)),
    HouseMoment(
        '{mate} hep aynı yerde takılıyordu. Yanında durdun, onuncu denemede birlikte geçtiniz.',
        Fx(lead: 5, rel: {'who': 11})),
  ],
  HouseRoom.hazirlik: [
    HouseMoment('{mate} saçını ördü. Yarısında vazgeçti, öyle de güzel durdu.',
        Fx(charm: 2, mood: 5, rel: _near)),
    HouseMoment(
        'Kıyafetleri değiş tokuş ettiniz. {mate} senin ceketinle senden iyi göründü.',
        Fx(charm: 2, rel: _near)),
    HouseMoment('Aynanın ampullerinden biri söndü. "Loş ışık bana yakışıyor."',
        Fx(charm: 2, mood: 4)),
    HouseMoment(
        'Hazırlanırken canlı yayın açık kalmış. On bin kişi diş fırçalamanı izledi.',
        Fx(fans: 500, mood: 3)),
  ],
};

extension SoloHouse on SoloGame {
  /// Grup evinin bir odası sana ayrılmış mı?
  bool get hasHouse => career && !boss && s.mates.isNotEmpty;
  bool get inHouse => hasHouse && s.flags.contains('grup_evi');

  /// 0 daire, 1 müstakil ev, 2 villa; grup büyüdükçe.
  int get houseLevel => star >= 5
      ? 2
      : star >= 3
          ? 1
          : 0;
  String get houseName => kHouseNames[houseLevel];

  int get comfort => inHouse ? 4 + houseLevel * 5 : comfortOf(s);
  int get rent => inHouse ? 0 : priced(kHomes[s.home].rent);

  void moveToHouse() {
    if (!hasHouse) return;
    s
      ..flags.add('grup_evi')
      ..lastPlace = 'ev';
    _eventRel('all', 3);
  }

  /// Bu dönem odada kim var? Dönem boyunca aynı kalır.
  List<Peer> peopleIn(HouseRoom r) => [
        for (final (i, p) in s.mates.indexed)
          if (HouseRoom.values[(p.portrait * 7 + s.turn * 5 + i * 11) %
                  HouseRoom.values.length] ==
              r)
            p
      ];

  String? houseBlocked() => !inHouse
      ? 'Artık orada yaşamıyorsun.'
      : s.event != null || s.pending.isNotEmpty
          ? 'Önce seni bekleyen olaya karar ver.'
          : s.used.contains('ev_ani')
              ? 'Bu dönem evde vakit geçirdin. Sonra yine uğra.'
              : null;

  /// Odaya gir: hak istemeyen, dönemde bir küçük an.
  ({String text, String effects})? houseMoment(HouseRoom r) {
    if (houseBlocked() != null) return null;
    s.used.add('ev_ani');
    final here = peopleIn(r);
    final m = here.isEmpty
        ? s.mates[_rng.nextInt(s.mates.length)]
        : here[_rng.nextInt(here.length)];
    s.who = m.name;
    // Aynı oda aynı anı hemen tekrarlamaz.
    final pool = kHouseMoments[r]!, k = 'an:${r.name}';
    final i = ((s.last[k] ?? _rng.nextInt(pool.length)) + 1) % pool.length;
    s.last[k] = i;
    final text = fill(pool[i].text), out = _applyFx(pool[i].fx);
    _met(keyOf(s, m.name));
    _clamp();
    return (text: text, effects: out);
  }

  // Oda değişikliği yalnızca yıldız atlayınca duyurulur.
  void _houseTurn(List<String> notes) {
    if (!inHouse) return;
    final was = s.last['grup_ev'] ?? houseLevel;
    s.last['grup_ev'] = houseLevel;
    if (houseLevel > was) {
      notes.add('Ajans sizi taşıdı: $houseName artık sizin!');
      s.mood += 10;
      _snap('grup_ev$houseLevel', 'Yeni grup evimiz: $houseName', 'ev',
          band: true);
    }
  }
}

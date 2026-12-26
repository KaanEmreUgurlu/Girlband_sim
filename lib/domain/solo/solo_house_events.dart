import 'solo_events.dart';
import 'solo_state.dart';

typedef _C = SoloChoice;
bool _home(SoloState s) =>
    s.phase == SoloPhase.kariyer &&
    s.path != SoloPath.solo &&
    s.mates.isNotEmpty &&
    s.flags.contains('grup_evi');

/// Aynı evde beş kişi: bulaşık, banyo ve komşular.
final List<SoloEvent> kHouseEvents = [
  const SoloEvent(
      'ge_bulasik',
      'Bulaşık dağı',
      'Lavaboda üç günlük bulaşık var. {mate}: "Ben geçen hafta yıkadım." {mate2}: "O geçen aydı."',
      _home, [
    _C(
        'Sessizce hepsini yıka',
        'Sabah mutfak parlıyordu. Kimse sormadı, herkes biliyordu.',
        Fx(energy: -8, lead: 4, rel: {'all': 5})),
    _C(
        'Nöbet çizelgesi as',
        'Çizelge dört gün işledi. Sonra çizelgenin üstüne tabak kondu.',
        Fx(lead: 8, rel: {'who': -5, 'all': 2})),
    _C('"Çöpe atıp yenisini alalım" de', 'Şakaydı. {mate} yarısını attı bile.',
        Fx(mood: 7, rel: {'who': 8, 'who2': -6})),
  ]),
  const SoloEvent(
      'ge_banyo',
      'Tek banyo, beş kişi',
      'Araba kapıda. {mate} kırk dakikadır banyoda ve içeriden konser sesi geliyor.',
      _home, [
    _C(
        'Kapıya vur, saati oku',
        '"Beş dakika!" Yirmi dakika sürdü ama saçları muhteşemdi.',
        Fx(rel: {'who': -6, 'all': 3})),
    _C(
        'Mutfak lavabosunda hazırlan',
        'Makyajını tencerenin yansımasında yaptın. Hayranlar tarzını sordu.',
        Fx(charm: 3, mood: 3)),
    _C(
        'Kapının önünde ikinci sesi söyle',
        'Düet apartmanda yankılandı. Alt komşu alkışladı.',
        Fx(mood: 9, rel: {'who': 12}),
        chance: .7,
        bad: 'Alt komşu süpürgeyle tavana vurdu.',
        badFx: Fx(mood: -3, rel: {'who': 4})),
  ]),
  const SoloEvent(
      'ge_pasta',
      'Kayıp dilim',
      '{mate} için ayrılan pasta dilimi yok. Tabakta bir not: "Çok güzeldi." Yazı seninkine benziyor.',
      _home, [
    _C(
        '"Ben yedim" de, yenisini al',
        'İkinci pasta daha büyüktü. Bu kez beş dilim, beş isim.',
        Fx(money: -300, rel: {'who': 10})),
    _C(
        'Yazı incelemesi başlat',
        'Dedektif oyunu gece yarısına kadar sürdü. Suçlu {mate2} çıktı.',
        Fx(mood: 9, rel: {'all': 5, 'who2': -3})),
    _C('Suçu kediye at', 'Kediniz yok. Sessizlik uzadı.',
        Fx(mood: 4, rel: {'who': -7})),
  ]),
  const SoloEvent(
      'ge_komsu',
      'Üst kattan şikâyet',
      'Kapıda bir komşu: "Gece on birde beş kişi zıplıyor. Yarın sınavım var."',
      _home, [
    _C(
        'Özür dile, sınava birlikte çalış',
        'Sınavı geçti. Şimdi her konsere geliyor.',
        Fx(energy: -8, image: 5, fans: 200)),
    _C(
        'Provayı çorapla yap',
        'Dünyanın en sessiz koreografisi. Videosu patladı.',
        Fx(fans: 1100, mood: 5)),
    _C('"Sanatçıyız biz" de', 'Cümle ertesi gün mahalle grubundaydı.',
        Fx(image: -6, mood: -3)),
  ]),
  const SoloEvent(
      'ge_kapi',
      'Kapıdaki yabancı',
      'Adresiniz internete düşmüş. Kapının önünde yirmi kişi var, biri zile basıp duruyor. {mate} korkuyor.',
      _home, [
    _C(
        'Menajeri ara, kapıyı açma',
        'Güvenlik geldi. O gece herkes aynı odada uyudu.',
        Fx(rel: {'menajer': 5, 'all': 6}, mood: -4)),
    _C(
        'Pencereden sakince konuş',
        '"Burası evimiz, sahnede görüşelim." Çoğu utandı ve dağıldı.',
        Fx(image: 6, lead: 6),
        chance: .65,
        bad: 'Kalabalık daha da büyüdü. Polis çağırmanız gerekti.',
        badFx: Fx(mood: -12, energy: -8)),
    _C('Perdeleri çek, müziği aç', 'Kapı sustu ama uykunuz kaçtı.',
        Fx(energy: -10, rel: {'all': 3})),
  ]),
  const SoloEvent(
      'ge_hayalet',
      'Üçüncü gece',
      'Üç gecedir saat üçte duvardan aynı melodi geliyor. {mate} evin hayaletli olduğuna emin.',
      _home, [
    _C(
        'Fenerle ses avına çık',
        'Eski bir müzik kutusu. Melodisi yeni şarkınızın girişi oldu.',
        Fx(song: 14, mood: 5, rel: {'who': 7})),
    _C('Hayalete şarkı söyle', 'Ses sustu. Belki de beğendi.',
        Fx(mood: 8, rel: {'all': 4})),
    _C('Kulak tıkacı tak', 'Sen uyudun. {mate} sabaha kadar oturdu.',
        Fx(energy: 6, rel: {'who': -7})),
  ]),
  const SoloEvent(
      'ge_oda',
      'Oda değişimi',
      '{mate}: "Pencere kenarı hep sende. Bu ay ben geçsem?" {mate2} de aynı yatağı istiyor.',
      _home, [
    _C('{mate} geçsin', 'İlk gece sana pencereden gördüğünü anlattı.',
        Fx(rel: {'who': 13, 'who2': -5})),
    _C(
        'Kura çek',
        'Kâğıtta senin adın çıktı. Kimse inanmadı ama kural kuraldı.',
        Fx(mood: 5, rel: {'who': -3, 'who2': -3})),
    _C('Yatakları birleştir', 'Beş yatak, bir ada. Uyku az, gülüş çok.',
        Fx(mood: 10, energy: -6, rel: {'all': 7})),
  ]),
  const SoloEvent(
      'ge_kamera',
      'Evde kamera var',
      'Ajans evde bir günlük çekim istiyor: "Doğal olun." {mate} pijamayla görünmek istemiyor.',
      _home, [
    _C(
        'Yalnız ortak odaları açın',
        'İzleyenler en çok mutfaktaki kavgayı sevdi. Kavga gerçekti.',
        Fx(fans: 1800, rel: {'all': 3})),
    _C(
        '"Her şeyi gösterelim" de',
        'Rekor izlenme. {mate} iki gün seninle konuşmadı.',
        Fx(fans: 3600, image: 2, rel: {'who': -14})),
    _C(
        'Çekimi reddet',
        '"Evimiz sahne değil." Menajer not aldı, grup rahatladı.',
        Fx(rel: {'menajer': -7, 'all': 9})),
  ]),
];

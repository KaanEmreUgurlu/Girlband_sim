import 'solo_events.dart';

/// Turnede kullanılan rota.
class TourRoute {
  final String key, label, text;
  final List<String> cities;
  final double size, ticket; // salon ve bilet çarpanı
  final int from, strain; // en az yıldız seviyesi, sese binen yük
  const TourRoute(this.key, this.label, this.text, this.cities, this.size,
      this.ticket, this.from, this.strain);
}

const List<TourRoute> kRoutes = [
  TourRoute(
      'anadolu',
      'Anadolu turu',
      'Uzun yollar, sıcak karşılamalar. Her durakta biri börek getirir.',
      ['Eskişehir', 'Kayseri', 'Gaziantep', 'Diyarbakır', 'Ankara'],
      1,
      .8,
      1,
      2),
  TourRoute(
      'sahil',
      'Sahil turu',
      'Açık hava, deniz kokusu, nemden kısılan sesler.',
      ['Çanakkale', 'İzmir', 'Bodrum', 'Antalya', 'Mersin'],
      .8,
      1.1,
      1,
      5),
  TourRoute(
      'karadeniz',
      'Karadeniz turu',
      'Yağmur, sis ve ülkenin en gürültülü seyircisi.',
      ['Sinop', 'Samsun', 'Ordu', 'Trabzon', 'Rize'],
      .7,
      .9,
      1,
      3),
  TourRoute(
      'buyuk',
      'Büyük şehirler',
      'Dört gece, dört dev salon. Eleştirmenler ön sırada.',
      ['Bursa', 'İzmir', 'Ankara', 'İstanbul'],
      1.5,
      1.1,
      2,
      6),
  TourRoute(
      'avrupa',
      'Avrupa turu',
      'Her sabah başka bir dil. Pasaportunu kaybetme.',
      ['Viyana', 'Köln', 'Amsterdam', 'Paris', 'Londra'],
      1,
      2,
      3,
      7),
  TourRoute(
      'dunya',
      'Dünya turu',
      'Beş saat dilimi, tek bavul. Buradan dönen değişmiş döner.',
      ['Londra', 'New York', 'Seul', 'Tokyo', 'İstanbul'],
      1.4,
      2.4,
      5,
      10),
];

TourRoute routeOf(String key) => kRoutes.firstWhere((r) => r.key == key);

/// Bir gecenin nasıl söyleneceği: sesin bedeli ve salona etkisi.
enum SingMode {
  tam('Her şeyi ver', 'Salon yanar, sesin de', 26, .2),
  olcu('Ölçülü söyle', 'Yarına da ses kalsın', 14, .04),
  seyirci('Nakaratı salona bırak', 'Sesin dinlenir, risk artar', 3, -.12);

  const SingMode(this.label, this.hint, this.cost, this.gain);
  final String label, hint;
  final int cost;
  final double gain;
}

/// Şehirler arasındaki yolda olanlar. {mate} yolculuk arkadaşıdır.
class RoadEvent {
  final String key, title, text;
  final bool band; // yalnızca grupla
  final List<RoadChoice> choices;
  const RoadEvent(this.key, this.title, this.text, this.choices,
      {this.band = false});
}

/// [voice] sesine, [bus] yolculuk havasına eklenir.
class RoadChoice {
  final String label, outcome;
  final int voice, bus;
  final Fx fx;
  const RoadChoice(this.label, this.outcome,
      {this.voice = 0, this.bus = 0, this.fx = const Fx()});
}

typedef _R = RoadChoice;

const List<RoadEvent> kRoad = [
  RoadEvent('lastik', 'Yolun ortasında',
      'Gece üç, lastik patladı. Şoför krikoyu arıyor, telefonlar çekmiyor.', [
    _R('Farların önünde dans edin',
        'Geçen bir kamyoncu videoya aldı. Sabaha milyonlar izlemişti.',
        bus: 10, voice: -6, fx: Fx(fans: 1800, energy: -8)),
    _R('Battaniyeye sarın, uyu', 'Uyandığında lastik de değişmişti, hava da.',
        voice: 10, bus: -2),
    _R('Krikoyu sen tut', 'Şoför seni o günden beri "usta" diye çağırıyor.',
        bus: 6, fx: Fx(energy: -10, lead: 4)),
  ]),
  RoadEvent(
      'oda',
      'Dört yatak, beş kişi',
      'Otel bir oda eksik ayırmış. {mate} valizini çoktan cam kenarına koydu.',
      [
        _R('Yerde ben yatarım', 'Sabah sırtın ağrıyordu ama kahven hazırdı.',
            bus: 14, voice: -4, fx: Fx(energy: -8, rel: {'who': 8})),
        _R('Kura çekelim', 'Kura {mate} dedi. Hile aradı, bulamadı.',
            bus: 4, fx: Fx(rel: {'who': -3})),
        _R('Kendine ayrı oda tut', 'Derin uyudun. Kahvaltıda masa sessizdi.',
            voice: 14, bus: -14, fx: Fx(money: -900)),
      ],
      band: true),
  RoadEvent('klima', 'Klima savaşı',
      'Otobüsün yarısı donuyor, yarısı pişiyor. Boğazın kaşınmaya başladı.', [
    _R('Klimayı kapattır', 'Sesin kurtuldu. Arka sıra seni affetmedi.',
        voice: 10, bus: -9),
    _R('Atkıyla otur', 'Fotoğrafın dolaştı: "Ağustosta atkı modası."',
        voice: 3, bus: 3, fx: Fx(fans: 500)),
    _R('Önemseme', 'Akşama sesin iki kişilik çıkıyordu.', voice: -14, bus: 4),
  ]),
  RoadEvent(
      'dinleme',
      'Kasetçalar',
      'Şoförün tek kaseti var ve on yedinci kez dönüyor. İçindeki şarkıyı herkes ezberledi.',
      [
        _R('Hep birlikte söyleyin',
            'O şarkı ertesi gece bis oldu. Salon çıldırdı.',
            bus: 14, voice: -8, fx: Fx(mood: 8)),
        _R('Kaseti "kaybet"', 'Şoför üç şehir konuşmadı.', bus: -6, voice: 4),
        _R('Üstüne yeni söz yaz', 'Otoyol tabelalarından bir nakarat çıktı.',
            bus: 5, fx: Fx(song: 7)),
      ]),
  RoadEvent(
      'ozlem',
      'Gece telefonu',
      '{mate} otel koridorunda oturuyor. "Üç haftadır evde kimsenin sesini duymadım."',
      [
        _R('Yanına otur', 'Halı sertti, gece uzundu. Sabah birlikte güldünüz.',
            bus: 12, voice: -4, fx: Fx(energy: -6, rel: {'who': 12})),
        _R('Ailesini gizlice çağır',
            'Bir sonraki şehirde ön sırada annesi vardı. {mate} şarkıyı bitiremedi.',
            bus: 16, fx: Fx(money: -700, rel: {'who': 16, 'all': 3})),
        _R('Odana dön', 'Kapı kapanınca koridor daha da uzadı.',
            voice: 6, bus: -10, fx: Fx(rel: {'who': -8})),
      ],
      band: true),
  RoadEvent('bavul', 'Yanlış bavul',
      'Sahne kostümleri başka bir uçağa binmiş. Akşama altı saat var.', [
    _R('Pazardan kıyafet toplayın',
        'Çiçekli masa örtüsünden pelerin oldu. Ertesi gün satışta tükendi.',
        bus: 12, fx: Fx(money: -500, fans: 2200, charm: 2)),
    _R('Pijamayla çıkın', 'Seyirci ertesi konsere pijamayla geldi.',
        bus: 9, fx: Fx(fans: 1600, image: -1)),
    _R('Havaalanında bekle', 'Bavul geldi. Provaya vakit kalmadı.',
        voice: 4, bus: -7, fx: Fx(energy: -8)),
  ]),
  RoadEvent(
      'kavga',
      'Arka koltuk',
      '{mate} ile {mate2} konuşmuyor. Aralarında bir şarj aleti ve üç günlük küslük var.',
      [
        _R('Aralarına otur',
            'İkinci saatte şarj aletini sen aldın. Barıştılar.',
            bus: 13, fx: Fx(lead: 6, rel: {'who': 5, 'who2': 5})),
        _R('{mate} haklı de', '{mate2} kulaklığını taktı ve çıkarmadı.',
            bus: -8, fx: Fx(rel: {'who': 9, 'who2': -11})),
        _R('Uyuyor numarası yap', 'Numara yaparken gerçekten uyudun.',
            voice: 8, bus: -6),
      ],
      band: true),
  RoadEvent(
      'hayran_oto',
      'Peşimizdeki araba',
      'Üç şehirdir aynı küçük araba sizi izliyor. Arka camında adınız yazıyor.',
      [
        _R('Dinlenme tesisinde çay ısmarla',
            'Dört öğrenciymiş. Bütün harçlıkları bu turneye gitmiş.',
            bus: 9, fx: Fx(mood: 10, rel: {'hayran': 7})),
        _R('Kulise davet et', 'Işıkların arkasını görünce ağladılar. Sen de.',
            voice: -5, bus: 5, fx: Fx(fans: 1200, rel: {'hayran': 10})),
        _R('Güvenliğe söyle', 'Araba geri döndü. Cam yazısı silinmişti.',
            bus: -5, fx: Fx(image: -2, rel: {'hayran': -5})),
      ]),
  RoadEvent(
      'ses', 'Cam gibi', 'Sabah uyandın, "günaydın" dedin. Ses çıkmadı.', [
    _R('Bütün gün sus',
        'Herkese kâğıda yazarak cevap verdin. Akşama geri geldi.',
        voice: 24, bus: -3),
    _R('Doktora git', 'Beyaz önlük, acı şurup, iki katı umut.',
        voice: 32, fx: Fx(money: -1200)),
    _R('Isınarak aç', 'Açıldı. Bedelini gece ödeyeceksin.',
        voice: -8, bus: 6, fx: Fx(skill: 2)),
  ]),
  RoadEvent('gunes', 'Molada gün doğumu',
      'Otobüs bir tepede durdu. Aşağıda şehir uyanıyor, kimse konuşmuyor.', [
    _R('Fotoğraf çekme, sadece bak',
        'Yıllar sonra bile o rengi hatırlayacaksın.',
        bus: 9, voice: 6, fx: Fx(mood: 14)),
    _R('Canlı yayın aç', 'Yüz bin kişi seninle uyandı.',
        bus: 3, fx: Fx(fans: 2400)),
    _R('Defterini çıkar', 'İki satır yazdın. İkisi de kaldı.',
        bus: 3, fx: Fx(song: 9)),
  ]),
  RoadEvent('yemek', 'Yöresel tuzak',
      'Belediye başkanı masayı donattı. Sahneye iki saat var ve hepsi acılı.', [
    _R('Hepsinden tat', 'Mideni kaybettin, şehri kazandın.',
        voice: -12, bus: 8, fx: Fx(image: 4, fans: 900)),
    _R('Kibarca çorba iste', 'Aşçı özel çorba yaptı. Tarifini sakladın.',
        voice: 9, bus: 2),
    _R('Sessizce kaç', 'Kaçışın yerel gazetede manşet oldu.',
        voice: 4, bus: 4, fx: Fx(image: -5)),
  ]),
  RoadEvent(
      'gumruk',
      'Kontrol noktası',
      'Görevli kimliğine baktı, sana baktı, telefonunu çıkardı: "Kızım inanmaz."',
      [
        _R('Kızını arayıp şarkı söyle',
            'Telefondan bir çığlık geldi. Bariyer kalktı.',
            voice: -3, bus: 9, fx: Fx(mood: 6, rel: {'hayran': 3})),
        _R('İmza ver, geç', 'İki dakika sürdü. İmzan artık bariyerde asılı.',
            bus: 3, fx: Fx(fans: 300)),
      ]),
];

RoadEvent? roadOf(String? key) => kRoad.where((e) => e.key == key).firstOrNull;

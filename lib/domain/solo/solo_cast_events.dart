import 'solo_career_events.dart';
import 'solo_events.dart';
import 'solo_state.dart';

typedef _C = SoloChoice;

/// Oyuncunun geçmişine koyabileceği kişiler. Her türden bir kişi olur;
/// adını, yüzünü ve yarışmaya katılıp katılmayacağını oyuncu seçer.
class Tie {
  final String key, label, hint;
  final int start; // ilişkinin başladığı yer
  final bool love, joins; // sevgili olabilir mi, yarışmaya katılabilir mi
  const Tie(this.key, this.label, this.hint, this.start,
      {this.love = false, this.joins = true});
}

const List<Tie> kTies = [
  Tie('cocukluk', 'Çocukluk arkadaşın',
      'Aynı sokakta büyüdünüz, dansı birlikte öğrendiniz', 72),
  Tie('kurs', 'Kurstan seni sevmeyen',
      'Eski dans kursundan. Nedenini hiç söylemedi', 8),
  Tie('eski', 'Eski sevgilin', 'Bitti dediniz. İkiniz de emin değildiniz', 30,
      love: true),
  Tie('gizli', 'Gizlice sevdiğin', 'Bir tek günlüğün biliyor', 50, love: true),
  Tie('kardes', 'Kardeşin', 'Odanı, tarağını ve hayalini paylaştı', 65),
  Tie('ortak', 'Yolunuz ayrılan ortağın',
      'İlk grubunuzu birlikte kurdunuz, kavgayla bitti', 22),
  Tie('hoca', 'Eski öğretmenin', 'Sesini ilk duyan kişi', 60, joins: false),
];

Tie tieOf(String key) => kTies.firstWhere((t) => t.key == key);

const Map<String, String> kOrigins = {
  'kasaba': 'Küçük bir kasabadan geldin. İlk sahnen bir düğün salonuydu.',
  'sehir': 'Büyük şehirde büyüdün. İlk sahnen bir metro geçidiydi.',
  'sahil': 'Sahilden geldin. İlk seyircin yaz turistleriydi.',
  'gurbet': 'Yurt dışında büyüdün. Şarkıları iki dilde öğrendin.',
};
const Map<String, String> kOriginNames = {
  'kasaba': 'Kasaba',
  'sehir': 'Büyük şehir',
  'sahil': 'Sahil',
  'gurbet': 'Yurt dışı',
};

bool _has(SoloState s, String tie) => personOf(s, tie) != null;
bool _prep(SoloState s, String tie) =>
    s.phase == SoloPhase.hazirlik && _has(s, tie);
bool _with(SoloState s, String tie) =>
    s.phase == SoloPhase.stajyer &&
    s.peers.any((p) => p.name == personOf(s, tie)?.name && !p.out);
bool _car(SoloState s, String tie) =>
    s.phase == SoloPhase.kariyer && _has(s, tie);
int _rel(SoloState s, String tie) =>
    relationOf(s, keyOf(s, personOf(s, tie)!.name));

/// Anahtar 'k_<tür>_...' biçimindedir; {kisi} o türdeki kişidir.
final List<SoloEvent> kCastEarly = [
  SoloEvent(
      'k_cocukluk_1',
      'Ortak kutu',
      '{kisi} çocukken gömdüğünüz kutuyu bulmuş. İçinde bir kaset ve "Ünlü olunca açılacak" yazan bir kâğıt var.',
      (s) => _prep(s, 'cocukluk'), const [
    _C(
        'Kasedi dinleyin',
        'İki çocuk bağıra bağıra şarkı söylüyordu. Biri detoneydi, ikiniz de "sendin" dediniz.',
        Fx(mood: 12, song: 6, rel: {'kisi': 8})),
    _C('Geri gömün', '"Daha ünlü değiliz" dedi {kisi}. Haklıydı. Şimdilik.',
        Fx(mood: 5, skill: 3, rel: {'kisi': 5})),
  ]),
  SoloEvent(
      'k_cocukluk_2',
      'Aynı hayal, iki kişi',
      '{kisi} da seçmelere başvurmuş ve sana söylememiş. Listeyi sen gördün.',
      (s) =>
          _prep(s, 'cocukluk') && personOf(s, 'cocukluk')!.joins && s.week >= 3,
      const [
        _C(
            '"Neden söylemedin?"',
            '"Kızarsın diye korktum." Kızmadın. En azından ona öyle dedin.',
            Fx(mood: -3, rel: {'kisi': 6})),
        _C(
            'Sürpriz yap, formunu birlikte doldur',
            'Hobiler kısmına ikiniz de aynı şeyi yazdınız.',
            Fx(mood: 6, bond: 2, rel: {'kisi': 12})),
        _C(
            'Hiç belli etme',
            'O günden sonra provalarını sana anlatmadı. Sen de ona.',
            Fx(skill: 4, rel: {'kisi': -12})),
      ]),
  SoloEvent(
      'k_kurs_1',
      'O bakış',
      'Eski dans kursunun önünden geçerken {kisi} camdan seni gördü. Perdeyi çekti.',
      (s) => _prep(s, 'kurs'), const [
    _C(
        'İçeri gir, selam ver',
        '"Senin yerin yok burada" dedi. Ama kapıyı da kapatmadı.',
        Fx(charm: 2, rel: {'kisi': 5})),
    _C(
        'Camın önünde dans et',
        'İçerideki çocuklar alkışladı. {kisi} müziği kapattı.',
        Fx(fans: 250, mood: 5, rel: {'kisi': -8})),
    _C(
        'Yoluna devam et',
        'O bakış eve kadar peşinden geldi. O gece fazladan çalıştın.',
        Fx(skill: 4, mood: -3)),
  ]),
  SoloEvent(
      'k_kurs_2',
      'Eski video',
      '{kisi} kurstan kalma bir videonu paylaşmış: düştüğün gösteri. Altına yalnızca bir gülücük koymuş.',
      (s) => _prep(s, 'kurs') && s.week >= 3, const [
    _C(
        'Videoyu sen de paylaş',
        '"Düştüm, kalktım, buradayım." Gülücük bir anda komik olmaktan çıktı.',
        Fx(fans: 700, mood: 6, fear: -8, rel: {'kisi': 2})),
    _C(
        'Ona özelden yaz',
        '"Sen de o gün ağlamıştın" yazdın. Video bir saat sonra silindi.',
        Fx(rel: {'kisi': 7})),
    _C('Engelle', 'Sessizlik iyi geldi.', Fx(mood: 4, rel: {'kisi': -6})),
  ]),
  SoloEvent(
      'k_eski_1',
      'Yanlışlıkla aranan numara',
      'Gece yarısı telefon çaldı. {kisi}. Kimse konuşmadı, ikiniz de kapatmadınız.',
      (s) => _prep(s, 'eski'), const [
    _C(
        '"İyi misin?"',
        '"İyiyim. Seni videoda gördüm." Üç dakika sürdü, üç gün aklından çıkmadı.',
        Fx(mood: 3, song: 8, rel: {'kisi': 10})),
    _C('Kapat', 'Ekran karardı. Yansımanda kendine baktın.',
        Fx(mood: -4, skill: 3, rel: {'kisi': -5})),
  ]),
  SoloEvent(
      'k_gizli_1',
      'Aynı otobüs',
      '{kisi} yanındaki koltuğa oturdu ve kulaklığının tekini uzattı.',
      (s) => _prep(s, 'gizli'), const [
    _C('Tak', 'Şarkı kötüydü. Yolculuk hiç bitmesin istedin.',
        Fx(mood: 12, rel: {'kisi': 10})),
    _C(
        'Kendi şarkını dinlet',
        '{kisi} başını kaldırdı: "Bu kim?" Cevap veremedin.',
        Fx(song: 8, mood: 6, rel: {'kisi': 7})),
  ]),
  SoloEvent(
      'k_kardes_1',
      'Kapıdaki valiz',
      '{kisi} habersiz geldi. "Annem bilmiyor. Bir hafta kalabilir miyim?"',
      (s) => _prep(s, 'kardes'), const [
    _C(
        'Yatağı ona ver',
        'Yerde yattın. Gece boyu fısıldaştınız, çocukken olduğu gibi.',
        Fx(energy: -8, mood: 12, rel: {'kisi': 10})),
    _C(
        'Annene haber ver',
        'Annen rahatladı. {kisi} ertesi sabah kahvaltı etmeden gitti.',
        Fx(rel: {'anne': 6, 'kisi': -9})),
  ]),
  SoloEvent(
      'k_ortak_1',
      'Grubun eski adı',
      '{kisi} ilk grubunuzun adını kendi hesabına yazmış. O ismi mutfakta birlikte bulmuştunuz.',
      (s) => _prep(s, 'ortak'), const [
    _C(
        '"O isim ikimizin" yaz',
        'Cevap iki gün sonra geldi: "Biliyorum. Bir gün geri dönersin diye duruyor."',
        Fx(mood: 4, rel: {'kisi': 9})),
    _C(
        'Yeni bir isim bul kendine',
        'Defterin ilk sayfasını yırttın. İkincisi daha iyiydi.',
        Fx(song: 8, rel: {'kisi': -3})),
    _C('Kavga et', 'Yorumlar ikiye bölündü. Eski mahallen hâlâ konuşuyor.',
        Fx(fans: 500, mood: -6, rel: {'kisi': -12})),
  ]),
  SoloEvent(
      'k_hoca_1',
      'Boş nota sehpası',
      '{kisi} seni müzik odasına çağırdı. "Öğrencilerime bir şey göster. Nasıl başladığını."',
      (s) => _prep(s, 'hoca'), const [
    _C(
        'Söyle',
        'En arkada bir çocuk ağzı açık dinledi. Sen de bir zamanlar o sıradaydın.',
        Fx(fear: -12, mood: 10, rel: {'kisi': 8})),
    _C(
        'Ders iste',
        'Bir saatlik ders üç saat sürdü. Ücret olarak bir çay istedi.',
        Fx(skill: 5, energy: -8, rel: {'kisi': 4})),
  ]),
  // ── Aynı ajansta ──
  SoloEvent(
      'k_cocukluk_3',
      'Listede ikiniz',
      'Eleme listesi asılmadan önce {kisi} elini tuttu: "Biri kalırsa öbürü küsmeyecek. Söz mü?"',
      (s) => _with(s, 'cocukluk'), const [
    _C(
        '"Söz"',
        'Serçe parmaklarınızı kenetlediniz. Sekiz yaşından beri yapmamıştınız.',
        Fx(mood: 10, rel: {'kisi': 10})),
    _C('"İkimiz de kalacağız"', 'O gece ikiniz de uyumadınız, çalıştınız.',
        Fx(skill: 5, energy: -14, rel: {'kisi': 6})),
  ]),
  SoloEvent(
      'k_kurs_3',
      'Fısıltı',
      '{kisi} öteki adaylara bir şeyler anlatıyor. Sen girince susuyorlar.',
      (s) => _with(s, 'kurs'), const [
    _C(
        'Ortada sor: "Benimle derdin ne?"',
        '"Gösteride solo benimdi. Sana verdiler, sen de düştün." Yıllardır bunu taşıyormuş.',
        Fx(lead: 8, mood: 3, rel: {'kisi': 14}),
        flag: 'kurs_neden'),
    _C('Aynı hikâyeyi önce sen anlat', 'Herkes güldü. Fısıltının tadı kaçtı.',
        Fx(charm: 4, rel: {'kisi': -6})),
    _C('Antrenöre söyle', 'Fısıltı kesildi. Bakışlar kesilmedi.',
        Fx(rel: {'kisi': -10, 'antrenor': 4})),
  ]),
  SoloEvent(
      'k_kurs_4',
      'Yarım kalan solo',
      'Antrenör ikili bir dans istedi ve seni {kisi} ile eşledi. Müzik, o günkü gösterinin müziği.',
      (s) => _with(s, 'kurs') && s.traineeWeek >= 4, const [
    _C(
        'Soloyu ona bırak',
        'Müzik bitti. {kisi} uzun süre yerinden kalkmadı. "Tamam" dedi. "Ödeştik."',
        Fx(lead: 12, mood: 8, rel: {'kisi': 26})),
    _C('Kendi yerini al', 'Bu kez düşmedin. Ama aynada onun yüzünü gördün.',
        Fx(skill: 6, rel: {'kisi': -10})),
  ]),
  SoloEvent(
      'k_eski_2',
      'Aynı prova odası',
      'Kapı açıldı, yeni aday girdi: {kisi}. Antrenör: "Tanışıyor musunuz?"',
      (s) => _with(s, 'eski'), const [
    _C('"Bir zamanlar"', '{kisi} gülmemek için dudağını ısırdı. Sen de.',
        Fx(mood: 6, rel: {'kisi': 10})),
    _C('"Hayır"', 'O da "hayır" dedi. İkiniz de fazla hızlı.',
        Fx(mood: -5, skill: 3, rel: {'kisi': -6})),
  ]),
  SoloEvent(
      'k_gizli_2',
      'Omuz omuza',
      'Kayıt odasında elektrik kesildi. Karanlıkta {kisi} fısıldadı: "Korkuyor musun?"',
      (s) => _with(s, 'gizli'), const [
    _C('"Biraz"', 'Elini buldu. Işık gelince ikiniz de tavana bakıyordunuz.',
        Fx(mood: 14, rel: {'kisi': 14})),
    _C(
        'Şarkı söylemeye başla',
        'Karanlıkta iki ses. Mikrofon açık kalmış, kayıt hâlâ duruyor.',
        Fx(song: 12, mood: 8, rel: {'kisi': 9})),
  ]),
  SoloEvent(
      'k_kardes_2',
      'Aynı soyadı',
      'Jüri iki formu yan yana koydu: {kisi} ve sen. "Hanginiz daha iyi?"',
      (s) => _with(s, 'kardes'), const [
    _C('"O"', '{kisi} seni masanın altından tekmeledi: "O." Jüri güldü.',
        Fx(lead: 8, mood: 8, rel: {'kisi': 14})),
    _C('"Ben"', 'Salon güldü, {kisi} gülmedi. Akşam yemeğinde tuzu uzatmadı.',
        Fx(charm: 4, rel: {'kisi': -14})),
  ]),
  SoloEvent(
      'k_ortak_2',
      'Eski koreografi',
      'Müzik başlayınca {kisi} ile aynı anda aynı adımı attınız. Mutfakta uydurduğunuz adımı.',
      (s) => _with(s, 'ortak'), const [
    _C(
        'Sonuna kadar götürün',
        'Kimse nefes almadı. Bittiğinde ikiniz de sebepsiz güldünüz.',
        Fx(skill: 5, mood: 12, rel: {'kisi': 20})),
    _C('Dur', '{kisi} tek başına bitirdi. Alkış onundu.',
        Fx(mood: -6, rel: {'kisi': -6})),
  ]),
];

final List<SoloEvent> kCastCareer = [
  SoloEvent(
      'k_cocukluk_4',
      'Kutunun günü',
      '{kisi} elinde toprağa bulanmış kutuyla kapında: "Artık ünlüsün. Açılacak demiştik."',
      (s) => _car(s, 'cocukluk') && s.turn > 20, const [
    _C(
        'Sahnede birlikte açın',
        'Kasetteki iki çocuk koca salona şarkı söyledi. Yirmi bin kişi eşlik etti.',
        Fx(fans: 3000, mood: 20, rel: {'kisi': 15})),
    _C(
        'Yalnız ikiniz açın',
        'Kâğıdın arkasında bir satır daha varmış: "Ayrılmak yok."',
        Fx(mood: 18, song: 8, rel: {'kisi': 20})),
    _C(
        '"Bugün çok doluyum"',
        'Kutuyu kapıcıya bırakmış. Üstünde toprak hâlâ ıslaktı.',
        Fx(mood: -8, rel: {'kisi': -22})),
  ]),
  SoloEvent(
      'k_cocukluk_5',
      'Borç',
      '{kisi} gözlerini kaçırıyor: "Dükkânı kapatıyorlar. Kimseden isteyemedim."',
      (s) => _car(s, 'cocukluk'), const [
    _C('Yardım et', 'Dükkânın camında artık küçük bir afişin var.',
        Fx(money: -4000, mood: 8, rel: {'kisi': 14})),
    _C('Dükkânda konser ver', 'Sokak kapandı. Kasada kuyruk üç gün sürdü.',
        Fx(energy: -18, fans: 1500, image: 5, rel: {'kisi': 20})),
    _C(
        '"Elimden gelmiyor"',
        '"Sorun değil" dedi. Bir daha hiçbir şey istemedi.',
        Fx(mood: -6, rel: {'kisi': -18})),
  ]),
  SoloEvent(
      'k_kurs_5',
      'İçeriden bilgi',
      'Bir magazin programında gölge bir siluet kurs günlerini anlatıyor: "Hep hile yapardı." Sesi değiştirmişler. {kisi} elini aynı oynatıyor.',
      (s) => _car(s, 'kurs') && _rel(s, 'kurs') < 45, const [
    _C(
        'Programa bağlan',
        '"Merhaba {kisi}, solonu geri vereyim mi?" Siluet dondu. Sonra ışığı açtı ve güldü.',
        Fx(fans: 2500, charm: 3, rel: {'kisi': 12})),
    _C('Dava aç', 'Özür metni üç satırdı. Aranızdaki yol on yıl uzadı.',
        Fx(money: -1500, image: 4, rel: {'kisi': -20})),
    _C('Sus', 'Bir hafta konuşuldu, sonra başka bir siluet çıktı.',
        Fx(image: -4, mood: -5)),
  ]),
  SoloEvent(
      'k_kurs_6',
      'Beklenmedik savunma',
      'Linçin ortasında ilk savunma ondan geldi. {kisi}: "Onu ben bile sevmem, ama bunu yapmaz."',
      (s) => _car(s, 'kurs') && _rel(s, 'kurs') >= 35 && s.turn > 16, const [
    _C(
        '"Teşekkür ederim, sanırım" yaz',
        'İki eski düşmanın mesajlaşması yılın en komik olayı oldu.',
        Fx(fans: 2200, image: 6, rel: {'kisi': 14})),
    _C(
        'Koreografını ona teklif et',
        'İlk prova kavgayla başladı, alkışla bitti. Dans artık onun imzası.',
        Fx(money: -1500, skill: 3, image: 3, rel: {'kisi': 22})),
  ]),
  SoloEvent(
      'k_eski_3',
      'Şarkıdaki kim?',
      '{kisi} canlı yayında soruyu duydu: "O ayrılık şarkısı size mi yazıldı?" Şimdi herkes sana bakıyor.',
      (s) =>
          _car(s, 'eski') &&
          s.partner != personOf(s, 'eski')!.name &&
          s.songs.isNotEmpty,
      const [
        _C(
            '"Evet"',
            '{kisi} yayını kapattı, telefonunu açtı. "Güzel şarkıymış" yazdı.',
            Fx(fans: 3000, mood: 5, rel: {'kisi': 14})),
        _C(
            '"Hayır, kedime yazdım"',
            'Kediler için yazılmış en acıklı şarkı seçildi.',
            Fx(fans: 1500, charm: 2, rel: {'kisi': -4})),
      ]),
  SoloEvent(
      'k_eski_4',
      'Eski kapı',
      '{kisi} yağmurda, elinde yıllar önce sende unuttuğu kazak: "Bunu geri vermeye gelmedim aslında."',
      (s) => _car(s, 'eski') && s.love == 0 && _rel(s, 'eski') >= 45, const [
    _C(
        'İçeri al, yeniden dene',
        'Kazak kapının arkasına asıldı. Bu kez orada kaldı.',
        Fx(mood: 22, rel: {'kisi': 20}),
        flag: 'kisi_sevgili'),
    _C(
        '"Arkadaş kalalım, bu kez gerçekten"',
        'İkiniz de rahatladınız. Kazağı sana bıraktı.',
        Fx(mood: 8, rel: {'kisi': 8})),
    _C('Kapıyı kapat', 'Kapının iki yanında bir süre iki kişi durdu.',
        Fx(mood: -10, song: 12, rel: {'kisi': -20})),
  ]),
  SoloEvent(
      'k_gizli_3',
      'Günlük',
      'Taşınırken eski günlüğün {kisi} önüne düştü. Açık sayfada kendi adı yazıyor. Kırk yedi kez.',
      (s) => _car(s, 'gizli') && s.love == 0 && s.turn > 6, const [
    _C(
        '"Hâlâ öyle"',
        '{kisi} kalemi aldı, altına senin adını yazdı. Kırk sekiz kez.',
        Fx(mood: 28, rel: {'kisi': 24}),
        flag: 'kisi_sevgili',
        chance: .65,
        bad: '"Bunu bilseydim..." dedi ve bitirmedi. Bazı cümleler öyle kalır.',
        badFx: Fx(mood: -16, song: 16, rel: {'kisi': -4})),
    _C('"Çocukluk işte"', 'Güldünüz. Günlüğü kutunun en altına koydun.',
        Fx(mood: -5, song: 8)),
  ]),
  SoloEvent(
      'k_gizli_4',
      'Düğün davetiyesi',
      '{kisi} sana bir zarf uzattı. Üstünde iki isim var, biri onun. Öteki sen değilsin.',
      (s) =>
          _car(s, 'gizli') &&
          s.partner != personOf(s, 'gizli')!.name &&
          s.last.containsKey('k_gizli_3') &&
          s.turn > 60,
      const [
        _C('Düğünde şarkı söyle', 'Herkes mutluluktan ağladığını sandı.',
            Fx(mood: -8, song: 18, image: 4, rel: {'kisi': 10})),
        _C(
            'Turneyi bahane et',
            'O gece başka bir şehirde, en iyi konserini verdin.',
            Fx(skill: 3, fans: 1500, rel: {'kisi': -12})),
      ]),
  SoloEvent(
      'k_kardes_3',
      'Gölgede',
      '{kisi} bağırdı: "Ben artık senin kardeşin değil, kendim olmak istiyorum! Herkes önce seni soruyor."',
      (s) => _car(s, 'kardes') && s.fans > 20000, const [
    _C('Dinle', 'İki saat konuştu. Sen ilk kez onun sahnesinde seyirciydin.',
        Fx(mood: 4, energy: -6, rel: {'kisi': 18})),
    _C(
        'Ona bir sahne ayarla',
        'Adı afişte seninkinden büyüktü. Bunu sen istemiştin.',
        Fx(money: -2000, image: 4, rel: {'kisi': 22})),
    _C(
        '"Kıskanıyorsun"',
        'Kapı çarptı. O akşam aynı masada iki ayrı sofra vardı.',
        Fx(mood: -8, rel: {'kisi': -24})),
  ]),
  SoloEvent(
      'k_kardes_4',
      'İlk seçme',
      '{kisi} jürinin önünde. Senin adını vermemiş. Kapıda bekliyorsun, içeriden bir ses geliyor.',
      (s) => _car(s, 'kardes') && s.turn > 30, const [
    _C('Kapıda bekle', 'Çıktığında ağlıyordu. İyi olan türden.',
        Fx(mood: 20, rel: {'kisi': 16})),
    _C('Jüriyi ara', 'Kabul edildi. Bir ay sonra öğrendi ve bir yıl konuşmadı.',
        Fx(image: -6, rel: {'kisi': -26})),
  ]),
  SoloEvent(
      'k_kardes_5',
      'Aynı kulis',
      '{kisi} artık başka bir grupta. Bu gece aynı sahnede, sizden hemen önce çıkıyor. Kuliste iki kapı yan yana, soyadı aynı.',
      (s) =>
          _car(s, 'kardes') &&
          s.last.containsKey('k_kardes_4') &&
          s.turn - s.last['k_kardes_4']! > 16,
      const [
        _C(
            'Perde arkasından izle',
            'Bitirdiğinde ilk sana baktı. Baş parmağını kaldırdın, çocukken yaptığın gibi.',
            Fx(mood: 18, rel: {'kisi': 14})),
        _C(
            'Son şarkıda birlikte çıkın',
            'Salon önce şaşırdı, sonra benzediğinizi gördü.',
            Fx(fans: 4000, mood: 14, image: 4, rel: {'kisi': 18})),
        _C(
            '"Bu gece rakibiz"',
            'Güldü: "Her gece öyleydik." Listede bir sıra altınızda kaldılar.',
            Fx(skill: 3, rel: {'kisi': -4})),
      ]),
  SoloEvent(
      'k_ortak_3',
      'Söz kimin?',
      '{kisi} basına konuştu: "O nakaratı mutfakta ben yazdım." Yarı yarıya haklı.',
      (s) => _car(s, 'ortak') && s.songs.length >= 2, const [
    _C(
        'Adını şarkıya ekle',
        'Telefon mesajı kısaydı: "Mutfağı hatırladığına sevindim."',
        Fx(money: -2500, image: 7, rel: {'kisi': 26})),
    _C('Mahkemeye git', 'Kazandın. Salonda selam vermeden yan yana yürüdünüz.',
        Fx(money: 2000, image: -5, rel: {'kisi': -24})),
    _C(
        'Birlikte yeni bir şarkı yazın',
        'Aynı mutfak, aynı iki sandalye. Sabaha üç şarkınız vardı.',
        Fx(song: 22, energy: -14, rel: {'kisi': 20})),
  ]),
  SoloEvent(
      'k_ortak_4',
      'Yirmi kişilik konser',
      '{kisi} ilk çaldığınız kafede sahneye çıkıyor. Seyirci yirmi kişi. Arkada bir boş sandalye var.',
      (s) => _car(s, 'ortak') && s.turn > 30, const [
    _C(
        'Sandalyeye otur',
        'Son şarkıda gözü sana takıldı. Söz yerine "geldin" dedi, ritmi bozulmadı.',
        Fx(mood: 16, song: 8, rel: {'kisi': 18})),
    _C(
        'Sahneye çık, ikinci sesi yap',
        'Yirmi kişi o geceyi ömrü boyunca anlatacak.',
        Fx(mood: 18, fans: 1800, rel: {'kisi': 22})),
    _C('Dışarıdan dinle, git', 'Camda buğu vardı. Parmağınla bir nota çizdin.',
        Fx(mood: -4, song: 10)),
  ]),
  SoloEvent(
      'k_hoca_2',
      'Son ders',
      '{kisi} emekli oluyor. Okul küçük bir tören yapacak, çağrılı listesinde adının yanında soru işareti var.',
      (s) => _car(s, 'hoca') && s.turn > 12, const [
    _C(
        'Git, ilk şarkınızı söyle',
        '{kisi} parmağıyla tempo tuttu ve bir yerde "geç girdin" dedi. Haklıydı.',
        Fx(mood: 18, image: 5, energy: -10, rel: {'kisi': 20})),
    _C('Okula bir piyano gönder', 'Kapağında tek satır: "Geç kalanlar için."',
        Fx(money: -3500, image: 6, rel: {'kisi': 12})),
    _C('Program dolu', 'Soru işareti silinmiş, yerine çizgi çekilmiş.',
        Fx(mood: -9, rel: {'kisi': -20})),
  ]),
  SoloEvent(
      'k_hoca_3',
      'Kırmızı kalem',
      '{kisi} son albümünü dinlemiş ve sana iki sayfa yazmış. Kırmızı kalemle.',
      (s) => _car(s, 'hoca') && s.albums.isNotEmpty, const [
    _C('Hepsini uygula', 'Üçüncü maddede haklı çıktı. Birincide de. Hepsinde.',
        Fx(skill: 4, energy: -10, rel: {'kisi': 8})),
    _C('Çerçeveletip as', 'Stüdyoya giren herkes önce onu okuyor.',
        Fx(mood: 10, song: 6, rel: {'kisi': 10})),
  ]),
];

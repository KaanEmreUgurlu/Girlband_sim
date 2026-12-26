import 'solo_career_events.dart';
import 'solo_course.dart';
import 'solo_cast_events.dart';
import 'solo_life_events.dart';
import 'solo_state.dart';

class Fx {
  final int energy, mood, money, charm, fans, bond, lead, song, fear;
  final int? skill; // güçlü yöne (onBest: en iyi yeteneğe) eklenir
  final bool onBest;
  final int image;

  /// Kişi anahtarı -> ilişki değişimi. 'who' ve 'who2' olayın kahramanları,
  /// 'all' bütün grup.
  final Map<String, int> rel;
  const Fx(
      {this.energy = 0,
      this.mood = 0,
      this.money = 0,
      this.charm = 0,
      this.fans = 0,
      this.bond = 0,
      this.lead = 0,
      this.song = 0,
      this.fear = 0,
      this.skill,
      this.onBest = false,
      this.image = 0,
      this.rel = const {}});
}

class SoloChoice {
  final String label, outcome;
  final Fx fx;
  final String? flag;
  final Ending? ending;

  /// Riskli seçim: [chance] olasılıkla iyi sonuç, yoksa [bad] ve [badFx].
  final double chance;
  final String? bad;
  final Fx? badFx;
  final String? badFlag;

  /// Sonucu Dans Düellosu belirler; oynanmazsa [chance] konuşur.
  final bool duel;
  const SoloChoice(this.label, this.outcome, this.fx,
      {this.flag,
      this.ending,
      this.chance = 1,
      this.bad,
      this.badFx,
      this.badFlag,
      this.duel = false});
}

class SoloEvent {
  final String key, title, text;
  final bool Function(SoloState) when;
  final bool urgent; // koşul oluşunca hemen gelir
  final bool sudden; // hazırlıksız yakalar
  final List<SoloChoice> choices;
  const SoloEvent(this.key, this.title, this.text, this.when, this.choices,
      {this.urgent = false, this.sudden = false});
}

/// Kariyerde bu olayların yaşanması için gereken en az takipçi: yeni çıkış
/// yapmış biri stadyum, marka ya da gündem hikâyesi yaşamaz.
const Map<String, int> kMinFans = {
  'iptal_konser': 10000,
  'eski_mesaj': 10000,
  'diyet_markasi': 10000,
  'ani_ses': 10000,
  'kavga_para': 20000,
  'ani_elektrik': 20000,
};

/// Bütün olaylar: hazırlık, stajyerlik ve kariyer.
final List<SoloEvent> kAllSoloEvents = [...kSoloEvents, ...kCareerEvents];

SoloEvent? soloEventOf(String key) =>
    kAllSoloEvents.where((e) => e.key == key).firstOrNull;

bool _prep(SoloState s) => s.phase == SoloPhase.hazirlik;
bool _tr(SoloState s) => s.phase == SoloPhase.stajyer;
bool _here(SoloState s, String name) =>
    _tr(s) && s.peers.any((p) => p.name == name && !p.out);
typedef _C = SoloChoice;

/// Her olay bir oyunda bir kez çıkar; hepsinde bedava bir seçenek vardır.
final List<SoloEvent> kSoloEvents = [
  ...kEarlySudden,
  ...kCastEarly,
  ...kMeetings,
  const SoloEvent(
      'komsu',
      'Duvardan gelen ses',
      'Gece yarısı prova yaparken komşu duvara vurdu. Sonra kapın çaldı.',
      _prep, [
    _C(
        'Özür dile, çay ikram et',
        'Meğer eski bir müzik öğretmeniymiş. Sana bir nefes tekniği gösterdi.',
        Fx(skill: 3, mood: 5)),
    _C(
        'Kapıyı açma',
        'Kapının altından bir not kaydı: "Nakarat güzeldi ama alçak sesle."',
        Fx(mood: 2)),
  ]),
  const SoloEvent(
      'sokak',
      'Meydanda bir hoparlör',
      'Meydanda gençler sırayla şarkı söylüyor. {friend} seni itti: "Hadi, sıra sende!"',
      _prep, [
    _C(
        'Çık ve söyle',
        'İlk satırda sesin titredi, ikincisinde kalabalık büyüdü.',
        Fx(energy: -10, fans: 350, charm: 4, fear: -12)),
    _C('Kenardan eşlik et', 'Ritmi ellerinle tuttun. Belki bir dahaki sefere.',
        Fx(mood: 4, fear: -3)),
  ]),
  SoloEvent(
      'viral',
      'Bir gecede',
      'Dün çektiğin on saniyelik video hızla yayılıyor. Yorumlarda herkes "Bu kim?" diye soruyor.',
      (s) => _prep(s) && s.fans >= 500, const [
    _C(
        'Devamını çek',
        'Uykusuz kaldın ama artık seni tanıyan binlerce kişi var.',
        Fx(energy: -20, fans: 1800, charm: 3)),
    _C('Kısa bir teşekkür yaz', 'İçten cevabın videodan çok beğenildi.',
        Fx(fans: 900, mood: 8)),
  ]),
  const SoloEvent(
      'anne',
      'Annenin sesi',
      'Telefonda annen: "Yemek yiyor musun? Dönmek istersen odan duruyor."',
      _prep, [
    _C(
        'Her şeyi anlat',
        'Uzun uzun konuştunuz. Ertesi gün küçük bir havale geldi.',
        Fx(mood: 12, money: 600)),
    _C(
        '"Her şey yolunda" de',
        'Telefonu kapatınca biraz ağladın, sonra çalıştın.',
        Fx(mood: -5, skill: 3)),
  ]),
  SoloEvent(
      'sahte_menajer',
      'Parlak kartvizit',
      'Şık giyimli biri kartını uzattı: "2.000₺ kayıt ücretiyle seni yıldız yaparım."',
      (s) => _prep(s) && s.money >= 500, const [
    _C('Ajansı araştır', 'Böyle bir ajans yokmuş. Uyarı videon çok paylaşıldı.',
        Fx(fans: 600, charm: 3)),
    _C('Parayı ver', 'Ertesi gün numara kapalıydı. Pahalı bir ders oldu.',
        Fx(money: -2000, mood: -12)),
  ]),
  const SoloEvent('bozuk_ayakkabi', 'Açılan taban',
      'Dans ayakkabının tabanı provanın ortasında açıldı.', _prep, [
    _C('Yenisini al', 'Yeni ayakkabılarla dönüşler bambaşka.',
        Fx(money: -450, mood: 6, skill: 3)),
    _C(
        'Bantla ve devam et',
        'Gümüş bant ışıkta parlıyor. Bir çocuk "Çok havalı!" dedi.',
        Fx(charm: 3, energy: -5)),
  ]),
  const SoloEvent(
      'rival_ilk',
      'Aynadaki rakip',
      '{kurs} koridorunda {rival} seni süzdü: "Güzel deneme. Seçmelerde kendini fazla yorma."',
      _prep, [
    _C(
        '"Orada görüşürüz" de',
        '{rival} güldü ama provaya bir saat erken gelmeye başladı. Sen de.',
        Fx(skill: 4, energy: -8),
        flag: 'rekabet'),
    _C(
        'Dönüşünü öv, nasıl yaptığını sor',
        '{rival} şaşırdı. Adımı iki kez yavaşça gösterdi.',
        Fx(skill: 3, charm: 2),
        flag: 'saygi'),
  ]),
  const SoloEvent(
      'dugun',
      'Düğün solisti',
      'Bir düğün orkestrası son dakika solist arıyor. Ücret iyi, repertuvar... ilginç.',
      _prep, [
    _C(
        'Kabul et',
        'Üç saat söyledin, iki kez halay çektin. Hiçbir sahne bu kadar terletmemişti.',
        Fx(money: 1400, energy: -28, fear: -10, charm: 2)),
    _C('Kibarca reddet', 'O akşam erken uyudun.', Fx(energy: 12)),
  ]),
  const SoloEvent('defter', 'Boş sayfa',
      'Otobüste aklına bir melodi geldi ve gitmiyor.', _prep, [
    _C('Deftere yaz', 'Üç durak fazla gittin. Ama artık bir nakaratın var.',
        Fx(song: 12, mood: 5)),
    _C('Mırıldanıp videoya çek', 'Otobüsteki teyze de eşlik etti.',
        Fx(fans: 400, mood: 4)),
  ]),
  SoloEvent(
      'hasta',
      'Boğaz ağrısı',
      'Uyandığında sesin çıkmıyor. Bu hafta çok yüklendin.',
      (s) => _prep(s) && s.energy < 45, const [
    _C('Dinlen, zencefil iç', '{friend} çorba getirdi. İki günde toparlandın.',
        Fx(energy: 25, bond: 6)),
    _C('Aldırma', 'Sesin döndü ama yorgunluğun kaldı.',
        Fx(energy: -15, mood: -6, skill: 2)),
  ]),
  SoloEvent(
      'friend_red',
      '{friend} ağlıyor',
      '{friend} ilk seçmesinden elenmiş. Merdivende tek başına oturuyor.',
      (s) => _prep(s) && s.week >= 5, const [
    _C('Yanına otur', 'Saatlerce konuştunuz. Sonunda ikiniz de güldünüz.',
        Fx(bond: 20, mood: 4, energy: -6)),
    _C(
        'Yarın için ders ayarla',
        'Sabah altıda ikiniz de aynanın karşısındaydınız.',
        Fx(bond: 10, skill: 3, lead: 6)),
  ]),
  SoloEvent(
      'gece_yarisi_sorusu',
      'Uykusuz gece',
      'Birkaç kapı yüzüne kapandı. Tavana bakıyorsun: "Ya olmazsa?"',
      (s) => _prep(s) && s.auditions >= 2, const [
    _C(
        'Neden başladığını yaz',
        'Liste uzadı. En altta: "Çünkü sahnede ben benim."',
        Fx(mood: 15, song: 6)),
    _C('Kalk ve çalış', 'Güneş doğarken adım oturdu.',
        Fx(skill: 4, energy: -15)),
  ]),
  SoloEvent(
      'masa_teklifi',
      'Başka bir kapı',
      'Seçme salonunda seni hep gören bir yönetici durdurdu: "Adayları bir bakışta tanıyorsun. Bizimle menajer yardımcısı olarak çalışmak ister misin?"',
      (s) => _prep(s) && (s.eliminations >= 1 || s.auditions >= 4), const [
    _C(
        '"Ben sahneyi istiyorum"',
        'Yönetici başını salladı: "O zaman seni sahnede izlerim."',
        Fx(mood: 10, skill: 3)),
    _C('Teklifi kabul et (oyun biter)', 'El sıkıştınız.', Fx(),
        ending: Ending.menajer),
  ]),
  // ── Stajyerlik ──
  SoloEvent(
      'ilk_gun',
      'İlk gün',
      '{agency} binasının kapısından girdin. On aday, tek ayna. {friend} el sallıyor; {rival} sallamıyor.',
      (s) => _tr(s),
      const [
        _C('Herkesle tanış', 'Akşama bütün isimleri öğrenmiştin.',
            Fx(lead: 10, charm: 3, energy: -6)),
        _C(
            'Hemen provaya başla',
            'Antrenör defterine bir şey yazdı ve gülümsedi.',
            Fx(skill: 4, energy: -10)),
      ],
      urgent: true),
  SoloEvent(
      'merkez',
      'Merkez kim?',
      'Yeni dansta tek merkez var. Hem sen hem {rival} istiyorsunuz.',
      (s) => _here(s, s.rival) && s.traineeWeek >= 2, const [
    _C(
        'Dans düellosu öner',
        'Düelloyu sen aldın, bütün salon ayağa kalktı.',
        Fx(skill: 4, energy: -15, charm: 5),
        duel: true,
        chance: .6,
        bad: '{rival} bu kez seni geçti. Salon onu alkışladı.',
        badFx: Fx(skill: 2, energy: -15, mood: -8)),
    _C(
        'Merkezi paylaşmayı öner',
        'Yarısı onun, yarısı senin. Antrenör: "Neden kimse bunu düşünmedi?"',
        Fx(lead: 14, mood: 5)),
    _C('Vazgeç', 'Arkadan izledin. {friend} omzuna dokundu.',
        Fx(mood: -8, bond: 6)),
  ]),
  const SoloEvent('gizli_demo', 'Stüdyonun ışığı',
      'Gece stüdyonun kapısı açık kalmış. İçeride boş bir mikrofon var.', _tr, [
    _C('Kendi şarkını kaydet', 'Kaydı kimseye söylemedin. Ama silmedin de.',
        Fx(song: 16, energy: -12),
        flag: 'demo'),
    _C('Işığı kapat, uyu', 'Sabah dinlenmiş uyandın.', Fx(energy: 15)),
  ]),
  SoloEvent(
      'demo_bulundu',
      'Bu kimin sesi?',
      'Yapımcı stüdyo bilgisayarında isimsiz bir demo bulmuş ve herkesin önünde çaldı.',
      (s) => _here(s, s.friend) && s.flags.contains('demo'),
      const [
        _C(
            '"Benim" de',
            'Kısa bir sessizlik oldu. Sonra yapımcı: "Devamı var mı?"',
            Fx(song: 14, charm: 5, mood: 10)),
        _C('Sus', '{friend} sana baktı. Biliyordu ama sırrını tuttu.',
            Fx(bond: 10, song: 6)),
      ],
      urgent: true),
  const SoloEvent(
      'diyet',
      'Asansördeki söz',
      'Bir görevli "Kamera kilo ekler, dikkat et" dedi. Bir aday o günden beri yemek yemiyor.',
      _tr, [
    _C(
        'Antrenörle konuş',
        'Ajans o görevliyi uyardı. Akşam bütün adaylar aynı masada yemek yedi.',
        Fx(lead: 14, mood: 6)),
    _C('Adayı yemeğe çağır', 'Konuşmadan makarna yediniz. Tabağı bitirdi.',
        Fx(lead: 8, bond: 4, mood: 6)),
  ]),
  SoloEvent(
      'rival_sakat',
      'Burkulan bilek',
      '{rival} provada düştü ve bileğini tuttu. Kimse görmedi, yalnızca sen gördün.',
      (s) => _here(s, s.rival) && s.traineeWeek >= 3, const [
    _C(
        'Revire götür',
        '{rival} yolda fısıldadı: "Ben olsam yapar mıydım, bilmiyorum."',
        Fx(lead: 10, mood: 8, energy: -6),
        flag: 'baris'),
    _C('Görmezden gel', 'O gece uyku tutmadı.', Fx(mood: -12, skill: 3)),
  ]),
  SoloEvent(
      'rival_baris',
      'İki kahve',
      '{rival} masana iki kahve koydu: "Finale birlikte hazırlanalım mı?"',
      (s) =>
          _here(s, s.rival) && s.flags.contains('baris') && s.traineeWeek >= 6,
      const [
        _C('Kabul et', 'Onun dönüşleri, senin enerjin. İkiniz de hızlandınız.',
            Fx(skill: 6, mood: 10, energy: -10)),
        _C('Kahveyi al, yalnız çalış', 'Kahve güzeldi.', Fx(energy: 15)),
      ]),
  SoloEvent(
      'canli_yayin',
      'Kırmızı ışık',
      'Ajansın canlı yayınında kamera birden sana döndü. Yirmi bin kişi izliyor.',
      (s) => _here(s, s.friend), const [
    _C('Şaka yap', 'Şakan ertesi gün herkesin dilindeydi.',
        Fx(fans: 2200, charm: 5, fear: -8)),
    _C('Kısa bir nakarat söyle', 'Yorumlar kalplerle doldu.',
        Fx(fans: 1700, skill: 2, fear: -8)),
    _C(
        'Yanındakini öne it',
        '{friend} parladı. Sen kadrajın kenarında gülümsüyordun.',
        Fx(bond: 14, lead: 8)),
  ]),
  SoloEvent(
      'friend_sinir',
      'Çizgide iki kişi',
      '{friend} fısıldadı: "Son sırada ikimizden biri kalacakmış." Gözleri dolu.',
      (s) => _here(s, s.friend) && s.traineeWeek >= 5, const [
    _C(
        'Birlikte gece provası yap',
        'Sabaha kadar çalıştınız. İkiniz de daha iyisiniz.',
        Fx(bond: 18, skill: 4, energy: -20)),
    _C(
        '"Kendimize bakalım" de',
        'Haklıydın belki. Ama koridor daha uzun geldi.',
        Fx(skill: 4, bond: -15, mood: -4)),
  ]),
  SoloEvent(
      'kacis',
      'Çatı katı',
      'Bütün hafta aynı ayna, aynı şarkı. {friend} çatının anahtarını bulmuş.',
      (s) => _here(s, s.friend), const [
    _C(
        'Çatıda şehri izle',
        'Neon tabelalar altınızda. "Bir gün bizim adımız yazacak."',
        Fx(mood: 16, bond: 10)),
    _C('Odada kal, çalış', 'Boş provada her hata daha net duyuluyor.',
        Fx(skill: 4, energy: -8)),
  ]),
  SoloEvent(
      'takim_kurma',
      'Takımlar açıklanıyor',
      'Görev şarkısı belli oldu ve üçerli takımlar kuruluyor. Kaptanlık için el kaldıran var mı?',
      (s) => _tr(s), const [
    _C(
        'Elini kaldır',
        'Parçaları paylaştırdın, provayı sen saydın. Kimse geç kalmadı.',
        Fx(lead: 14, energy: -10, charm: 2)),
    _C(
        'Kaptana uy, zor kısmı iste',
        'Kimsenin istemediği geçişi aldın ve temiz yaptın.',
        Fx(skill: 5, energy: -8)),
  ]),
  SoloEvent(
      'kirk_sekiz',
      '48 saat',
      'Koreografi yeni geldi ve sahneye iki gün kaldı. Saat gece üç, takımın yarısı yerde yatıyor.',
      (s) => _tr(s) && s.traineeWeek >= 2, const [
    _C('Müziği bir daha aç', 'Güneş doğarken üçünüz de aynı anda döndünüz.',
        Fx(skill: 5, lead: 5, energy: -22)),
    _C(
        'Herkesi uyut, sabah erken başla',
        'Dinlenmiş bir takım, yorgun üç kişiden iyiydi.',
        Fx(energy: 14, lead: 8, mood: 4)),
  ]),
  SoloEvent(
      'ses_mi_dans_mi',
      'Yorumlarda kavga',
      'İzleyici ikiye bölündü: "Dans edenler hep kurtuluyor!" ve "Grup bu, sahnede durmak yetmez!" Adın iki tarafta da geçiyor.',
      (s) => _tr(s) && s.traineeWeek >= 3, const [
    _C(
        'Zayıf yönüne çalış',
        'Bir sonraki bölümde yorumlar değişti: "Bu gelişim gerçek mi?"',
        Fx(skill: 5, fans: 700, energy: -12)),
    _C(
        'Canlı yayında tek başına söyle',
        'Müziksiz okudun. Yayın kapanınca telefonun ısınmıştı.',
        Fx(fans: 2600, charm: 4),
        chance: .65,
        bad: 'İlk notada sesin çatladı. O an kısa videoya dönüştü.',
        badFx: Fx(fans: 900, mood: -14)),
  ]),
  SoloEvent(
      'konuk_juri',
      'Konuk jüri',
      'Bu hafta jüride çocukluk idolün var. Sana dönüp "Bir şey göster" dedi.',
      (s) => _tr(s) && s.traineeWeek >= 4, const [
    _C(
        'Şarkısını kendi tarzınla söyle',
        'Gözlerini kapattı, sonuna kadar açmadı. "Bunu bana gönder."',
        Fx(charm: 8, mood: 12, fans: 1200),
        chance: .7,
        bad: 'Sözleri karıştırdın. Güldü ve seninle birlikte tamamladı.',
        badFx: Fx(mood: 4, fear: -10)),
    _C('Teşekkür et, elini sık', '"Kibar olmak da bir yetenek" dedi.',
        Fx(charm: 4, mood: 6)),
  ]),
  SoloEvent(
      'kurgu',
      'Kötü kurgu',
      'Yayınlanan bölümde bir cümlen kesilmiş; {friend} için söylediğin iltifat hakarete dönmüş.',
      (s) => _here(s, s.friend) && s.traineeWeek >= 4, const [
    _C(
        'Önce {friend} ile konuş',
        'Ham görüntüyü birlikte izlediniz. Ertesi gün o da seni savundu.',
        Fx(bond: 14, fans: 800)),
    _C('Yapımcıya itiraz et', 'Bir sonraki bölümde sahnenin tamamı yayınlandı.',
        Fx(lead: 8, mood: 4)),
    _C('Sus, geçer', 'Geçti. Ama {friend} iki gün konuşmadı.',
        Fx(bond: -14, mood: -8)),
  ]),
  SoloEvent(
      'final_oncesi',
      'Son gece',
      'Yarın son değerlendirme. Boş sahnede tek başınasın.',
      (s) =>
          _tr(s) && s.traineeWeek >= (s.flags.contains('takvim') ? 7 : 10),
      const [
        _C('Son bir kez baştan al', 'Her adım yerine oturdu.',
            Fx(skill: 4, energy: -12)),
        _C('Sahnenin ortasında dur ve nefes al', 'Kalbin yavaşladı. Hazırsın.',
            Fx(mood: 18, fear: -20)),
      ],
      urgent: true),
];

/// Stajyerlik olayları; yeni bir ajansa girince yeniden çıkabilirler.
final Set<String> kTraineeEventKeys =
    kSoloEvents.skipWhile((e) => e.key != 'ilk_gun').map((e) => e.key).toSet();

import 'solo_cast_events.dart';
import 'solo_events.dart';
import 'solo_foe_events.dart';
import 'solo_house_events.dart';
import 'solo_life_events.dart';
import 'solo_love_events.dart';
import 'solo_more_events.dart';
import 'solo_news_events.dart';
import 'solo_people.dart';
import 'solo_state.dart';

typedef _C = SoloChoice;

bool _car(SoloState s) => s.phase == SoloPhase.kariyer;
bool _grp(SoloState s) => _car(s) && s.path != SoloPath.solo;
bool _solo(SoloState s) => _car(s) && s.path == SoloPath.solo;

int harmonyOf(SoloState s) => s.mates.isEmpty
    ? 50
    : s.mates.fold(0, (t, p) => t + relationOf(s, keyOf(s, p.name))) ~/
        s.mates.length;

/// Ünlü ya da oyuncunun eklediği kişi: yüzü nedir?
int? faceOf(SoloState s, String? name) =>
    contactOf(name)?.portrait ??
    s.cast.where((p) => p.name == name).firstOrNull?.face;

String keyOf(SoloState s, String name) => s.cast.any((p) => p.name == name)
    ? 'k:$name'
    : contactOf(name) != null
        ? 'c:$name'
        : name == s.friend
            ? 'friend'
            : name == s.rival
                ? 'rival'
                : 'p:$name';

int relationOf(SoloState s, String key) => key == 'friend'
    ? s.bond
    : s.rel[key] ??
        const {
          'anne': 75,
          'rival': 15,
          'menajer': 40,
          'hayran': 50,
          'basin': 40,
          'antrenor': 35,
        }[key] ??
        35;

/// Debütten sonraki hayat. {mate} ve {mate2} olay anında gruptan seçilir.
/// Uzun aradan sonra yeniden çıkabilirler.
final List<SoloEvent> kCareerEvents = [
  ...kLifeEvents,
  ...kNewsEvents,
  ...kFoeStory,
  ...kCastCareer,
  ...kLoveEvents,
  ...kMoreEvents,
  ...kHouseEvents,
  SoloEvent(
      'grup_adi',
      'Adımız ne olsun?',
      'Menajer beyaz tahtaya bir çizgi çekti: "Bu akşam afiş basılıyor. İsim lazım."',
      (s) => false, const [
    _C('Işıltı', 'Herkes aynı anda "Bu!" dedi.', Fx(mood: 6),
        flag: 'ad:Işıltı'),
    _C('Pembe Alarm', 'Koridordaki güvenlik bile güldü. İsim tuttu.',
        Fx(charm: 2, mood: 4),
        flag: 'ad:Pembe Alarm'),
    _C(
        'Gece Yarısı',
        'Işıkları kapatıp fısıldayarak denediniz. Tüyleriniz diken diken oldu.',
        Fx(mood: 6),
        flag: 'ad:Gece Yarısı'),
  ]),
  // ── Grup içi ──
  const SoloEvent(
      'gec_kalan',
      'Boş ayna',
      '{mate} üçüncü kez provaya geç kaldı. Koreograf saatine, herkes sana bakıyor.',
      _grp, [
    _C(
        'Kapıda karşıla, nedenini sor',
        'Annesi hastaymış. Program ona göre değişti, kimse şikâyet etmedi.',
        Fx(lead: 6, rel: {'who': 12})),
    _C(
        'Herkesin önünde uyar',
        'Bir daha geç kalmadı. Ama öğle yemeğinde başka masaya oturdu.',
        Fx(lead: 8, rel: {'who': -12, 'all': 2})),
    _C('Karışma', 'Prova yarım saat geç başladı.', Fx(mood: -4)),
  ]),
  const SoloEvent(
      'kulis_kavgasi',
      'Kulis kapısı',
      '{mate} ile {mate2} bağırarak kavga ediyor. Sahneye altı dakika var.',
      _grp, [
    _C('Araya gir', 'İkisinin de elini tuttun. Sahneye el ele çıktınız.',
        Fx(lead: 10, rel: {'who': 7, 'who2': 7}),
        chance: .7,
        bad: 'İkisi birden sana döndü: "Sen karışma!"',
        badFx: Fx(mood: -10, rel: {'who': -7, 'who2': -7})),
    _C(
        '"{mate} haklı" de',
        '{mate} sana sarıldı. Diğeri şarkı boyunca yüzüne bakmadı.',
        Fx(rel: {'who': 14, 'who2': -14})),
    _C(
        'Menajeri çağır',
        'Menajer ikisini de susturdu, sana da "Ben neden sonradan duyuyorum?" dedi.',
        Fx(rel: {'who': -4, 'who2': -4, 'menajer': 8})),
  ]),
  SoloEvent(
      'grup_sohbeti',
      'Sensiz sohbet',
      'Yanlışlıkla ekranını gördün: Senin olmadığın bir grup sohbeti var ve adın geçiyor.',
      (s) => _grp(s) && harmonyOf(s) < 60, const [
    _C(
        'Sakin sakin sor',
        'Doğum günün için sürpriz planlıyorlarmış. Sen de şaşırmış gibi yaptın.',
        Fx(mood: 14, rel: {'all': 6}),
        chance: .55,
        bad: 'Senden şikâyet ediyorlarmış. Uzun ve dürüst bir gece oldu.',
        badFx: Fx(mood: -12, rel: {'all': 4})),
    _C(
        'Sen de yeni bir sohbet kur',
        'Artık üç sohbet var ve kimse kime ne yazdığını bilmiyor.',
        Fx(rel: {'all': -8})),
    _C('Görmemiş gibi yap', 'Uyuyamadın.', Fx(mood: -10, energy: -8)),
  ]),
  const SoloEvent('merkez_foto', 'Fotoğrafın ortası',
      'Yeni kapak fotoğrafında ortada sen varsın. {mate}: "Yine mi?"', _grp, [
    _C('Yerini ona ver', 'Fotoğrafçı "Bu daha güzel oldu" dedi.',
        Fx(rel: {'who': 14, 'all': 3}, fans: -200)),
    _C('"Karar fotoğrafçının"', 'Kapak çok beğenildi. {mate} paylaşmadı.',
        Fx(fans: 1500, charm: 3, rel: {'who': -12})),
    _C(
        'Herkes bir kare ortada olsun de',
        'Beş kapak basıldı, hayranlar beşini de aldı.',
        Fx(lead: 10, fans: 700, rel: {'all': 6})),
  ]),
  const SoloEvent(
      'kiyafet',
      'Tek ceket',
      'Stilist tek bir gümüş ceket getirdi. {mate} ile aynı anda uzandınız.',
      _grp, [
    _C('Taş kâğıt makas', 'Kaybettin ama kulis kahkahadan yıkıldı.',
        Fx(mood: 8, rel: {'who': 8})),
    _C('İlk sen giy', 'Ceket sana çok yakıştı. {mate} aynada sana bakmadı.',
        Fx(charm: 5, rel: {'who': -9})),
  ]),
  const SoloEvent(
      'yatak_odasi',
      'Gece fısıltısı',
      'Tur otelinde {mate} uyumuyor: "Ben bırakmayı düşünüyorum. Kimseye söyleme."',
      _grp, [
    _C(
        'Sabaha kadar dinle',
        '"Bir şarkı daha" dedi sabah. "Sonra yine konuşuruz."',
        Fx(energy: -14, rel: {'who': 20})),
    _C(
        'Gruba anlat, birlikte destek olun',
        'Destek oldular. Ama sırrını söylediğin için kırgın.',
        Fx(lead: 6, rel: {'who': -10, 'all': 6})),
  ]),
  SoloEvent(
      'mate_ayriliyor',
      'Boş askı',
      '{mate} valizini topladı. "Sizinle değil, bu hayatla sorunum var."',
      (s) =>
          _grp(s) &&
          s.turn > 20 &&
          s.mates.any((p) => relationOf(s, keyOf(s, p.name)) < 22),
      const [
        _C(
            'Kapıya kadar geçir',
            'Uzun uzun sarıldınız. Bir hafta sonra yeni üye geldi, gözleri kocaman.',
            Fx(mood: -12, rel: {'who': 25}),
            flag: 'uye_degisti'),
        _C(
            'Kalması için her şeyi söyle',
            'Kapıda durdu. "Tamam. Ama bir daha böyle olmasın."',
            Fx(rel: {'who': 30}, energy: -10),
            chance: .5,
            bad: 'Dinledi, teşekkür etti ve gitti. Yerine yeni bir üye alındı.',
            badFlag: 'uye_degisti',
            badFx: Fx(mood: -16, rel: {'who': 10})),
      ]),
  SoloEvent(
      'dagilma',
      'Son toplantı',
      'Kimse kimseye bakmıyor. Menajer dosyayı masaya koydu: "Böyle devam edemeyiz. Ya düzelir ya dağılır."',
      (s) => _grp(s) && harmonyOf(s) < 22,
      const [
        _C(
            'Özür dile ve herkesi konuştur',
            'Üç saat sürdü. Ağlayan oldu, gülen oldu. Masadan yine {group} olarak kalktınız.',
            Fx(lead: 12, energy: -20, rel: {'all': 22})),
        _C(
            '"Dağılalım" de',
            'İmzalar atıldı. Son fotoğrafta herkes başka yöne bakıyor.',
            Fx(mood: -15, fans: -1500),
            flag: 'dagildi'),
      ],
      urgent: true),
  const SoloEvent(
      'sakatlik',
      'Kayan zemin',
      '{mate} provada düştü. Konser iki gün sonra ve onun yeri tam ortada.',
      _grp, [
    _C(
        'Onun adımlarını da öğren',
        'İki kişilik dans ettin. Hayranlar fark etti ve adınızı birlikte bağırdı.',
        Fx(energy: -24, fans: 1800, skill: 2, rel: {'who': 14})),
    _C(
        'Ona sandalyeyle bir yer kur',
        'Sandalyede söyledi, salonun en çok alkışı ona geldi.',
        Fx(lead: 10, rel: {'who': 16, 'all': 3})),
    _C('Yerini sen al', 'Işık sana döndü. {mate} kulisten izledi.',
        Fx(fans: 1500, charm: 4, rel: {'who': -14})),
  ]),
  SoloEvent(
      'kapak_teklifi',
      'Dergi seni istiyor',
      'Büyük bir dergi kapağa yalnızca seni istiyor, grubu değil.',
      (s) => _grp(s) && s.fans > 8000, const [
    _C(
        'Kabul et',
        'Kapak iki günde tükendi. Kuliste kimse dergiden söz etmedi.',
        Fx(fans: 4000, money: 3000, charm: 4, rel: {'all': -8})),
    _C(
        '"Ya hepimiz ya hiçbirimiz"',
        'Dergi iki hafta düşündü, sonra beş kişilik stüdyo tuttu.',
        Fx(fans: 2500, lead: 10, rel: {'all': 10}),
        chance: .6,
        bad: 'Dergi başka bir gruba gitti. Ama kızlar bunu duydu.',
        badFx: Fx(rel: {'all': 12})),
  ]),
  const SoloEvent(
      'yeni_yil',
      'Çatıda kutlama',
      '{mate} elinde maytaplarla çatıya çıktı: "Bugün şirket yok, sadece biz varız."',
      _grp, [
    _C(
        'Telefonları topla, çık',
        'Tek bir fotoğraf yok ama kimse o geceyi unutmayacak.',
        Fx(mood: 16, rel: {'all': 8})),
    _C('Canlı yayın aç', 'Yüz bin kişi sizinle geri saydı.',
        Fx(fans: 2600, mood: 6, rel: {'all': 2, 'hayran': 6})),
  ]),
  const SoloEvent(
      'rol_calma',
      'Senin mısran',
      '{mate} canlı yayında senin bölümünü söyledi. Seyirci çok alkışladı.',
      _grp, [
    _C(
        'Kuliste konuş',
        '"Ses gitti sandım, boşluğu doldurdum." Kayda baktınız: Mikrofonun gerçekten kapanmış.',
        Fx(rel: {'who': 8}),
        chance: .6,
        bad: '"Daha iyi söyledim" dedi. Haksız da değildi.',
        badFx: Fx(mood: -8, rel: {'who': -8})),
    _C(
        'Bir sonraki şarkıda onun bölümünü söyle',
        'Salon bayıldı, menajer bayılmadı.',
        Fx(fans: 1400, rel: {'who': -14, 'menajer': -6})),
  ]),
  // ── Skandal ve basın ──
  const SoloEvent(
      'eski_mesaj',
      'On yıllık ekran görüntüsü',
      'Lisedeyken yazdığın kaba bir yorum gündem oldu. Adın listede ikinci sırada.',
      _car, [
    _C(
        'Kendi sözlerinle özür dile',
        'Kısa ve bahanesizdi. Çoğu kişi "O yaşta hepimiz..." diye yazdı.',
        Fx(image: 4, mood: -6, rel: {'hayran': 4})),
    _C('Şirketin metnini paylaş', 'Metin kusursuzdu ve kimse inanmadı.',
        Fx(image: -6, rel: {'menajer': 5})),
    _C(
        'Sessiz kal',
        'Üç gün sonra başka bir şey konuşuluyordu. Ama arama sonuçlarında kaldı.',
        Fx(image: -9)),
  ]),
  const SoloEvent('playback', 'Kapalı mikrofon',
      'Bir video dolaşıyor: Nakaratta ağzın kapalı ama sesin geliyor.', _car, [
    _C(
        'Canlı yayında müziksiz söyle',
        'Tek nefeste bitirdin. Video sahibi özür diledi.',
        Fx(image: 10, fans: 3500, charm: 4),
        chance: .65,
        bad: 'Heyecandan tiz notayı kaçırdın. Yeni bir video doğdu.',
        badFx: Fx(image: -10, mood: -12)),
    _C('Arka vokal kaydını açıkla',
        'Teknik açıklamayı kimse sonuna kadar okumadı.', Fx(image: -2)),
  ]),
  SoloEvent(
      'plagiat',
      'Tanıdık nakarat',
      'Bir yapımcı şarkınızın kendi melodisine benzediğini söylüyor. Yan yana koyunca... biraz benziyor.',
      (s) => _car(s) && s.songs.isNotEmpty, const [
    _C(
        'Yapımcıyla buluş, adını ekle',
        'Ortak bir şarkıyla bitti. Herkes kazandı.',
        Fx(money: -1500, image: 6, song: 6)),
    _C('Reddet', 'Dava açılmadı ama kelime adının yanına yapıştı.',
        Fx(image: -8, rel: {'basin': -6})),
  ]),
  const SoloEvent('takipci_eve', 'Kapıdaki yabancı',
      'Bir takipçi evini bulmuş. Kapıda üç saattir bekliyor.', _car, [
    _C('Güvenliği ara, adresi değiştir',
        'Şirket kapına kamera taktı. İyi uyudun.', Fx(money: -600, mood: 2)),
    _C(
        'Yayında sınırını anlat',
        '"Sizi seviyorum ama evim evim." Hayranlar bunu afiş yaptı.',
        Fx(image: 7, rel: {'hayran': 6}, mood: -4)),
  ]),
  const SoloEvent(
      'sizinti',
      'Sızan şarkı',
      'Yeni şarkınız yayınlanmadan internete düştü. Demo {mate} için açılan klasörden çıkmış.',
      _grp, [
    _C(
        'Onu savun',
        'Hesabı çalınmış. Gerçek ortaya çıkınca sana ilk sarılan o oldu.',
        Fx(rel: {'who': 18, 'all': 4})),
    _C('Kimin yaptığını sorgula', 'Sorgu bir gün sürdü, soğukluk bir ay.',
        Fx(rel: {'who': -14, 'all': -3, 'menajer': 6})),
    _C(
        'Sızıntıyı kampanyaya çevir',
        '"Madem duydunuz, birlikte söyleyelim." Fikir çok tuttu.',
        Fx(fans: 3000, lead: 6)),
  ]),
  const SoloEvent('soylesi', 'Tuzak soru',
      'Canlı söyleşide sunucu eğildi: "Grupta en tembel kim?"', _grp, [
    _C('"Sabahları hepimiz!"', 'Stüdyo güldü. Kesit iki milyon izlendi.',
        Fx(image: 5, fans: 1200, rel: {'all': 4, 'basin': 5})),
    _C('Şakayla {mate} adını ver', 'Şaka stüdyoda kaldı, başlıklarda kalmadı.',
        Fx(fans: 2200, rel: {'who': -16, 'basin': 8})),
    _C('Soruyu geç', 'Sunucu suratını astı.', Fx(rel: {'basin': -8})),
  ]),
  const SoloEvent(
      'iptal_konser',
      'Kapalı kapılar',
      'Konserden iki saat önce salon izni iptal edildi. Dışarıda dört bin kişi bekliyor.',
      _car, [
    _C(
        'Dışarı çık, mikrofonsuz söyle',
        'Dört bin kişi seninle söyledi. O gece efsane oldu.',
        Fx(fans: 6000, image: 10, energy: -20, rel: {'hayran': 12})),
    _C(
        'Bilet iadesini hızlandır',
        'Kimsenin parası içeride kalmadı. Herkes yeni tarihi bekliyor.',
        Fx(money: -1200, image: 6)),
  ]),
  SoloEvent(
      'yanlis_kelime',
      'Yanlış şehir',
      'Sahnede "Merhaba İzmir!" dedin. Burası Ankara.',
      (s) => _car(s) && s.turn > 6, const [
    _C(
        'Aynı şakayı bütün gece sürdür',
        'Seyirci sana "İzmirli" demeye başladı. Tişörtü bile çıktı.',
        Fx(fans: 1600, charm: 4, image: 3)),
    _C('Özür dile, onlara bir şarkı ithaf et',
        'Salon ışıkları açtı. Affedildin.', Fx(image: 4, rel: {'hayran': 5})),
  ]),
  // ── İş, para, hayat ──
  const SoloEvent('diyet_markasi', 'Parlak teklif',
      'Bir "mucize zayıflama çayı" markası büyük para öneriyor.', _car, [
    _C(
        'Reddet ve nedenini anlat',
        '"Kimse bir çayla mutlu olmaz." Genç hayranların anneleri de seni takip etti.',
        Fx(image: 10, fans: 1500)),
    _C('Kabul et', 'Para güzel. Yorumlar değil.',
        Fx(money: 9000, image: -16, rel: {'hayran': -10})),
  ]),
  const SoloEvent(
      'anne_ziyaret',
      'Kapıda annen',
      'Annen elinde iki kavanozla geldi. "Televizyonda zayıf görünüyorsun."',
      _car, [
    _C(
        'Programı iptal et, onunla kal',
        'Kanepede uyuyakaldınız. Haftalardır ilk kez dinlendin.',
        Fx(mood: 18, energy: 20, rel: {'anne': 14, 'menajer': -5})),
    _C('Provaya götür', 'Annen en öne oturdu ve herkesten çok alkışladı.',
        Fx(mood: 12, rel: {'anne': 10, 'all': 4})),
  ]),
  SoloEvent(
      'anne_hasta',
      'Gece araması',
      'Annen hastaneye kaldırılmış. Yarın sabah büyük bir program var.',
      (s) => _car(s) && s.turn > 12, const [
    _C(
        'Hemen git',
        'Elini tuttun. Küçük bir şeymiş. Programda yerin boş kaldı, kimse kızmadı.',
        Fx(energy: -10, rel: {'anne': 22, 'menajer': -6}, image: 3)),
    _C(
        'Programdan sonra git',
        'Gülümseyerek söyledin. Kapanan kamerayla birlikte koştun.',
        Fx(fans: 1800, mood: -18, rel: {'anne': -12, 'menajer': 8})),
  ]),
  const SoloEvent('eski_arkadas', 'Kafede bir masa',
      '{friend} mesaj attı: "Artık yalnızca televizyonda görüşüyoruz."', _car, [
    _C(
        'Bu akşam buluş',
        'Eski sandalyede oturdunuz. Hiçbir şey değişmemiş gibiydi.',
        Fx(mood: 14, bond: 18, energy: -6)),
    _C('Konsere davet et', 'Kulis kartı boynunda, gözleri parlıyordu.',
        Fx(bond: 10, mood: 6)),
    _C('"Çok yoğunum" yaz', 'Mesaj görüldü. Cevap gelmedi.',
        Fx(bond: -16, mood: -4)),
  ]),
  const SoloEvent(
      'rival_roportaj',
      '{rival} konuştu',
      '{rival} bir röportajda "Onun yerini hak eden başkaları vardı" demiş.',
      _car, [
    _C(
        'Sahnede cevap ver',
        'O gece hayatının performansıydı. Başlıklar seni yazdı.',
        Fx(fans: 2200, skill: 2, rel: {'rival': -8})),
    _C(
        'Onu ara',
        'Uzun bir sessizlik, sonra kısa bir gülüş: "Yine de iyiydin."',
        Fx(mood: 6, rel: {'rival': 20})),
    _C(
        'Gönderme dolu bir paylaşım yap',
        'İki hayran kitlesi bir hafta savaştı.',
        Fx(fans: 3200, image: -7, rel: {'rival': -14})),
  ]),
  SoloEvent(
      'rival_duet',
      'Beklenmedik düet',
      '{rival} aradı: "İkimizin kavga ettiğini sanıyorlar. Birlikte şarkı yapalım mı?"',
      (s) => _car(s) && relationOf(s, 'rival') >= 45, const [
    _C(
        'Kabul et',
        'Şarkı bir gecede herkesin dilindeydi. En çok da ikiniz şaşırdınız.',
        Fx(fans: 7000, money: 3000, mood: 10, energy: -14, rel: {'rival': 15})),
    _C('"Bir gün" de', '"O gün gelince ara" dedi. Gülüyordu.',
        Fx(rel: {'rival': 2})),
  ]),
  SoloEvent(
      'tukenmislik',
      'Sessiz sabah',
      'Alarm çaldı ve kalkamadın. Bedenin değil, sen yoruldun.',
      (s) => _car(s) && (s.energy < 30 || s.mood < 30),
      const [
        _C(
            'Ara ver ve bunu açıkla',
            '"Dinleniyorum, döneceğim." Yüz binlerce kalp geldi.',
            Fx(
                energy: 45,
                mood: 30,
                image: 5,
                fans: -600,
                rel: {'menajer': -4})),
        _C(
            'Kahve iç, sahneye çık',
            'Kimse fark etmedi. Aynadaki sen fark etti.',
            Fx(energy: 10, mood: -14, fans: 800)),
      ],
      urgent: true),
  SoloEvent(
      'dizi',
      'Senaryo kapında',
      'Bir gençlik dizisi seni konuk oyuncu olarak istiyor. Repliğin: "Kapı açıktı."',
      (s) => _car(s) && s.fans > 15000, const [
    _C('Oyna', '"Kapı açıktı" haftanın repliği oldu.',
        Fx(fans: 4500, money: 4000, energy: -20, charm: 5)),
    _C('Şarkını diziye ver', 'Final sahnesinde senin sesin çaldı.',
        Fx(fans: 3000, song: 6)),
  ]),
  SoloEvent(
      'yurt_disi',
      'Uzak bir davet',
      'Avrupa\'da küçük ama önemli bir festival. Uçak sabah dörtte.',
      (s) => _car(s) && s.fans > 25000, const [
    _C('Git', 'Ön sıra Türkçe söylüyordu. Hiçbiri Türk değildi.',
        Fx(fans: 8000, energy: -30, mood: 14, money: 2500)),
    _C('Bu kez kal', 'Bütün hafta sonu uyudun.', Fx(energy: 25)),
  ]),
  const SoloEvent(
      'genc_hayran',
      'Defter',
      'Küçük bir kız sana defterini uzattı. Her sayfada senin bir sözün yazılı.',
      _car, [
    _C('Boş sayfaya bir şarkı sözü yaz', 'O sözden bir nakarat doğdu.',
        Fx(mood: 16, song: 8, rel: {'hayran': 6})),
    _C('Onu provaya davet et', 'Bir gün "Beni o gün seçti" diye anlatacak.',
        Fx(mood: 12, image: 6)),
  ]),
  const SoloEvent(
      'menajer_baski',
      'Dolu takvim',
      'Menajer takvimi çevirdi: On dört gün, on dokuz iş. "Yıldızlar böyle doğar."',
      _car, [
    _C(
        'Hepsini yap',
        'Hepsini yaptın. Hangisinin hangisi olduğunu hatırlamıyorsun.',
        Fx(
            money: 5000,
            fans: 2500,
            energy: -35,
            mood: -10,
            rel: {'menajer': 10})),
    _C('Yarısını sil', 'Kaşını kaldırdı ama kalemi sana uzattı.',
        Fx(energy: 5, lead: 4, rel: {'menajer': -6})),
  ]),
  // ── Yol ayrımları ──
  SoloEvent(
      'solo_teklif',
      'Kapalı zarf',
      'Zarfta tek kişilik bir sözleşme var. Menajer fısıldadı: "Kızlar henüz bilmiyor."',
      (s) =>
          _car(s) && s.path == SoloPath.grup && s.turn >= 16 && s.fans > 20000,
      const [
        _C(
            'Önce gruba anlat, ikisini birlikte yürüt',
            'Biri sarıldı, biri sustu. Ama hepsi ilk solo konserine geldi.',
            Fx(energy: -10, fans: 3000, rel: {'all': -5}),
            flag: 'ikisi'),
        _C(
            'Gruptan ayrıl, solo ol',
            'Son provada kimse müziği kapatmak istemedi.',
            Fx(money: 15000, fans: 4000, mood: -8, rel: {'all': -22}),
            flag: 'solo'),
        _C(
            'Zarfı geri ver',
            '"Ben beş kişilik şarkı söylüyorum." Bu cümle duyuldu.',
            Fx(image: 6, rel: {'all': 14, 'menajer': -6})),
      ]),
  SoloEvent(
      'kadro_disi',
      'Kısa toplantı',
      'Yönetim konuşmayı uzatmadı: "İmajın gruba zarar veriyor. Yollarımızı ayırıyoruz."',
      (s) => _grp(s) && s.image < 12,
      const [
        _C(
            'Kendi yolunu çiz',
            'Kapıdan çıktın ve telefonunu açtın. İlk mesaj eski bir arkadaştandı.',
            Fx(mood: -18, image: 14),
            flag: 'solo'),
        _C(
            'Son bir şans iste',
            '"Üç ay" dediler. Kapıyı kapatırken elin titriyordu.',
            Fx(mood: -12, image: 14, rel: {'menajer': 6})),
      ],
      urgent: true),
  SoloEvent(
      'geri_don',
      'Eski numaralar',
      '{mate} aradı. Arkadan diğerlerinin sesi geliyor: "Dördümüz eksik duyuluyoruz. Dön."',
      (s) =>
          _solo(s) &&
          s.mates.isNotEmpty &&
          (s.turn - (s.last['yol'] ?? 0)) >= 14,
      const [
        _C('Geri dön', 'Provaya girdiğinde yerin boştu. Bantla işaretlemişler.',
            Fx(mood: 20, fans: 6000, rel: {'all': 25}),
            flag: 'don'),
        _C(
            'Dön ama soloyu da bırakma',
            '"Biliyorduk" dediler. Takvimi birlikte yaptınız.',
            Fx(mood: 14, fans: 5000, energy: -10, rel: {'all': 14}),
            flag: 'ikisi'),
        _C(
            'Bir şarkılığına konuk ol',
            'Bir gecelik birleşme, yılın en çok izlenen sahnesi oldu.',
            Fx(fans: 4500, rel: {'all': 10})),
      ]),
  const SoloEvent(
      'solo_yalniz',
      'Tek kişilik kulis',
      'Kuliste tek sandalye, tek ayna, tek kahve var. Alkış aynı ama sessizlik daha uzun.',
      _solo, [
    _C('Dansçılarını yemeğe götür', 'Artık kuliste on iki sandalye var.',
        Fx(mood: 16, lead: 6, money: -500)),
    _C(
        'Bunu şarkıya dönüştür',
        '"Tek Sandalye" konserlerin kapanış şarkısı oldu.',
        Fx(song: 14, mood: 4)),
  ]),
  SoloEvent(
      'solo_yapimci',
      'Büyük isim',
      'Ünlü bir yapımcı şarkını istiyor ama bütün sözleri değiştirmek şartıyla.',
      (s) => _solo(s) && s.turn > 20, const [
    _C(
        'Kendi sözünde diren',
        'Yapımcı düşündü: "Peki. Ama davulu ben seçerim."',
        Fx(song: 10, image: 4),
        chance: .6,
        bad: 'Kapı kapandı. Şarkı senin kaldı.',
        badFx: Fx(song: 8, mood: -4)),
    _C('Kabul et', 'Şarkı her yerde çalıyor. Sözleri sana ait değil.',
        Fx(money: 8000, fans: 5000, mood: -10)),
  ]),
];

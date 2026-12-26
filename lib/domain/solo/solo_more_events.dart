import 'solo_events.dart';
import 'solo_state.dart';

typedef _C = SoloChoice;
bool _car(SoloState s) => s.phase == SoloPhase.kariyer;
bool _grp(SoloState s) => _car(s) && s.path != SoloPath.solo;
bool _club(SoloState s) => _car(s) && s.club != null;
bool _wed(SoloState s) => _car(s) && s.love == 4;

/// Gardırop, okul, aile ve hayran kulübü olayları.
final List<SoloEvent> kMoreEvents = [
  SoloEvent(
      'stil_sac',
      'Sormadan mı?',
      'Menajer fotoğrafı masaya koydu: "Bu saç dünkü saç değil. Afişler basıldı, hepsinde eski hâlin var."',
      (s) => _grp(s) && s.flags.contains('sac_haber'),
      const [
        _C(
            '"Saç benim saçım"',
            'Afişlerin üstüne kalemle yeni saçını çizdin. O afişler şimdi koleksiyon parçası.',
            Fx(fans: 900, rel: {'menajer': -8, 'hayran': 5}),
            flag: 'sac_tamam'),
        _C(
            '"Haklısın, sormalıydım"',
            'Yeni çekim ayarlandı. Fotoğrafçı da yeni saçını sevdi.',
            Fx(energy: -8, rel: {'menajer': 6}),
            flag: 'sac_tamam'),
      ],
      urgent: true),
  SoloEvent(
      'stil_ayni',
      'Aynı kıyafet',
      'Kırmızı halıda {rival} ile burun buruna geldin. Üstünüzde aynı kıyafet var.',
      (s) => _car(s) && s.turn > 10, const [
    _C(
        'Kol kola poz verin',
        'Fotoğrafın adı: "İkizler." İkiniz de nefret ettiniz, ikiniz de sakladınız.',
        Fx(fans: 1800, image: 3, rel: {'rival': 9})),
    _C(
        'Ceketini ters giy',
        'Astarı daha güzelmiş. Ertesi gün herkes ceketini ters giydi.',
        Fx(fans: 2200, charm: 2)),
    _C(
        'Arabaya dön, değiştir',
        'Yirmi dakika geç girdin. Kimse kıyafeti fark etmedi.',
        Fx(mood: -5, energy: -4)),
  ]),
  SoloEvent(
      'stil_teklif',
      'Adın etikette',
      'Genç bir terzi, elinde bir iğne kutusu: "Bütün sahne kıyafetlerinizi ben dikmek istiyorum. Adım yok daha."',
      (s) => _car(s) && s.turn > 8, const [
    _C('Şans ver', 'İlk dikişi eğriydi. İkincisi gece haberlerine çıktı.',
        Fx(money: -900, image: 5, charm: 2, mood: 6)),
    _C(
        'Eskizlerini paylaş',
        'Bir haftada kırk sipariş aldı. İlk parayla sana bir atkı ördü.',
        Fx(image: 4, mood: 8)),
  ]),
  SoloEvent(
      'aile_okul',
      'Yarım kalan sıra',
      'Üniversiteden bir zarf: "Kayıt donduralı çok oldu. Dönmek ister misiniz?"',
      (s) => _car(s) && s.turn >= 3 && !s.flags.contains('okul_bitti'), const [
    _C(
        'Kaydol, ikisini birden yürüt',
        'Kimlik kartındaki fotoğrafı kendin bile tanımadın.',
        Fx(mood: 6, rel: {'anne': 8}),
        flag: 'okul'),
    _C('"Benim okulum sahne"', 'Zarfı çekmeceye koydun. Atmadın.',
        Fx(mood: 2, skill: 2)),
  ]),
  SoloEvent(
      'aile_hoca',
      'En arka sıra',
      'Amfiye girdiğin an yüz telefon havaya kalktı. Hoca tahtaya döndü: "Derse yıldız geldi, konu yıldızlar değil."',
      (s) => _car(s) && s.flags.contains('okul'), const [
    _C('Telefonları toplat', 'Sen de kendininkini koydun. En iyi ders oydu.',
        Fx(image: 5, mood: 6)),
    _C('Teneffüste imza ver', 'Teneffüs derse karıştı. Hoca da sıraya girdi.',
        Fx(fans: 1200, energy: -5)),
  ]),
  SoloEvent(
      'aile_gizli',
      'Yüzüğün izi',
      'Bir fotoğrafçı parmağındaki yüzük izini büyütmüş. Başlık: "Kiminle, ne zaman?"',
      (s) => _wed(s) && s.flags.contains('gizli_evli'),
      const [
        _C(
            'Nikâh fotoğrafını kendin paylaş',
            '{partner} ile iki kişilik bir fotoğraf. Yorumlar kapandı, çünkü sunucu çöktü.',
            Fx(fans: 5000, image: 6, mood: 8, rel: {'sevgili': 10}),
            flag: 'gizli_bitti'),
        _C(
            '"Bileklik izi"',
            'Kimse inanmadı. {partner} o akşam sana bir bileklik aldı.',
            Fx(image: -4, rel: {'sevgili': 6})),
      ],
      sudden: true),
  const SoloEvent(
      'aile_sofra',
      'Takvimdeki boşluk',
      '{partner} buzdolabına bir takvim asmış. Birlikte yemek yediğiniz günlere yıldız koymuş. Üç yıldız var.',
      _wed, [
    _C(
        'Bu ay on yıldız',
        'İki provaya geç kaldın. On birinci yıldızı {partner} kendisi çizdi.',
        Fx(energy: -6, mood: 10, rel: {'sevgili': 22, 'menajer': -3})),
    _C(
        'Onu turneye çağır',
        'Kuliste iki sandalye, bir tencere. Yıldızı takvime telefonla çizdiniz.',
        Fx(money: -800, mood: 9, rel: {'sevgili': 18})),
    _C(
        '"Sezon bitince"',
        '{partner} takvimi indirdi. Yerinde açık renk bir kare kaldı.',
        Fx(mood: -6, rel: {'sevgili': -20})),
  ]),
  const SoloEvent('aile_isim', 'Hangi soyadı?',
      'Yeni afiş için soruyorlar: "Evlendiniz. Adınızı nasıl yazalım?"', _wed, [
    _C(
        '"Doğduğum gibi"',
        'Afişte adın aynı kaldı. {partner} en öne geçip fotoğrafını çekti.',
        Fx(image: 4, mood: 5, rel: {'sevgili': 4})),
    _C('"İkisini de yazın"', 'Afişe sığmadı, iki afiş bastılar.',
        Fx(fans: 1200, rel: {'sevgili': 10})),
  ]),
  const SoloEvent(
      'kulup_reklam',
      'Otobüsteki yüzün',
      '{club} para toplayıp bir belediye otobüsünü baştan başa seninle kaplatmış. Durağın önünden geçti.',
      _club, [
    _C('O otobüse bin', 'Şoför önce sana, sonra otobüse baktı. Bilet almadı.',
        Fx(fans: 2500, mood: 14, rel: {'hayran': 8})),
    _C(
        'Paralarını bir okula yönlendir',
        'Gelecek yıl otobüs yok, bir müzik odası var. Kapısında {club} yazıyor.',
        Fx(image: 9, mood: 8, rel: {'hayran': 6})),
  ]),
  const SoloEvent(
      'kulup_kavga',
      'Renk savaşı',
      '{club} ile {rival} hayranları birbirine girdi. Konu: hangi rengin önce kimde olduğu. İki gündür uyumuyorlar.',
      _club, [
    _C(
        '{rival} ile ortak yayın aç',
        'İkiniz de öteki rengi giydiniz. Tartışacak bir şey kalmadı.',
        Fx(image: 7, rel: {'rival': 10, 'hayran': 4})),
    _C(
        '"Renk hepimizin" yaz',
        'Yarısı sakinleşti. Öteki yarısı "hepimiz"i tartışıyor.',
        Fx(image: 3, rel: {'hayran': 2})),
    _C('Kendi rengini savun', 'Kulübün ayağa kalktı. Karşı taraf da.',
        Fx(fans: 2500, image: -6, rel: {'hayran': 6, 'rival': -10})),
  ]),
  const SoloEvent(
      'kulup_dogum',
      'Bin turna',
      '{club} bin tane kâğıt turna katlamış. Her birinin içinde bir cümle var. Çuvalı kapıcı taşıyamıyor.',
      _club, [
    _C(
        'Hepsini aç',
        'Dört gece sürdü. 612 numarada "Bugün vazgeçmedim" yazıyordu.',
        Fx(energy: -10, mood: 18, song: 14, rel: {'hayran': 8})),
    _C(
        'Sahnenin tavanına as',
        'Nakaratta turnalar indi. Salon kendi cümlelerinin altında kaldı.',
        Fx(fans: 2800, mood: 10, rel: {'hayran': 10})),
  ]),
  const SoloEvent(
      'kulup_baskan',
      'Kulübün başkanı',
      '{club} başkanı bilet parasıyla kendine telefon almış. Üyeler sana yazıyor: "Ne yapalım?"',
      _club, [
    _C(
        'Parayı sen öde, başkanı değiştir',
        'Yeni başkan on altı sayfalık bir gelir tablosu gönderdi.',
        Fx(money: -2000, image: 6, rel: {'hayran': 10})),
    _C(
        'Herkesin önünde hesap sor',
        'Özür diledi, telefonu sattı. Kulüpte bir sessizlik kaldı.',
        Fx(lead: 5, image: 2, rel: {'hayran': -3})),
  ]),
  SoloEvent(
      'kulup_ilk',
      'Bir numaralı üye',
      '{club} üye listesinin ilk satırı: seni daha elli takipçin varken bulan kişi. Bugün üniversiteye gidiyor, vedaya gelmiş.',
      (s) => _club(s) && s.turn > 40, const [
    _C(
        'Kulis kartını ona ver',
        '"Sonsuza kadar" yazdın. Tarih kısmını boş bıraktın.',
        Fx(mood: 14, rel: {'hayran': 8})),
    _C(
        'Birlikte ilk videonu izleyin',
        '"Sesin çok titriyormuş" dedi. "Ondan sevmiştim."',
        Fx(mood: 12, song: 10, rel: {'hayran': 5})),
  ]),
  SoloEvent(
      'klip_yorum',
      'Otuz yedinci saniye',
      'Klibindeki bir ayrıntı internetin yarısını uykusuz bıraktı: otuz yedinci saniyede arkada kim var?',
      (s) => _car(s) && s.clips.isNotEmpty, const [
    _C('Gizemi büyüt', '"Hangi kişi?" yazdın. Üç ayrı belgesel çekiliyor.',
        Fx(fans: 3000, charm: 1)),
    _C(
        '"Işıkçı Kemal"',
        'Kemal bir gecede on bin takipçi aldı. Annesi seni aradı.',
        Fx(image: 5, mood: 8, rel: {'hayran': 4})),
  ]),
];

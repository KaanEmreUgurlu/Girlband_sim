import 'solo_career_events.dart';
import 'solo_events.dart';
import 'solo_state.dart';

typedef _C = SoloChoice;

bool _car(SoloState s) => s.phase == SoloPhase.kariyer;
bool _grp(SoloState s) => _car(s) && s.path != SoloPath.solo;
bool _love(SoloState s) => _car(s) && s.love >= 2;
bool _star(SoloState s) =>
    _car(s) && s.circle.where((n) => n != s.partner).isNotEmpty;
bool _gone(SoloState s) => _car(s) && s.flags.contains('anne_yok');
bool _sparked(SoloState s) =>
    _grp(s) && s.last.containsKey('kivilcim') && _since(s, 'kivilcim') <= 2;
int _since(SoloState s, String k) => s.turn - (s.last[k] ?? s.turn);
int _heart(SoloState s) =>
    s.love == 0 ? 0 : relationOf(s, keyOf(s, s.partner!));

/// Aşk, çevre, kayıp, ani haberler ve grup içi kavgalar.
/// {partner} sevgilin, {star} çevrendeki bir ünlü.
final List<SoloEvent> kLifeEvents = [
  // ── Kayıp ──
  SoloEvent(
      'anne_kayip',
      'Gece 03.12',
      'Telefon sessizdeydi. On bir cevapsız arama, hepsi memleketten. Annen uykusunda gitmiş.',
      (s) => false,
      const [
        _C(
            'Her şeyi bırak, eve git',
            'Ev kalabalıktı ama sessizdi. Mutfakta senin için ayrılmış bir kavanoz duruyordu.',
            Fx(mood: -40, energy: -30, image: 4, rel: {'all': 6}),
            flag: 'anne_yok'),
        _C(
            'Bu geceki sahnede ona söyle',
            'Son notada sesin kırıldı ve kimse alkışlamadı. Herkes ayağa kalktı.',
            Fx(mood: -45, fans: 3500, energy: -35, rel: {'hayran': 10}),
            flag: 'anne_yok'),
        _C(
            'Telefonu kapat, kimseyle konuşma',
            'Üç gün perdeleri açmadın. Kapının önünde biriken çiçekleri dördüncü gün gördün.',
            Fx(mood: -50, energy: -10, rel: {'all': -4, 'menajer': -4}),
            flag: 'anne_yok'),
      ],
      sudden: true),
  SoloEvent(
      'yas_kapi',
      'Kapının önü',
      '{mate} elinde bir tencereyle kapında: "Konuşmak zorunda değiliz. Sadece oturayım mı?"',
      (s) => _gone(s) && _grp(s) && _since(s, 'yas') <= 8,
      const [
        _C('İçeri al', 'Hiç konuşmadınız. Çorba güzeldi.',
            Fx(mood: 16, rel: {'who': 18})),
        _C(
            '"Yalnız kalmam lazım"',
            'Tencereyi kapıda bıraktı. Üstünde küçük bir not vardı.',
            Fx(mood: 4, rel: {'who': 3})),
      ],
      urgent: true),
  SoloEvent(
      'yas_ses',
      'On dört saniye',
      'Eski telefonunda annenden kalma bir sesli mesaj buldun: "Kuzum, müsait olunca ara."',
      (s) => _gone(s) && _since(s, 'yas') >= 4, const [
    _C('Dinle', 'On dört saniye. Sonra bir daha.', Fx(mood: 8, song: 10)),
    _C('Şimdi değil, sakla', 'Orada olduğunu bilmek yetti.', Fx(mood: 6)),
  ]),
  SoloEvent(
      'yas_tarif',
      'Kavanoz',
      'Taşınırken annenin son kavanozu çıktı. Üstünde el yazısı: "Kışa."',
      (s) => _gone(s) && _since(s, 'yas') >= 14, const [
    _C(
        'Dostlarını çağır, birlikte açın',
        'Herkes annesinden bir hikâye anlattı. Kavanoz boşaldı, ev doldu.',
        Fx(mood: 20, bond: 10, rel: {'all': 8})),
    _C('Rafa kaldır', 'Raf artık ödül rafından daha değerli.', Fx(mood: 10)),
  ]),
  // ── Sızıntı ──
  SoloEvent(
      'kayit_sizinti',
      'Yarım kayıt',
      '"{demo}" internette. Mikrofonun başında güldüğün yer bile duruyor. Albüm daha çıkmadı.',
      (s) => false,
      const [
        _C(
            'Bugün yayınla',
            'Gece yarısı düğmeye bastınız. Sızıntı bir anda çıkış oldu.',
            Fx(fans: 1200, energy: -8),
            flag: 'sizinti_yayin'),
        _C(
            '"Beğendiniz mi?" yaz',
            'Yorumlar güldü. Sürpriz gitti ama merak kaldı.',
            Fx(fans: 700, mood: 4, rel: {'hayran': 5}),
            flag: 'sizinti'),
        _C(
            'Kimin sızdırdığını bul (3.000₺)',
            'Eski bir stüdyo çalışanıymış. Kayıt birkaç saatte silindi.',
            Fx(money: -3000, image: 3),
            chance: .6,
            bad: 'Kimse bulunamadı. Kopyalar kopyaları doğurdu.',
            badFx: Fx(money: -3000, mood: -8),
            badFlag: 'sizinti'),
      ],
      sudden: true),
  // ── Grupça linç ──
  const SoloEvent(
      'linc_playback',
      'Arka ses',
      'Konserden bir video yayıldı: {mate} mikrofonu indiriyor, ses devam ediyor. "{group} playback" gündemde bir numara.',
      _sparked,
      [
        _C(
            'Canlı yayında, enstrümansız söyleyin',
            'Beşiniz, tek telefon, sıfır müzik. Son nota bitince yorumlar sustu.',
            Fx(energy: -14, fans: 2200, image: 8, rel: {'all': 8, 'hayran': 6}),
            chance: .65,
            bad: 'Bağlantı koptu, sesler çatladı. Video ikiye katlandı.',
            badFx: Fx(energy: -14, image: -9, mood: -8),
            badFlag: 'linc'),
        _C(
            '"Arka ses herkeste var" deyin',
            'Doğruydu ama kimse doğruyu istemiyordu.',
            Fx(image: -4, rel: {'all': 2}),
            flag: 'linc'),
        _C(
            '"O kısım {mate} yüzündendi"',
            'Oklar ona döndü. O da bütün gece sana bakmadı.',
            Fx(image: 3, mood: -6, rel: {'who': -26, 'all': -10})),
      ],
      urgent: true),
  const SoloEvent(
      'linc_gec',
      'Bir saat kırk dakika',
      '{group} sahneye bir saat kırk dakika geç çıktı. Son otobüsü kaçıran hayranlar kaldırımda fotoğraf çekti.',
      _sparked,
      [
        _C(
            'Kaldırıma çıkıp özür dileyin',
            'Battaniye ve çay dağıttınız. Kaldırım küçük bir konsere dönüştü.',
            Fx(energy: -12, image: 7, rel: {'hayran': 10, 'all': 5})),
        _C(
            'Menajer açıklasın',
            'Açıklama "teknik nedenler" diye başladı ve orada bitti.',
            Fx(image: -5, rel: {'menajer': -4}),
            flag: 'linc'),
        _C(
            'Taksi paralarını siz ödeyin (4.000₺)',
            'Fişler çerçevelendi. Biri "en pahalı imza" yazdı.',
            Fx(money: -4000, image: 9, fans: 900, rel: {'hayran': 8})),
      ],
      urgent: true),
  const SoloEvent(
      'linc_yuh',
      'Yuh',
      'Festivalde sıra {group} grubundaydı ama kalabalık başkasını bekliyordu. İlk şişe sahnenin kenarına düştü, sonra yuhalama başladı.',
      _sparked,
      [
        _C(
            'Müziği durdur, kalabalıkla konuş',
            '"Bir şarkı verin, sonra yine yuhlarsınız." Yuhlamadılar.',
            Fx(charm: 4, fans: 3000, image: 5, rel: {'all': 10}),
            chance: .55,
            bad: 'Mikrofon ıslık seslerine yenildi. {mate} ağlayarak indi.',
            badFx: Fx(mood: -18, image: -5, rel: {'who': 5}),
            badFlag: 'linc'),
        _C(
            'El ele tutuşup bitirin',
            'Kimse duymadı ama beşiniz de bütün sözleri söylediniz.',
            Fx(mood: -8, rel: {'all': 14})),
        _C('Sahneyi terk edin', 'Arkanızdan alkış geldi, iyi anlamda değil.',
            Fx(mood: -6, image: -8, rel: {'menajer': -8}),
            flag: 'linc'),
      ],
      urgent: true),
  SoloEvent(
      'linc_soz',
      'Kesilmiş on saniye',
      '{mate} bir röportajda "Bazı hayranlar biraz fazla" dedi. Videonun yalnızca o on saniyesi dolaşıyor ve hedef bütün {group}.',
      (s) => _grp(s) && s.turn >= 8,
      const [
        _C(
            'Tamamını yayınlayın',
            'Cümlenin devamı "...fazla iyi kalpli"ymiş. Özür dileyenler oldu.',
            Fx(image: 6, rel: {'who': 14, 'hayran': 4}),
            chance: .7,
            bad: 'Kimse üç dakikalık videoyu izlemedi.',
            badFx: Fx(image: -5),
            badFlag: 'linc'),
        _C(
            'Hep birlikte özür dileyin',
            'Haksız yere özür dilemek de bir sahne becerisiymiş.',
            Fx(mood: -8, image: 3, rel: {'who': -4})),
        _C(
            'Sessizce bekle',
            'Dört gün sürdü. {mate} telefonunu buzdolabına koydu.',
            Fx(rel: {'who': -8}),
            flag: 'linc'),
      ],
      sudden: true),
  SoloEvent(
      'linc_dans',
      'Yan yana iki video',
      'Biri yeni koreografinizle küçük bir dans okulunun videosunu yan yana koymuş. Adımlar aynı. {group} "hırsız" diye anılıyor.',
      (s) => _grp(s) && s.songs.isNotEmpty,
      const [
        _C(
            'Okulu bulup sahneye çağırın',
            'On iki çocuk sizinle dans etti. En öndeki hiç hata yapmadı.',
            Fx(
                fans: 2500,
                image: 10,
                energy: -10,
                rel: {'all': 4, 'menajer': -3})),
        _C(
            '"Tesadüf" deyin',
            'Koreograf istifa edince tesadüf olmadığı anlaşıldı.',
            Fx(image: -7),
            flag: 'linc'),
        _C(
            'Dansı bir gecede değiştirin',
            'Sabah altıda bitti. Yenisi daha iyiydi ama ayaklarınız aynı fikirde değildi.',
            Fx(energy: -26, image: 4, rel: {'all': -3, 'hayran': 4})),
      ],
      sudden: true),
  SoloEvent(
      'linc_kulis',
      'Kulis kamerası',
      'Sızan bir görüntüde {group} yanından geçen bir çalışan düşüyor ve kimse dönüp bakmıyor. Müzik sesi yüzünden duymamıştınız.',
      (s) => _grp(s) && s.fans >= 15000,
      const [
        _C(
            'Çalışanı arayın, sonra konuşun',
            'Adı Hatice Hanım. "Ben bile duymadım" dedi ve sizi savundu.',
            Fx(image: 9, mood: 4, rel: {'basin': 6})),
        _C('"Duymadık" yazın', 'Tek kelime, on bin alıntı.', Fx(image: -5),
            flag: 'linc'),
        _C(
            'En öndeki {mate} açıklasın',
            'Açıkladı. Sesi titredi ve bir daha en önde yürümedi.',
            Fx(image: 2, rel: {'who': -18, 'all': -5})),
      ],
      sudden: true),
  // ── Aşk ──
  SoloEvent(
      'ask_teklif',
      'Beklenen soru',
      '{partner} yürürken durdu: "Ben bunun adını koymak istiyorum. Sevgili olalım mı?"',
      (s) => _car(s) && s.love == 1 && _heart(s) >= 58,
      const [
        _C('"Evet"', 'Yağmur başladı, ikiniz de fark etmediniz.',
            Fx(mood: 24, rel: {'sevgili': 14}),
            flag: 'sevgili'),
        _C('"Biraz zamana ihtiyacım var"', 'Gülümsedi ama adımları kısaldı.',
            Fx(rel: {'sevgili': -10})),
        _C(
            '"Biz arkadaş kalalım"',
            'Başını salladı. O gece hikâyesinde kırık bir plak vardı.',
            Fx(mood: -6),
            flag: 'ayril'),
      ],
      urgent: true),
  SoloEvent(
      'ask_ayrilik',
      'Görüldü',
      '{partner} yazdı: "Seni ekranda gördüğüm kadar görmüyorum. Böyle olmuyor."',
      (s) => _car(s) && s.love >= 1 && _heart(s) <= 16,
      const [
        _C('Bırak gitsin', 'Anahtarını paspasın altına koymuş.',
            Fx(mood: -24, song: 14),
            flag: 'ayril'),
        _C(
            'Provayı bırak, kapısına git',
            'Kapıyı uykulu açtı. "Geç kaldın" dedi, sonra kenara çekildi.',
            Fx(energy: -15, mood: 6, rel: {'sevgili': 34, 'menajer': -5}),
            chance: .55,
            bad: 'Kapı açılmadı. Asansörde kendi şarkın çalıyordu.',
            badFx: Fx(mood: -30, energy: -15, song: 16),
            badFlag: 'ayril'),
      ],
      urgent: true),
  SoloEvent(
      'sevgili',
      'Bulanık fotoğraf',
      'Bir magazin sayfası {partner} ile seni el ele gösteren bulanık bir kare yayınladı.',
      (s) =>
          _love(s) &&
          !s.flags.contains('ask_acik') &&
          s.turn - (s.last['ask'] ?? s.turn) >= 4,
      const [
        _C(
            '"Evet, mutluyum" de',
            'Fırtına iki gün sürdü. Sonra hayranlar ikinize de isim taktı.',
            Fx(mood: 14, fans: -800, image: 3, rel: {'sevgili': 16}),
            flag: 'ask_acik'),
        _C('"Kuzenim"', 'Akşam birlikte güldünüz. Neyse ki o da güldü.',
            Fx(image: 2),
            chance: .45,
            bad: 'İkinci fotoğraf geldi. Kuzenler genelde öyle bakmaz.',
            badFx: Fx(image: -10, fans: -1200, rel: {'sevgili': -14})),
        _C(
            'Yorum yapma',
            'Söylenti kendi kendine büyüdü. Telefonun ucunda uzun bir sessizlik oldu.',
            Fx(image: -3, fans: 500, rel: {'sevgili': -8})),
      ],
      urgent: true,
      sudden: true),
  const SoloEvent(
      'ask_unutulan',
      'Soğuk pasta',
      'Provadan çıktın, saat bir. Telefonda {partner}: "Doğum günümdü. Pastayı kaldırdım."',
      _love, [
    _C('Şimdi git, mum bul', 'Tek mum vardı. İkiniz birden üflediniz.',
        Fx(energy: -16, rel: {'sevgili': 14})),
    _C('Yarın telafi edeceğini yaz', '"Hep yarın" yazdı.',
        Fx(rel: {'sevgili': -16})),
    _C(
        'Sahnede kutla',
        'Bütün salon ona şarkı söyledi. Yüzünü kapattı ama gülüyordu.',
        Fx(fans: 900, rel: {'sevgili': 18}),
        flag: 'ask_acik'),
  ]),
  const SoloEvent(
      'ask_kiskanclik',
      'Fazla iyi rol',
      'Yeni klipte bir modelle dans ediyorsun. {partner} videoyu dördüncü kez başa sardı.',
      _love, [
    _C('Oturup konuş', '"Kıskandım, tamam mı?" dedi. İkiniz de güldünüz.',
        Fx(rel: {'sevgili': 8})),
    _C('Klipte onu oynat', 'Yönetmen kızdı, internet bayıldı.',
        Fx(fans: 1600, image: 2, rel: {'sevgili': 14, 'menajer': -4}),
        flag: 'ask_acik'),
    _C('"Bu benim işim" de', 'Haklısın. Ama akşam yemeği sessizdi.',
        Fx(rel: {'sevgili': -10})),
  ]),
  const SoloEvent(
      'ask_yasak',
      'Görünmez madde',
      'Menajer sözleşmede bir satır gösterdi: "İlişkin satışları düşürüyor. Bitir ya da sakla."',
      _love, [
    _C(
        '"Hayatım satılık değil"',
        'Menajer kalemini kapattı. Ertesi gün o madde silindi.',
        Fx(mood: 12, rel: {'menajer': -14, 'sevgili': 12}),
        chance: .6,
        bad: 'Reklam çekimin iptal oldu. Kimse nedenini söylemedi.',
        badFx: Fx(image: -4, rel: {'menajer': -16, 'sevgili': 12})),
    _C('Sakla', 'Arka kapılar, şapkalar, gözlükler. Romantik değil.',
        Fx(rel: {'menajer': 8, 'sevgili': -12})),
  ]),
  const SoloEvent(
      'ask_turne',
      'İki şehir',
      '{partner} yurt dışından bir iş aldı: "Üç ay. Gelir misin, bekler misin?"',
      _love, [
    _C(
        'Her gece görüntülü ara',
        'Biri sabah kahvesi içti, biri gece çayı. İşe yaradı.',
        Fx(energy: -12, rel: {'sevgili': 8})),
    _C(
        'Bir haftalığına yanına uç',
        'Havalimanında kartonda adın yazıyordu, yanlış yazılmış.',
        Fx(money: -2500, mood: 22, rel: {'sevgili': 20, 'menajer': -4})),
    _C('"Üç ay çok uzun"', 'Çanta kapandı. Fermuar sesi uzun sürdü.',
        Fx(mood: -12, rel: {'sevgili': -20})),
  ]),
  SoloEvent(
      'ask_ihanet',
      'Yan masadaki kamera',
      'Gece yarısı bir video düştü: {partner} başka biriyle sarılıyor. Altında kırk bin yorum.',
      (s) => _love(s) && _heart(s) < 70,
      const [
        _C(
            'Önce ona sor',
            'Kardeşiymiş. Kardeşi de senden özür diledi, ortada özür dilenecek bir şey yokken.',
            Fx(mood: 6, rel: {'sevgili': 12}),
            chance: .6,
            bad: 'Uzun bir sustu. O sessizlik cevaptı.',
            badFx: Fx(mood: -30, song: 18, fans: 2500),
            badFlag: 'ayril'),
        _C(
            'Herkesin içinde bitir',
            'Üç kelimelik gönderin yılın en çok paylaşılanı oldu.',
            Fx(fans: 5000, mood: -20, song: 12, image: -3),
            flag: 'ayril'),
      ],
      sudden: true),
  SoloEvent(
      'ask_yuzuk',
      'Boş salon',
      'Konser bitti, ışıklar söndü. Sahnede yalnızca {partner} var, elinde küçük bir kutu.',
      (s) =>
          _love(s) && s.love == 2 && _heart(s) >= 80 && _since(s, 'ask') >= 20,
      const [
        _C(
            '"Evet, bin kere evet"',
            'Işıkçı spotu yaktı. Meğer bütün ekip saklanıyormuş.',
            Fx(mood: 35, fans: 4000, image: 5, rel: {'sevgili': 15}),
            flag: 'nisan'),
        _C(
            '"Şimdi değil ama hep seninle"',
            'Kutuyu cebine koydu: "Beklerim. Beklemeyi senden öğrendim."',
            Fx(mood: 8, rel: {'sevgili': -6})),
      ],
      urgent: true),
  // ── Çevre değişiyor ──
  SoloEvent(
      'cevre_kapi',
      'Kapıdaki liste',
      '{friend} sürpriz yapmaya gelmiş. Kapıdaki görevli listeye baktı: "Bu isim yok." İçeride {star} seni bekliyor.',
      (s) => _star(s) && s.circle.length >= 3, const [
    _C(
        'Dışarı çık, eski arkadaşına sarıl',
        'Kaldırımda simit yediniz. İçeridekiler yarım saat seni aradı.',
        Fx(mood: 14, bond: 18, rel: {'star': -8})),
    _C(
        'İkisini aynı masaya oturt',
        'İki dünya önce sustu, sonra senin utanç verici anılarında buluştu.',
        Fx(mood: 10, bond: 10, rel: {'star': 6}),
        chance: .55,
        bad:
            'Masada kimse kimseye bir şey sormadı. Eski arkadaşın erken kalktı.',
        badFx: Fx(mood: -8, bond: -8, rel: {'star': -4})),
    _C(
        'Mesaj at: "Bugün olmaz"',
        'Kapıda biraz daha bekledi. Güvenlik kamerasında gördün.',
        Fx(mood: -10, bond: -16, rel: {'star': 6})),
  ]),
  SoloEvent(
      'cevre_kalabalik',
      'Yer yok',
      '{friend} aradı: "Üç haftadır sana ulaşmaya çalışıyorum. Telefonuna artık başkası bakıyor."',
      (s) => _car(s) && s.circle.length >= 4 && !s.flags.contains('kapi_acik'),
      const [
        _C(
            'Yeni bir numara al, yalnızca ona ver',
            'O numarayı bilen beş kişi var. Artık kimse seni eskilerden ayıramaz.',
            Fx(mood: 14, bond: 14),
            flag: 'kapi_acik'),
        _C('"İşler çok yoğun"', '"Biliyorum" dedi. Bilmek ona yetmiyordu.',
            Fx(bond: -14)),
      ]),
  SoloEvent(
      'cevre_parti',
      'Siyah davetiye',
      '{star} seni bir çatı partisine çağırdı. Aynı gece grubun yemeği var.',
      (s) => _star(s) && _grp(s), const [
    _C(
        'Partiye git',
        'Üç ünlüyle fotoğraf, bir baş ağrısı. Grup sohbetinde boş bir sandalye paylaşıldı.',
        Fx(fans: 2600, energy: -18, rel: {'star': 12, 'all': -9})),
    _C('Gruba git', 'Hesabı sen ödedin, kimse izin vermedi, yine de ödedin.',
        Fx(mood: 12, rel: {'all': 9, 'star': -6})),
    _C('Grubu da partiye götür', 'Beşiniz dans pistini ele geçirdiniz.',
        Fx(fans: 1800, energy: -20, rel: {'all': 6, 'star': 6}),
        chance: .65,
        bad: 'Kapıda "yalnızca sen" dediler. Geri döndünüz, kimse konuşmadı.',
        badFx: Fx(mood: -8, rel: {'all': -5, 'star': -6})),
  ]),
  const SoloEvent(
      'cevre_dedikodu',
      'Mikrofon açık',
      '{star} canlı yayında kapattığını sanıp senin hakkında konuştu: "Şarkılarını başkası yazıyor."',
      _star,
      [
        _C(
            'Yayına bağlan, orada bir dörtlük yaz',
            'Kırk saniye sürdü. Sohbet bir daha susmadı.',
            Fx(fans: 3000, song: 8, rel: {'star': -4}),
            chance: .65,
            bad: 'Kafiye gelmedi. Kırk saniye çok uzunmuş.',
            badFx: Fx(image: -6, mood: -10, rel: {'star': -6})),
        _C('Özelden sor', 'Özür diledi. Ertesi gün bütün takipçilerine de.',
            Fx(image: 3, rel: {'star': 6})),
        _C('Çevrenden çıkar', 'Bir isim eksildi, omuzların hafifledi.',
            Fx(mood: 6, rel: {'star': -30})),
      ],
      sudden: true),
  const SoloEvent(
      'cevre_borc',
      'Küçük bir rica',
      '{star} mesaj attı: "Kartım çalışmıyor, bu ay beni idare eder misin?"',
      _star, [
    _C('Gönder', 'Üç kalp geldi. Para gelmedi, henüz.',
        Fx(money: -2000, rel: {'star': 14})),
    _C('Kibarca reddet', '"Tabii tabii" yazdı. İki tabii kötüdür.',
        Fx(rel: {'star': -10})),
  ]),
  const SoloEvent(
      'cevre_taklit',
      'Aynı ceket',
      '{star} senin sahne ceketinin aynısını kendi markasıyla satıyor.',
      _star, [
    _C('Ortak koleksiyon öner', 'İki isim, tek etiket. İlk gün bitti.',
        Fx(money: 5000, fans: 1500, rel: {'star': 10}),
        chance: .6,
        bad: 'Avukatından üç sayfalık bir hayır geldi.',
        badFx: Fx(mood: -6, rel: {'star': -12})),
    _C('Aynı ceketi üç liraya sat', 'Mizahın manşet oldu.',
        Fx(fans: 2400, image: 3, rel: {'star': -14})),
    _C('Boş ver', 'Moda böyle bir şey.', Fx(mood: -3)),
  ]),
  // ── Ani haberler ──
  SoloEvent(
      'ani_kaza',
      'Fren sesi',
      'Konser dönüşü minibüs kaydı. Herkes iyi ama senin bileğin şiş.',
      (s) => _car(s) && s.turn > 6,
      const [
        _C('Bir hafta dinlen', 'Alçının üstü imzalarla doldu.',
            Fx(energy: 15, mood: -6, fans: -300, rel: {'hayran': 5})),
        _C('Bandajla sahneye çık', 'Sandalyede söyledin. Kimse oturmadı.',
            Fx(fans: 2200, energy: -30, mood: -6)),
      ],
      sudden: true),
  const SoloEvent(
      'ani_hirsiz',
      'Açık kapı',
      'Eve döndün, kapı aralık. Çekmeceler yerde. Söz defterin ve bir miktar para yok.',
      _car,
      [
        _C(
            'Hayranlardan yardım iste',
            'Defter iki günde bulundu. Bulan çocuk içine bakmadığına yemin etti.',
            Fx(money: -900, fans: 900, rel: {'hayran': 6})),
        _C('Kimseye söyleme', 'Kilidi değiştirdin. Uyumak birkaç hafta sürdü.',
            Fx(money: -900, song: -15, mood: -14)),
        _C('Sıfırdan yaz', 'Aklında kalanlar zaten en iyileriymiş.',
            Fx(song: 6, energy: -10)),
      ],
      sudden: true),
  const SoloEvent(
      'ani_hesap',
      'Şifren yanlış',
      'Hesabın çalındı. Profil fotoğrafın bir patates, son gönderi: "Patates daha iyi söylüyor."',
      _car,
      [
        _C(
            'Patates kostümüyle video çek',
            'Hesap döndü, patates kaldı. Hayranların yeni maskotu.',
            Fx(fans: 3200, mood: 12, image: 2)),
        _C('Resmî açıklama yap', 'Ciddi bir metin, altında dört bin patates.',
            Fx(image: 3, rel: {'basin': 4})),
      ],
      sudden: true),
  const SoloEvent(
      'ani_ses',
      'Taklit ses',
      'İnternette senin sesinle söylenmiş ama hiç söylemediğin bir şarkı var. Üstelik kötü.',
      _car,
      [
        _C(
            'Kötü versiyonu canlı söyle',
            'Gerçeği iyiymiş. Artık herkes iki sesi de biliyor.',
            Fx(fans: 2600, charm: 2)),
        _C('Dava aç', 'Uzun, pahalı ve haklı.', Fx(money: -1800, image: 6)),
        _C('Görmezden gel', 'Bir ay boyunca kuaförde o şarkı çaldı.',
            Fx(mood: -8)),
      ],
      sudden: true),
  const SoloEvent(
      'ani_dusme',
      'Eksik basamak',
      'Finalde geri adım attın ve sahne orada bitiyordu.',
      _car,
      [
        _C(
            'Yerden söylemeye devam et',
            'Mikrofon hiç susmadı. O kare tişört oldu.',
            Fx(fans: 2800, energy: -12, charm: 3)),
        _C('Kulise taşın', 'Doktor iki dikiş attı, menajer yedi telefon.',
            Fx(energy: -22, rel: {'hayran': 5, 'menajer': 3})),
      ],
      sudden: true),
  const SoloEvent(
      'ani_yayin',
      'Kırmızı ışık hâlâ yanıyor',
      'Canlı yayın bitti sandın ve sunucunun taklidini yaptın. Bitmemişti.',
      _car,
      [
        _C('Sunucuyla birlikte devam et',
            'O da seninkini yaptı. Haftanın videosu.', Fx(fans: 2400, mood: 8),
            chance: .65,
            bad: 'Sunucu gülmedi. Reklama girdiler.',
            badFx: Fx(image: -7, rel: {'basin': -8})),
        _C('Çiçek gönder', 'Kartta "Taklitte haklısın" yazıyordu.',
            Fx(money: -300, image: 3, rel: {'basin': 5})),
        _C('Olmamış gibi yap', 'Olmuş gibi üç milyon izlendi.',
            Fx(fans: 1500, image: -5)),
      ],
      sudden: true),
  SoloEvent(
      'ani_vergi',
      'Sarı zarf',
      'Muhasebeci terliyor: "Geçen yılın bir satırı eksik beyan edilmiş. Yarın son gün."',
      (s) => _car(s) && s.money > 6000,
      const [
        _C('Hemen öde', 'Canın yandı, adın yanmadı.',
            Fx(money: -4000, image: 2)),
        _C('Süre iste', 'Dosya büyüdü, magazin de okumayı biliyormuş.',
            Fx(money: -2000, image: -9)),
        _C('"Hata bizde" diye açıkla', 'Dürüstlük faizi düşürdü.',
            Fx(image: -2, mood: -6, rel: {'basin': 5})),
      ],
      sudden: true),
  SoloEvent(
      'ani_menajer',
      'Boş ofis',
      'Menajer ortada yok. Masada bir not: "Biraz borç aldım, döneceğim." Kasa boş.',
      (s) => _car(s) && s.money > 5000 && s.turn > 14,
      const [
        _C(
            'Peşine düş',
            'Otogarda buldun. Kumar değil, kızının ameliyatıymış. Birlikte çözdünüz.',
            Fx(money: -1500, energy: -12, rel: {'menajer': 25})),
        _C('Yeni menajer ara', 'Yenisi ilk gün takvimini renklere ayırdı.',
            Fx(money: -3000, rel: {'menajer': 5})),
        _C(
            'Basına anlat',
            'Manşet güzeldi. Ertesi gün para kapının altından geri geldi.',
            Fx(fans: 1200, rel: {'menajer': -20, 'basin': 6})),
      ],
      sudden: true),
  const SoloEvent(
      'ani_elektrik',
      'Karanlık stadyum',
      'İkinci şarkıda bütün elektrik gitti. On bin kişi ve hiç ses yok.',
      _car,
      [
        _C(
            'Alkışla ritim tut, çıplak sesle söyle',
            'On bin telefon ışığı yandı. Kimse elektriğin gelmesini istemedi.',
            Fx(fans: 4200, mood: 16, energy: -14)),
        _C('Kulise dön, bekle', 'Kırk dakika. Salonun yarısı kaldı.',
            Fx(fans: -500, mood: -6)),
      ],
      sudden: true),
  const SoloEvent(
      'ani_kedi',
      'Sahnede bir kedi',
      'Baladın ortasında sahneye bir kedi çıktı, ayaklarına oturdu ve kameraya baktı.',
      _car,
      [
        _C('Şarkıyı ona söyle', 'Kedi esnedi. İnternet eridi.',
            Fx(fans: 3600, mood: 14)),
        _C('Kucağına al, eve götür', 'Adını Bis koydun.',
            Fx(mood: 18, fans: 1200)),
      ],
      sudden: true),
  SoloEvent(
      'ani_tehdit',
      'İmzasız mektup',
      'Kulisine bir mektup bırakılmış. Evinin adresi yazıyor, altında tek kelime: "Gördüm."',
      (s) => _car(s) && s.fans > 30000,
      const [
        _C(
            'Polise git, güvenlik tut',
            'İki hafta sonra buldular. Artık rahat uyuyorsun.',
            Fx(money: -1500, mood: 4)),
        _C('Grupla kal', 'Beş kişi tek salonda. Korku kalabalıkta küçülüyor.',
            Fx(mood: 4, energy: -8, rel: {'all': 7})),
      ],
      sudden: true),
  SoloEvent(
      'kafein',
      'Hızlı davul',
      'Kalbin prova ritminden hızlı atıyor. Masada dört boş enerji içeceği var.',
      (s) => _car(s) && s.caffeine >= 5,
      const [
        _C('Su iç, uyu', 'On bir saat uyudun. Dünya yerinde duruyordu.',
            Fx(energy: 10, mood: -4)),
        _C(
            'Provaya devam et',
            'Aynanın önünde yere oturdun, kalkman zaman aldı.',
            Fx(energy: -40, mood: -10, rel: {'all': -2})),
      ],
      urgent: true),
  // ── Grup içi kavgalar ──
  SoloEvent(
      'soguk_savas',
      'Soğuk savaş',
      '{mate} seninle üç haftadır yalnızca başkası üzerinden konuşuyor: "Ona söyleyin, suyu uzatsın."',
      (s) =>
          _grp(s) && s.mates.any((p) => relationOf(s, keyOf(s, p.name)) < 14),
      const [
        _C(
            'Suyu kendin götür, özür dile',
            'Bardağı aldı. "Ne için özür dilediğini biliyor musun?" Biliyordun.',
            Fx(mood: 4, rel: {'who': 24})),
        _C('Aynı oyunu oyna', 'Beş kişilik grupta altı küslük var.',
            Fx(mood: -8, rel: {'who': -4, 'all': -5})),
        _C('Patronluk yap: "Yeter artık"', 'Yetmedi.',
            Fx(lead: 4, rel: {'who': 10}),
            chance: .4,
            bad: 'Kapıyı çarptı. Kapının kolu elinde kaldı.',
            badFx: Fx(rel: {'who': -8, 'all': -3})),
      ],
      urgent: true),
  SoloEvent(
      'patlama',
      'Kulis kamerası',
      '{mate} provanın ortasında mikrofonu yere bıraktı: "Her şey senin etrafında dönüyor!" Birisi çekiyor.',
      (s) => _grp(s) && harmonyOf(s) < 32,
      const [
        _C(
            'Kamerayı kapat, dinle',
            'Kırk dakika konuştu. Haklı olduğu yerler vardı.',
            Fx(energy: -8, rel: {'who': 18, 'all': 5})),
        _C('Aynı sesle cevap ver', 'Video iki saatte bir milyon izlendi.',
            Fx(fans: 2600, image: -10, rel: {'who': -16, 'all': -6})),
        _C('Provayı bitir', 'Herkes farklı kapıdan çıktı.',
            Fx(mood: -8, rel: {'all': -3})),
      ],
      sudden: true),
  const SoloEvent(
      'kavga_para',
      'Beşe bölünmeyen',
      'Reklam parası geldi. {mate}: "En çok ben konuştum." {mate2}: "En çok sen sustun, reklam ondan güzel oldu."',
      _grp, [
    _C('Eşit bölün', 'Kimse mutlu olmadı ama kimse de küsmedi.',
        Fx(lead: 5, rel: {'all': 4})),
    _C('Payını onlara bırak', 'İkisi de utandı. Akşam yemeği onlardandı.',
        Fx(money: -800, rel: {'who': 10, 'who2': 10})),
    _C('"Yüzümü göstermeseydim reklam yoktu"', 'Oda buz kesti.',
        Fx(money: 1200, rel: {'all': -10})),
  ]),
  const SoloEvent(
      'kavga_oda',
      'Tek banyo',
      '{mate} her sabah kırk dakika banyoda. Kapıda dört kişi, tek havlu.',
      _grp, [
    _C('Süre tutan bir tablo as', 'Tablo iki gün dayandı, şaka üç yıl.',
        Fx(mood: 6, lead: 4, rel: {'all': 3})),
    _C('Kapıya vur, bağır', 'İçeriden konser başladı. Hem de nakarattan.',
        Fx(mood: -4, rel: {'who': -7})),
    _C('Suyu kapat', 'Çığlık çok temizdi, yapımcı örnek aldı.',
        Fx(mood: 8, song: 4, rel: {'who': -5, 'all': 3})),
  ]),
  const SoloEvent(
      'kavga_begeni',
      'Bir beğeni',
      '{mate} seni kötüleyen bir gönderiyi beğenmiş. "Parmağım kaydı" diyor.',
      _grp, [
    _C('İnan', 'Ertesi gün bütün fotoğraflarını tek tek beğendi.',
        Fx(rel: {'who': 9})),
    _C('"Üç kere mi kaydı?"', 'Ekran görüntüsünü masaya koydun. Masa sustu.',
        Fx(rel: {'who': -10}),
        flag: 'defter'),
    _C(
        'Sen de onun kötü fotoğrafını beğen',
        'Beğeni savaşı üç gün sürdü, hayranlar taraf tuttu.',
        Fx(fans: 1100, image: -3, rel: {'who': -4})),
  ]),
  const SoloEvent(
      'kavga_yanlis_adim',
      'Kim çarptı?',
      'Canlı yayında {mate} sana çarptı, ikiniz de düştünüz. Kuliste: "Sen yanlış yerdeydin!"',
      _grp, [
    _C(
        'Kaydı birlikte izleyin',
        'Üçüncü kişi çarpmış. O sırada sessizce kapıya yürüyordu.',
        Fx(mood: 8, rel: {'who': 8})),
    _C('Suçu üstlen', 'Omzuna dokundu: "Sen değildin, biliyorum."',
        Fx(lead: 6, rel: {'who': 12, 'all': 2})),
    _C('"Gözlük tak"', 'Taktı. Hem de sahnede. Sana bakarak.',
        Fx(fans: 700, rel: {'who': -12})),
  ]),
  const SoloEvent(
      'kavga_lider',
      'Oylama',
      'Dergi "Grubun lideri kim?" diye sordu. {mate} ile aynı anda "Ben" dediniz.',
      _grp, [
    _C('"Bugün o, yarın ben"', 'Dergi başlığı: "Dönüşümlü taht."',
        Fx(image: 4, rel: {'who': 8})),
    _C('Grubu oylamaya çağır', 'Dört oy sana. Beşincisi boş kâğıt.',
        Fx(lead: 12, rel: {'who': -10, 'all': 3}),
        chance: .6,
        bad: 'Üç oy ona çıktı. Biri senin en yakınındı.',
        badFx: Fx(mood: -14, rel: {'who': 4})),
    _C('"Liderimiz menajer" de', 'Menajer o sayfayı çerçeveletti.',
        Fx(rel: {'menajer': 10})),
  ]),
  SoloEvent(
      'kavga_sevgili',
      'Fazladan sandalye',
      '{mate}: "Sevgilin yine provada. Burası bizim yerimizdi."',
      (s) => _grp(s) && s.love >= 2, const [
    _C('Haklı, prova grubundur', 'Sevgilin kapıda kahve bekledi. Herkese aldı.',
        Fx(rel: {'who': 10, 'all': 3, 'sevgili': -5})),
    _C('"O benimle"', 'Sandalye kaldı, sohbet gitti.',
        Fx(rel: {'who': -10, 'all': -4, 'sevgili': 8})),
  ]),
  const SoloEvent(
      'kavga_sir',
      'Günlük',
      '{mate2} fısıldadı: "{mate} senin söylediklerini not alıyor. Bir defter dolusu."',
      _grp, [
    _C(
        'Defteri iste',
        'Komik cümlelerini yazmış. "Bir gün kitap yaparım" diyor.',
        Fx(mood: 12, rel: {'who': 12}),
        chance: .6,
        bad: 'Son sayfada bir gazetecinin numarası vardı.',
        badFx: Fx(mood: -14, image: -5, rel: {'who': -18})),
    _C('Fısıldayana kız', 'Dedikodu sahibine döndü.',
        Fx(rel: {'who2': -8, 'who': 3})),
    _C('Artık yanında az konuş', 'Sessizliğin de not edildi.',
        Fx(mood: -5, rel: {'who': -4})),
  ]),
  const SoloEvent(
      'kavga_boykot',
      'Dört boş sandalye',
      'Sabah provasında yalnızsın. Diğerleri mesaj bırakmış: "Program çok ağır, biz bugün yokuz. Sen?"',
      _grp, [
    _C(
        'Sen de katıl',
        'Beşiniz deniz kenarında dondurma yediniz. Program hafifledi.',
        Fx(energy: 20, mood: 14, rel: {'all': 10, 'menajer': -14})),
    _C('Provaya tek başına gir', 'Menajer övdü. Kimse sana dondurma bırakmadı.',
        Fx(skill: 3, onBest: true, rel: {'all': -12, 'menajer': 12})),
    _C('Arabulucu ol', 'Haftada bir gün boş. İki taraf da sana teşekkür etti.',
        Fx(lead: 10, rel: {'all': 6, 'menajer': 4}),
        chance: .6,
        bad: 'İki taraf da seni karşı tarafta sandı.',
        badFx: Fx(mood: -10, rel: {'all': -6, 'menajer': -6})),
  ]),
  SoloEvent(
      'kavga_solo',
      'Afişteki boyut',
      'Yeni afişte senin yüzün iki kat büyük. {mate} cetvel getirmiş.',
      (s) => _grp(s) && s.fans > 30000, const [
    _C('Afişi yeniden bastır', 'Matbaa kızdı, grup sarıldı.',
        Fx(money: -700, rel: {'all': 9})),
    _C('"Perspektif" de', 'Cetveli sana uzattı: "Ölç o zaman."',
        Fx(rel: {'who': -9, 'all': -3})),
    _C('Afişe onların bıyığını çiz', 'Beş bıyıklı afiş koleksiyon oldu.',
        Fx(fans: 1300, mood: 8, rel: {'who': 4})),
  ]),
];

/// Hazırlık döneminin ani haberleri.
final List<SoloEvent> kEarlySudden = [
  SoloEvent(
      'erken_kesinti',
      'Karanlık oda',
      'Elektrik kesildi, telefonun yüzde üç. Yarın sabah ders var ve alarm yok.',
      (s) => s.phase == SoloPhase.hazirlik && s.week > 2,
      const [
        _C('Karşı komşunun kapısını çal', 'Mum, çay ve yeni bir tanıdık.',
            Fx(mood: 10, bond: 5)),
        _C('Uyuma, şarkı söyle', 'Bütün apartman sessizce dinlemiş.',
            Fx(energy: -14, fans: 60, charm: 2)),
      ],
      sudden: true),
  SoloEvent(
      'erken_cuzdan',
      'Boş cep',
      'Otobüsten indin. Cüzdanın inmedi.',
      (s) => s.phase == SoloPhase.hazirlik && s.week > 3 && s.money > 400,
      const [
        _C(
            'Peşinden koş',
            'Üç durak sonra şoför el salladı: "Bunu mu arıyordun?"',
            Fx(energy: -14, mood: 8),
            chance: .55,
            bad: 'Üç durak koştun. Cüzdan başka bir hatta.',
            badFx: Fx(energy: -14, money: -300)),
        _C('Kabullen', 'İçinde az para, çok fiş vardı.',
            Fx(money: -300, mood: -5)),
        _C('Durakta şarkı söyle', 'Kaybettiğinin yarısı şapkada geri geldi.',
            Fx(money: 150, energy: -10, fear: -6, fans: 40)),
      ],
      sudden: true),
  SoloEvent(
      'erken_yangin',
      'Kafede duman',
      'Çalıştığın kafenin mutfağından duman çıkıyor. İçeride bir kedi ve kasanın parası var.',
      (s) => s.phase == SoloPhase.hazirlik && s.week > 4,
      const [
        _C(
            'Kediyi kap, herkesi çıkar',
            'Kedi seni bırakmadı. Mahalle gazetesi de.',
            Fx(energy: -16, fans: 260, charm: 3)),
        _C('İtfaiyeyi ara, dışarıda bekle',
            'Doğru olan buydu. Kedi zaten arka kapıdan çıkmış.', Fx(mood: 4)),
      ],
      sudden: true),
];

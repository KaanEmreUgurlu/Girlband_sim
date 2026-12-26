import 'solo_events.dart';
import 'solo_state.dart';

typedef _C = SoloChoice;

bool _grp(SoloState s) =>
    s.phase == SoloPhase.kariyer && s.path != SoloPath.solo;
bool _car(SoloState s) => s.phase == SoloPhase.kariyer;
int _trait(SoloState s, String k) => s.traits[k] ?? 0;

/// Pop gündeminden esinlenen, bütünüyle kurgu haberler ve kişilik anları.
final List<SoloEvent> kNewsEvents = [
  SoloEvent(
      'yilbasi',
      'Bir gecelik fiyat',
      'Magazin yazmış: "{group}, yılbaşı programı için servet istedi." Menajer yalanlıyor, sunucu imalı imalı gülüyor.',
      (s) => _grp(s) && s.fans > 60000 && s.turn % 24 >= 18, const [
    _C(
        '"Biz o gece ailemizle olacağız" de',
        'Tek cümle bütün haberi bitirdi. Menajer yazılı açıklamayı çöpe attı.',
        Fx(image: 7, mood: 6, rel: {'hayran': 4})),
    _C(
        'Programa bedava çıkmayı öner',
        'Geri sayımı siz yaptınız. Ertesi sabah herkes sizi mırıldanıyordu.',
        Fx(energy: -18, fans: 5200, image: 5, rel: {'menajer': -5})),
    _C(
        '"Az bile istemişiz" diye yaz',
        'Yarısı güldü, yarısı takipten çıktı. Hepsi konuştu.',
        Fx(fans: 3200, image: -7, charm: 2)),
  ]),
  SoloEvent(
      'espor',
      'Turnuva marşı',
      'Dünya espor finali İstanbul\'da. Marşı {group} söylesin istiyorlar; ilk kez finalde, canlı.',
      (s) => _grp(s) && s.fans > 40000, const [
    _C(
        'Kabul et, oyunu da öğren',
        'Sahneden önce bir el attınız. Yenildiniz ama salon sizi sevdi.',
        Fx(energy: -16, money: 5000, fans: 6000, rel: {'all': 4})),
    _C(
        'Canlı söylemekte ısrar et',
        'Teknisyenler terledi, siz terlemediniz. Marş kupadan çok konuşuldu.',
        Fx(energy: -20, money: 5000, fans: 9500, image: 4),
        chance: .6,
        bad: 'Kulaklıklar sustu. Marşı seyirci tamamladı, siz sadece baktınız.',
        badFx: Fx(energy: -20, money: 5000, fans: 1200, mood: -8)),
    _C('Reddet, albüme odaklan', 'Marşı Kozmik söyledi. Fena da olmadı.',
        Fx(energy: 6, mood: -2)),
  ]),
  SoloEvent(
      'ingilizce',
      'İkinci dil',
      'Şirket son şarkının İngilizcesini istiyor. Yapımcı kâğıda bakıyor: "Kafiye gitti, geri gelir mi bilmiyorum."',
      (s) => _car(s) && s.songs.length >= 3 && s.fans > 50000, const [
    _C(
        'Sözleri kendin çevir',
        'Üç gece sözlükle uyudun. Sabah nakarat iki dilde de yakıyordu.',
        Fx(song: 6, energy: -16, fans: 5000)),
    _C(
        'Aksanınla söyle, düzeltme',
        'Yabancı yorumlar geldi: "Ne dediğini anlıyorum ve hissediyorum."',
        Fx(fans: 6500, charm: 3),
        chance: .65,
        bad: 'Bir hece internette şakaya döndü. Üçüncü gün sen de güldün.',
        badFx: Fx(fans: 2200, image: -4)),
    _C('Türkçe kalsın', '"Dili öğrensinler" yazdı biri. Yüz bin beğeni aldı.',
        Fx(image: 5, rel: {'hayran': 5, 'menajer': -4})),
  ]),
  SoloEvent(
      'sozlesme_sizdi',
      'Madde on dört',
      'İnternette bir sözleşme dolaşıyor. Üstünde {group} yazıyor: yasaklı kelimeler, izinli arkadaşlar, tartı saatleri.',
      (s) => _grp(s) && s.turn > 12, const [
    _C(
        'Gerçek mi, menajere sor',
        'Sahteymiş. Ama gerçek olanı da masaya getirttin ve iki maddeyi sildiler.',
        Fx(lead: 8, mood: 6, rel: {'menajer': -4, 'all': 6})),
    _C(
        'Grupça canlı yayın aç',
        'Beşiniz pijamayla cevap verdiniz. Konu yirmi dakikada pijamaya döndü.',
        Fx(fans: 2600, image: 5, rel: {'all': 4})),
    _C('Sus, geçsin', 'Geçti. İzi kaldı.', Fx(image: -6, mood: -4)),
  ]),
  SoloEvent(
      'dans_sikayeti',
      'Yirmi saniyelik dans',
      'Biri son danstan yirmi saniyelik bir kesit için şikâyetçi olmuş. {group} ifadeye çağrıldı, kapıda otuz kamera var.',
      (s) => _grp(s) && s.fans > 30000 && s.songs.length >= 4,
      const [
        _C(
            'Beşiniz el ele içeri girin',
            'İki saat sürdü. Çıkışta kalabalık o yirmi saniyeyi hep birlikte yaptı.',
            Fx(mood: 4, energy: -10, fans: 4500, rel: {'all': 9, 'hayran': 7})),
        _C(
            'Avukatla açıklama yap',
            'Üç hafta sonra dosya kapandı. Dans da sahnede kaldı.',
            Fx(money: -900, image: 8, rel: {'basin': 5})),
        _C('Dansı değiştirelim', 'Konu kapandı. Koreograf istifa etti.',
            Fx(image: 2, mood: -10, rel: {'all': -6, 'hayran': -4})),
      ],
      sudden: true),
  SoloEvent(
      'gozyasi',
      'Yılın son sahnesi',
      'Son şarkıdan önce ışıklar söndü ve bütün salon telefonunu yaktı. {mate} ağlamaya başladı. Sıra senin bölümünde.',
      (s) => _grp(s) && (s.last['konser_sayisi'] ?? 0) >= 3, const [
    _C(
        'Mikrofonu seyirciye uzat',
        'On binlerce kişi senin satırını söyledi. Sen sadece dinledin.',
        Fx(mood: 14, fans: 2800, rel: {'hayran': 8, 'who': 5})),
    _C(
        '{mate} yanına git, sarıl',
        'Müzik iki tur boşa döndü. Kimse şikâyet etmedi.',
        Fx(mood: 10, lead: 5, rel: {'who': 14, 'all': 4})),
    _C('Gösteriyi sürdür', 'Tek bir nota kaçmadı. {mate} sonra teşekkür etti.',
        Fx(charm: 3, image: 3, rel: {'who': -3, 'menajer': 6})),
  ]),
  SoloEvent(
      'imza_kavgasi',
      'İmza masasında beş sıra',
      'Senin sıran kapıya kadar uzamış, {mate} için yalnızca dört kişi var. Herkes fark etti. O da.',
      (s) => _grp(s) && s.fans > 25000, const [
    _C(
        'Masaları birleştir',
        'Her imza iki isimle çıktı. {mate} eve albümle döndü, içinde senin notun.',
        Fx(mood: 6, rel: {'who': 14, 'hayran': 3})),
    _C('Kendi sıranı bitir', 'Dört saat sürdü. {mate} üçüncü dakikada kalktı.',
        Fx(fans: 1500, energy: -8, rel: {'who': -12})),
    _C(
        '{mate} için hayranlardan şarkı iste',
        'Bütün sıra döndü ve onun bölümünü söyledi. Kalemi elinden düştü.',
        Fx(rel: {'who': 18, 'all': 5}, charm: 2),
        chance: .7,
        bad: 'Kimse sözleri hatırlamadı. Sessizlik uzun sürdü.',
        badFx: Fx(mood: -6, rel: {'who': -8})),
  ]),
  // ── Kişiliğin kapıyı çalınca ──
  SoloEvent(
      'asi_an',
      'Ezber dışı',
      'Canlı yayında sunucu kâğıttaki soruyu okudu: "Kurallara uymayı sever misin?" Kulaklıktan menajerin sesi: "Evet de."',
      (s) => _car(s) && _trait(s, 'asi') >= 10, const [
    _C(
        '"Hangi kurala?"',
        'Stüdyo güldü, menajer kulaklığı masaya bıraktı. Cümle tişört oldu.',
        Fx(fans: 5200, charm: 3, rel: {'menajer': -9, 'hayran': 5})),
    _C('Kâğıdı alıp uçak yap', 'Uçak sunucunun kahvesine indi. Efsane kesit.',
        Fx(fans: 7000, image: -5, mood: 8)),
    _C('"Evet"', 'Hayranların endişelendi: "İyi misin?"',
        Fx(image: 4, rel: {'menajer': 8, 'hayran': -3})),
  ]),
  SoloEvent(
      'sadik_an',
      'Beşinci sandalye',
      'Dergi kapağında yalnız seni istiyorlar. Çekime geldin; dört sandalye koridorda duruyor.',
      (s) => _grp(s) && _trait(s, 'sadik') >= 10, const [
    _C(
        'Sandalyeleri içeri taşı',
        'Fotoğrafçı itiraz etti, sonra deklanşöre bastı. Yılın kapağı seçildi.',
        Fx(image: 7, fans: 3000, rel: {'all': 12})),
    _C('Tek başına çek, ücreti böl', 'Zarfları gizlice çantalarına koydun.',
        Fx(money: 2000, fans: 2500, rel: {'all': 4})),
  ]),
  SoloEvent(
      'hirsli_an',
      'Boş merkez',
      'Prova bitti, herkes gitti. Işıkçı sana baktı: "Yarınki yayında merkeze sen geçsen kimse durduramaz."',
      (s) => _grp(s) && _trait(s, 'hirsli') >= 10, const [
    _C(
        'Yarın merkeze geç',
        'Kamera seni buldu ve bırakmadı. Kuliste kapılar sessizce kapandı.',
        Fx(fans: 7500, charm: 3, rel: {'all': -11, 'menajer': 3})),
    _C(
        'Gruba söyle, izin iste',
        'Uzun bir sessizlik. Sonra biri "Bir gece olur" dedi.',
        Fx(fans: 3800, rel: {'all': 2})),
    _C('Işığı söndür, eve git', 'Yolda kendine şaşırdın.',
        Fx(mood: 6, rel: {'all': 3})),
  ]),
];

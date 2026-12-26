import 'solo_career_events.dart';
import 'solo_events.dart';
import 'solo_state.dart';

typedef _C = SoloChoice;

bool _car(SoloState s) => s.phase == SoloPhase.kariyer;
bool _toxic(SoloState s, [int step = 0]) =>
    _car(s) &&
    s.love >= 1 &&
    s.flags.contains('toksik:${s.partner}') &&
    (s.last['toksik_n'] ?? 0) >= step;
bool _ex(SoloState s, [int wait = 4]) =>
    _car(s) &&
    s.ex != null &&
    s.love == 0 &&
    s.turn - (s.last['ayrilik'] ?? s.turn) >= wait;
int _heart(SoloState s) =>
    s.partner == null ? 0 : relationOf(s, keyOf(s, s.partner!));

/// Ayrılık, barışma ve sağlıksız ilişkiler. {ex} son ayrıldığın kişidir.
/// Sağlıksız ilişkide çıkış her adımda açıktır.
final List<SoloEvent> kLoveEvents = [
  // ── Ayrılık ve barışma ──
  SoloEvent(
      'ex_mesaj',
      'Üç nokta',
      '{ex} yazıyor... Yazıyor... Sonunda: "Bizim şarkı çaldı. Konuşabilir miyiz?"',
      (s) => _ex(s) && !s.flags.contains('toksik:${s.ex}'), const [
    _C(
        'Buluş, yeniden deneyin',
        'Aynı masa, aynı garson. "Yine mi siz?" dedi ve menü getirmedi.',
        Fx(mood: 18, energy: -6),
        flag: 'barisma'),
    _C(
        'Konuş ama dönme',
        'İki kahve, bir özür. İkiniz de başka yönlere yürüdünüz, daha hafif.',
        Fx(mood: 8, song: 8),
        flag: 'ex_kapandi'),
    _C('Görüldü bırak', 'Üç nokta bir kez daha belirdi, sonra kayboldu.',
        Fx(mood: -4, song: 6)),
  ]),
  SoloEvent(
      'ex_rakip',
      'Yan yana iki isim',
      'Fotoğraf her yerde: {ex} ve {rival} bir restorandan çıkıyor. El ele.',
      (s) => _ex(s, 6), const [
    _C(
        'Fotoğrafı beğen',
        'İnternet üç saat sustu. Sonra herkes aynı anda bağırdı.',
        Fx(fans: 3500, charm: 2, rel: {'rival': -6})),
    _C('Stüdyoya kapan', 'Sabaha bir şarkın vardı. Adını kimseye söylemedin.',
        Fx(song: 18, mood: -8)),
    _C(
        '{rival} için sevindiğini söyle',
        '"Ciddi misin?" dedi. Ciddi olduğuna sen de şaşırdın.',
        Fx(image: 5, mood: 4, rel: {'rival': 12}),
        flag: 'ex_kapandi'),
  ]),
  SoloEvent(
      'ex_roportaj',
      'Onun tarafı',
      '{ex} bir programa çıkıyor: "Bu ilişkinin gerçeğini anlatacağım." Reklam arası verdiler.',
      (s) => _ex(s, 3),
      const [
        _C(
            'Önce sen konuş',
            'Kısa ve düzgün bir cümle kurdun. Programın kalanı boşa çıktı.',
            Fx(image: 5, energy: -6)),
        _C('Seyret', 'Çoğu doğruydu. Bir kısmı da güzeldi, bunu beklemiyordun.',
            Fx(mood: -6, image: -3, song: 8)),
        _C(
            'Eski mesajları yayınla',
            'Haklı çıktın. Ama kimse artık sana mesaj yazmak istemiyor.',
            Fx(fans: 3000, image: -9, mood: -6)),
      ],
      sudden: true),
  SoloEvent(
      'ex_esya',
      'Bir kutu eşya',
      'Kapıda bir kutu: iki kitap, bir diş fırçası, senin yazdığın bütün notlar. {ex} hepsini saklamış.',
      (s) => _ex(s, 2), const [
    _C('Notları oku', 'Bir tanesi yarım kalmıştı. Bitirdin, adı şarkı oldu.',
        Fx(song: 14, mood: -6)),
    _C('Kutuyu olduğu gibi kaldır',
        'Dolabın en üst rafı. Sandalyesiz uzanamayacağın yer.', Fx(mood: 2)),
    _C(
        'Arkadaşlarını çağır, birlikte ayıkla',
        'Diş fırçasına cenaze töreni yaptınız.',
        Fx(mood: 12, bond: 6, rel: {'all': 3})),
  ]),
  SoloEvent(
      'ex_ucuncu',
      'Yine mi?',
      '{partner} ile üçüncü kez barıştınız. Hayranlar artık bir takvim tutuyor: "Bu kez kaç gün?"',
      (s) => _car(s) && s.love >= 1 && (s.last['barisma_n'] ?? 0) >= 2, const [
    _C(
        'Birlikte kurallar koyun',
        'Buzdolabına bir liste astınız. Birinci madde: "Kapı çarpmak yok."',
        Fx(mood: 8, rel: {'sevgili': 20})),
    _C(
        'Takvimi siz satın alın',
        'Gelir hayır kurumuna gitti. En çok o gün güldünüz.',
        Fx(fans: 2500, image: 4, rel: {'sevgili': 8})),
    _C('"Bu kez gerçekten bitiyor"',
        'İkiniz de ağlamadınız. O zaman anladınız.', Fx(mood: -10, song: 14),
        flag: 'ayril_son'),
  ]),
  SoloEvent(
      'ask_kavga',
      'Tabaklar',
      '{partner} ile tabakları kimin yıkayacağı yüzünden başlayan kavga, üç yıl öncesine kadar gitti.',
      (s) => _car(s) && s.love >= 2 && _heart(s) < 75, const [
    _C(
        'Tabakları yıka, sonra konuş',
        'Köpüklerin arasında özür dilemek daha kolaymış.',
        Fx(energy: -4, rel: {'sevgili': 12})),
    _C('Kapıyı çarp', 'Merdivende ikinci kata kadar haklıydın.',
        Fx(mood: -10, rel: {'sevgili': -18})),
    _C('Bir süre ayrı kalalım', 'Çanta küçüktü ama kapının sesi büyüktü.',
        Fx(mood: -14, song: 10),
        flag: 'ayril'),
  ]),
  // ── Sağlıksız ilişki ──
  SoloEvent(
      'tk_telefon',
      'Kilit ekranı',
      '{partner} telefonunu uzattı: "Şifreni söyle. Saklayacak bir şeyin yoksa sorun olmaz, değil mi?"',
      (s) => _toxic(s), const [
    _C(
        '"Bu bana ait"',
        'Akşam boyunca konuşmadı. Sessizliğin bir ceza olduğunu ilk kez fark ettin.',
        Fx(mood: -4, rel: {'sevgili': -10}),
        flag: 'toksik_sinir'),
    _C(
        'Şifreni ver',
        '"Seni sevdiğim için" dedi. O gece bütün mesajların okunmuştu.',
        Fx(mood: -12, rel: {'sevgili': 6}),
        flag: 'toksik_adim'),
    _C('Ayrıl', 'Şifreni değiştirdin, sonra kilidi.', Fx(mood: -4),
        flag: 'ayril_son'),
  ]),
  SoloEvent(
      'tk_arkadas',
      'Kalabalık masa',
      '{partner} suratını astı: "Yine mi onlar? Ben yetmiyor muyum? {friend} seni bana karşı dolduruyor."',
      (s) => _toxic(s), const [
    _C(
        'Arkadaşlarına git',
        '{friend} kapıyı açtı ve hiçbir şey sormadı. Çay hazırdı.',
        Fx(mood: 8, bond: 10, rel: {'sevgili': -12}),
        flag: 'toksik_sinir'),
    _C(
        'Evde kal',
        'Masada bir boş sandalye fotoğrafı geldi. Altında kalp vardı.',
        Fx(mood: -12, bond: -14, rel: {'all': -5, 'sevgili': 6}),
        flag: 'toksik_adim'),
    _C('"Bu böyle gitmez" de, ayrıl',
        'Arkadaşların bavulunu taşımaya dört kişi geldi.', Fx(mood: 2, bond: 8),
        flag: 'ayril_son'),
  ]),
  SoloEvent(
      'tk_sahne',
      'Şaka yaptım',
      'Kalabalık bir yemekte {partner} sesini taklit etti: "Bizimki stüdyosuz söyleyemez." Herkes sana baktı.',
      (s) => _toxic(s, 1), const [
    _C(
        'Masada söyle: "Bu hiç komik değil"',
        'Birkaç kişi başını salladı. {partner} arabada bir daha konuşmadı.',
        Fx(image: 3, mood: -4, rel: {'sevgili': -12}),
        flag: 'toksik_sinir'),
    _C('Gülümse', 'O hafta sahnede iki kez kendi sesinden şüphe ettin.',
        Fx(mood: -14, fear: 10, charm: -2),
        flag: 'toksik_adim'),
    _C('Kalk, git', 'Sandalyenin sesi salondaki en yüksek sesti.',
        Fx(mood: 4, fans: 1200),
        flag: 'ayril_son'),
  ]),
  SoloEvent(
      'tk_cicek',
      'Yüz bir gül',
      'Kapıdan içeri girilmiyor: yüz bir gül ve bir not. "Bir daha olmayacak. Sensiz bir hiçim." {partner} bunu üçüncü kez yazıyor.',
      (s) => _toxic(s, 2), const [
    _C(
        'Güven duyduğun biriyle konuş',
        '{friend} notları yan yana dizdi. Üçü de aynıydı, virgülüne kadar.',
        Fx(mood: 4, bond: 8),
        flag: 'toksik_sinir'),
    _C('Affet', 'Güller beş gün dayandı. Söz üç.',
        Fx(mood: 4, rel: {'sevgili': 14}),
        flag: 'toksik_adim'),
    _C(
        'Gülleri geri gönder',
        'Kurye sordu: "Not var mı?" Vardı. Tek kelimeydi: "Bitti."',
        Fx(mood: 6),
        flag: 'ayril_son'),
  ]),
  SoloEvent(
      'tk_mudahale',
      'Kapalı kapı toplantısı',
      'Eve girdin, seni sevenler koltukta oturuyor. "Seni özledik" dedi {friend}. "Eski seni."',
      (s) => _toxic(s, 3),
      const [
        _C(
            'Yardım iste',
            'O akşam eşyalarını birlikte topladınız. Kimse "demiştik" demedi.',
            Fx(mood: 14, bond: 14, rel: {'all': 8}),
            flag: 'ayril_son'),
        _C(
            '"Siz onu tanımıyorsunuz"',
            'Kapı yine de açık bırakıldı. {friend} anahtarını masaya koydu: "Ne zaman istersen."',
            Fx(mood: -12, bond: -4)),
      ],
      urgent: true),
  SoloEvent(
      'tk_sonra',
      'İlk rahat uyku',
      'Ayrılalı birkaç hafta oldu. Sabah telefonuna bakmadan önce pencereyi açtın. Fark ettin.',
      (s) =>
          _car(s) &&
          s.love == 0 &&
          s.last.containsKey('toksik_cikis') &&
          !s.last.containsKey('tk_sonra') &&
          s.turn - s.last['toksik_cikis']! >= 3,
      const [
        _C('Bunu anlat', 'Mesaj kutun doldu: "Ben de çıktım." Yüzlerce kişi.',
            Fx(fans: 4000, image: 10, mood: 16, rel: {'hayran': 10})),
        _C('Şarkıya yaz', 'İlk satır kendiliğinden geldi: "Pencereyi açtım."',
            Fx(song: 22, mood: 14)),
        _C(
            'Kendine sakla',
            'Bazı zaferler sessiz olur. Kahve o sabah daha iyiydi.',
            Fx(mood: 24, energy: 15)),
      ],
      urgent: true),
  SoloEvent(
      'tk_donus',
      'Tanıdık numara',
      '{ex} başka bir numaradan yazıyor: "Değiştim. Son bir şans."',
      (s) => _ex(s, 5) && s.flags.contains('toksik:${s.ex}'), const [
    _C('Engelle', 'Bir tuş. Düşündüğünden daha hafifti.', Fx(mood: 12),
        flag: 'ex_kapandi'),
    _C('Bir şans ver', 'İlk hafta gerçekten değişmişti.', Fx(mood: 6),
        flag: 'barisma'),
  ]),
];

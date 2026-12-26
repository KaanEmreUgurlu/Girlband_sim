import 'solo_events.dart';
import 'solo_state.dart';

typedef _C = SoloChoice;
bool _never(SoloState s) => false;

/// Ezeli rakibin yıllara yayılan hikâyesi. Sırayla gelirler; zamanı
/// SoloFoe belirler. Lore yazılınca metinler burada değişir.
const List<SoloEvent> kFoeStory = [
  SoloEvent(
      'ezeli_1',
      '{rival} geri döndü',
      'Seçmelerdeki o yüz, şimdi dev bir ekranda. {rival} artık {foegroup} için söylüyor. Sunucu soruyor: "Eski rakibin hakkında ne düşünüyorsun?"',
      _never, [
    _C(
        '"Başarılar dilerim"',
        'Ekranda {rival} bir an durdu. Bu cevabı beklemiyordu.',
        Fx(image: 3, rel: {'rival': 10})),
    _C('"Kim?"', 'Stüdyo güldü. {rival} gülmedi.',
        Fx(fans: 1500, rel: {'rival': -12})),
    _C(
        '"Listede görüşürüz"',
        'Bu cümle iki hayran kitlesinin savaş bayrağı oldu.',
        Fx(fans: 900, mood: 4, rel: {'rival': -3})),
  ]),
  SoloEvent(
      'ezeli_2',
      'Tanıdık nakarat',
      'Radyoda {rival} çalıyor. Nakarat, geçen yıl çöpe attığın demonun aynısı. Birisi o dosyayı ona vermiş.',
      _never, [
    _C('Kanıtları yayınla', 'Dosya tarihleri konuştu. {foegroup} üç gün sustu.',
        Fx(fans: 2200, image: -2, rel: {'rival': -16})),
    _C(
        'Onu ara ve sor',
        '"Bana yeni bir yazardan geldi dediler. Bilmiyordum." Ertesi gün adın şarkının altına eklendi.',
        Fx(song: 6, money: 1500, rel: {'rival': 14})),
    _C('Daha iyisini yaz', 'Sabaha kadar yazdın. Öfke iyi bir ritim tutuyor.',
        Fx(song: 12, energy: -12)),
  ]),
  SoloEvent(
      'ezeli_3',
      'Aynı kulis',
      'Ödül gecesinde iki soyunma odası karışmış. Kapıyı açtın; {rival} aynanın önünde, elleri titriyor.',
      _never, [
    _C('Suyunu uzat', '"Kimseye söyleme" dedi. Söylemedin.',
        Fx(mood: 5, rel: {'rival': 16})),
    _C(
        'Sessizce kapıyı kapat',
        'O gece ikiniz de iyiydiniz. Bir tek siz biliyordunuz nedenini.',
        Fx(rel: {'rival': 5})),
    _C(
        '"Hazır değil misin?" de',
        '{rival} doğruldu, titreme durdu. O gece hayatının en iyi performansını verdi.',
        Fx(charm: 1, rel: {'rival': -12})),
  ]),
  SoloEvent(
      'ezeli_4',
      'Sızan ses kaydı',
      'Bir gazeteci sana {rival} hakkında bir kayıt gönderdi: kendi grubuna bağırıyor. "Yorumunuzla yayınlayalım mı?"',
      _never, [
    _C(
        'Kaydı sil, onu uyar',
        '{rival} uzun süre yazdı, sildi, yazdı. Sonunda tek kelime geldi: "Neden?"',
        Fx(image: 3, rel: {'rival': 20})),
    _C(
        '"Yorumum yok" de',
        'Kayıt yine de çıktı. Sen adının geçmediğine sevindin, biraz da utandın.',
        Fx(mood: -4)),
    _C('Yorum yap', 'Manşet senin cümlendi. {foegroup} bir ay sahneye çıkmadı.',
        Fx(fans: 3500, image: -6, rel: {'rival': -22})),
  ]),
  SoloEvent(
      'ezeli_5',
      'Sahneden düşen yıldız',
      '{rival} konserde sahneden düştü. Haberler ayağının kırıldığını söylüyor. Yerine festivalde senin çıkmanı istiyorlar.',
      _never, [
    _C(
        'Çık, onun şarkısını söyle',
        'Son nakaratta ekranda {rival} vardı, hastane yatağında söylüyordu.',
        Fx(fans: 4000, energy: -12, rel: {'rival': 22})),
    _C(
        'Çık, kendi şarkını söyle',
        'Kalabalık senindi. Çiçek göndermeyi unuttun.',
        Fx(fans: 4500, money: 3000, energy: -12, rel: {'rival': -10})),
    _C(
        'Teklifi reddet, ziyarete git',
        'Alçısını sen imzaladın. En büyük harflerle.',
        Fx(mood: 8, rel: {'rival': 18})),
  ]),
  SoloEvent(
      'ezeli_6',
      'Belgesel',
      'Bir belgesel ekibi sizin rekabetinizi çekiyor. Yönetmen fısıldıyor: "Biraz kavga olsa ne güzel olur."',
      _never, [
    _C(
        'Gerçeği anlat',
        'Seçme günündeki korkunu anlattın. {rival} kendi bölümünde aynı günü anlatmıştı.',
        Fx(image: 5, fans: 2500, rel: {'rival': 12})),
    _C('Rolünü oyna', 'Fragman rekor kırdı. Annelerin bile taraf seçti.',
        Fx(fans: 6000, image: -4, rel: {'rival': -8})),
    _C(
        'Birlikte yönetmeni kandırın',
        'İki saat sahte kavga ettiniz, sonra kahkaha attınız. O sahne belgeselin finali oldu.',
        Fx(fans: 4000, mood: 10, rel: {'rival': 15})),
  ]),
  SoloEvent(
      'ezeli_7',
      'Gece yarısı kapı',
      '{rival} kapında, yağmurdan sırılsıklam. "{foegroup} beni gönderiyor. Gidecek başka yer aklıma gelmedi."',
      _never, [
    _C(
        'İçeri al',
        'Koltukta uyudu. Sabah mutfaktan bir melodi geliyordu, ikinizin de bilmediği.',
        Fx(mood: 8, song: 8, rel: {'rival': 24})),
    _C(
        'Avukatını ara',
        'Bir saatte sözleşmesi kurtuldu. Kapıdan çıkarken bir kez döndü.',
        Fx(money: -1500, image: 3, rel: {'rival': 14})),
    _C(
        '"Yarın konuşuruz" de',
        'Yarın olduğunda kapıda yalnızca ıslak ayak izleri vardı.',
        Fx(mood: -6, rel: {'rival': -14})),
  ]),
  SoloEvent(
      'ezeli_son_dost',
      'Tek mikrofon',
      'Yılların en büyük gecesi. Program: önce {rival}, sonra sen. {rival} kuliste elini uzatıyor: "Ya aynı anda çıksak?"',
      _never, [
    _C(
        'Elini tut, birlikte çıkın',
        'Salon ne olduğunu anlayana kadar ilk nakarat bitmişti. Sonra kimse susmadı.',
        Fx(fans: 7000, image: 8, mood: 20, rel: {'rival': 15}),
        flag: 'ezeli_dost'),
    _C(
        '"Son kez yarışalım" de',
        'İkiniz de güldünüz ve ikiniz de sonuna kadar gittiniz.',
        Fx(fans: 5000, skill: 3, mood: 12, rel: {'rival': 6}),
        flag: 'ezeli_dost'),
  ]),
  SoloEvent(
      'ezeli_son_dusman',
      'Son hesap',
      'Yılların en büyük gecesi. Arka arkaya çıkacaksınız. {rival} yanından geçerken fısıldıyor: "Bugün bitiyor."',
      _never, [
    _C(
        'Hayatının performansını ver',
        'Işıklar söndüğünde {rival} alkışlıyordu. Yavaş yavaş, ama alkışlıyordu.',
        Fx(fans: 6000, energy: -20, mood: 14, rel: {'rival': 12}),
        flag: 'ezeli_bitti'),
    _C(
        '"Hiç başlamamıştı" de',
        'Omzuna dokundun ve sahneye çıktın. Arkana bakmadın.',
        Fx(fans: 3000, image: 6, mood: 10, rel: {'rival': 5}),
        flag: 'ezeli_bitti'),
    _C(
        'Mikrofonunu kapattır',
        'Kazandın. Kimse sana bakmıyordu, herkes ona bakıyordu.',
        Fx(fans: -4000, image: -18, mood: -12, rel: {'rival': -40}),
        flag: 'ezeli_leke'),
  ]),
];

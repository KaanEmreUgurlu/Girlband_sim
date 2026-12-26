import 'solo_career_events.dart' show relationOf;
import 'solo_events.dart';
import 'solo_game.dart' show Persona;
import 'solo_state.dart';

/// Telefon mesajları. Hikâye yazılınca yeni konuşmalar yalnızca buraya eklenir.
///
/// [from]: anne, friend, rival, menajer, grup, uye, sevgili, unlu.
/// Cevabın [MessageReply.next] alanı bir hafta sonra gelecek mesajın anahtarı.
class Message {
  final String key, from, text;
  final bool Function(SoloState)? when;
  final bool follow; // yalnızca bir cevabın devamı olarak gelir
  final List<MessageReply> replies;
  const Message(this.key, this.from, this.text, this.replies,
      {this.when, this.follow = false});
}

/// [fx] içinde 'post' mesajı yazan kişidir.
class MessageReply {
  final String label, answer;
  final Fx fx;
  final Persona? trait;
  final String? next;
  const MessageReply(this.label, this.answer, this.fx, [this.trait, this.next]);
}

typedef _R = MessageReply;
const _asi = Persona.asi, _sadik = Persona.sadik, _hirsli = Persona.hirsli;

bool _car(SoloState s) => s.phase == SoloPhase.kariyer;
bool _young(SoloState s) => !_car(s);
bool _prep(SoloState s) => s.phase == SoloPhase.hazirlik;
bool _known(SoloState s) => !_prep(s);
bool _grp(SoloState s) => _car(s) && s.path != SoloPath.solo;

Message? messageOf(String key) =>
    kMessages.where((m) => m.key == key).firstOrNull;

const List<Message> kMessages = [
  // ── Anne ──
  Message('anne_yemek', 'anne', 'Kuzum dolapta ne var? Doğruyu söyle.', [
    _R(
        'Yarım limon ve umut',
        'Yarın kargoya veriyorum. Kavanozları geri isterim.',
        Fx(mood: 6, rel: {'post': 5}),
        _sadik),
    _R('Çalışıyorum, sonra yazarım', 'Tamam yavrum. Ben buradayım.',
        Fx(rel: {'post': -3}), _hirsli),
    _R('Her şey var! (yalan)', 'Fotoğrafını at o zaman.', Fx(charm: 1), _asi),
  ]),
  Message(
      'anne_ziyaret',
      'anne',
      'Otobüs bileti baktım, cumartesi ucuzmuş. Gelsem ayağına dolaşır mıyım?',
      [
        _R('Hemen al o bileti!', 'Aldım bile. Börek de yolda.',
            Fx(mood: 10, rel: {'post': 8}), _sadik, 'anne_geldi'),
        _R('Bu hafta çok yoğunum', 'Olsun. Haftaya da ucuz olur belki.',
            Fx(mood: -4, rel: {'post': -6}), _hirsli),
      ]),
  Message(
      'anne_geldi',
      'anne',
      'Eve vardım. Yastığının altına bir şey bıraktım, bağırma.',
      [
        _R('Anne bu parayı geri al', 'Banka değilim, annenim. Geri alma yok.',
            Fx(money: 600, mood: 8, rel: {'post': 4}), _sadik),
        _R('Ağladım, teşekkür ederim', 'Ben otobüste ağladım, ödeştik.',
            Fx(money: 600, mood: 12, rel: {'post': 7})),
      ],
      follow: true),
  Message('anne_komsu', 'anne',
      'Komşunun kızı da şarkıcı olacakmış. "Yolunu sorsun" dedim, kızdın mı?', [
    _R(
        'Numaramı ver, yardım ederim',
        'Biliyordum. Bütün apartman biliyor artık.',
        Fx(image: 3, rel: {'post': 5}),
        _sadik),
    _R('Rakip istemiyorum', 'Kız dokuz yaşında yavrum.',
        Fx(mood: 3, rel: {'post': -2}), _hirsli),
    _R('Ona kaçmasını söyle', 'Söyledim, daha çok istedi. Sen de öyleydin.',
        Fx(mood: 6, rel: {'post': 2}), _asi),
  ]),
  // ── Eski dost ──
  Message(
      'dost_taklit',
      'friend',
      'Kafede bir çocuk senin sesini taklit etti. Senden iyi değildi, merak etme.',
      [
        _R('İmzalı peçete yolluyorum', 'Çerçeveletti. Şaka değil.',
            Fx(fans: 60, mood: 5, rel: {'post': 5}), _sadik),
        _R('"Henüz" demedin, not aldım', 'Ha ha, yine o bakışın geldi gözüme.',
            Fx(charm: 1, rel: {'post': 2}), _hirsli),
      ],
      when: _known),
  Message(
      'dost_dugun',
      'friend',
      'Otur. Evleniyorum. Şahidim olur musun? Tarih, senin en yoğun haftan.',
      [
        _R(
            'Neresi olursa olsun gelirim',
            'Biliyordum ama sormam lazımdı. AĞLIYORUM.',
            Fx(mood: 10, rel: {'post': 14}),
            _sadik,
            'dost_dugun2'),
        _R('Menajere sormam lazım', 'Tamam... Sorarsın.',
            Fx(mood: -4, rel: {'post': -10}), _hirsli, 'dost_dugun2'),
      ],
      when: _sung),
  Message(
      'dost_dugun2',
      'friend',
      'Düğün bitti, ayakkabılarım elimde yürüyorum. Bir şarkı mırıldandım, seninkiydi.',
      [
        _R('Ses kaydını at', 'Attım. Sakın yayınlama. Tamam, yayınla.',
            Fx(mood: 8, fans: 200, rel: {'post': 6}), _sadik),
        _R('Hediyen kapıda', 'BU BİR KAHVE MAKİNESİ Mİ?',
            Fx(money: -800, mood: 6, rel: {'post': 9})),
      ],
      follow: true),
  Message(
      'dost_borc',
      'friend',
      'Bunu yazmak zor. Kirayı denkleştiremedim. Bin lira var mı?',
      [
        _R(
            'Hesabına geçti, konuşmayalım bile',
            'Konuşacağız. Bir gün ben de sana.',
            Fx(money: -1000, rel: {'post': 12}),
            _sadik),
        _R('Ben de sıkışığım', 'Anladım. Yine de yazdığıma sevindim.',
            Fx(mood: -3, rel: {'post': -4})),
      ],
      when: _notBroke),
  // ── Rakip ──
  Message(
      'rakip_erken',
      'rival',
      'Dersini camdan izledim. Fena değilsin. "Fena" kısmına takılma.',
      [
        _R(
            'Sen de fena değilsin. Bu kısma takıl',
            'Ekran görüntüsü aldım. Delil.',
            Fx(charm: 2, rel: {'post': 5}),
            _asi),
        _R('Birlikte çalışalım mı?', 'Saat altı. Geç kalırsan başlarım.',
            Fx(energy: -6, skill: 2, rel: {'post': 9}), _sadik),
        _R('Seni geçince yazarım', 'Uzun süre haberleşemeyeceğiz demek.',
            Fx(mood: 4, rel: {'post': -4}), _hirsli),
      ],
      when: _young),
  Message('rakip_gece', 'rival',
      'Uyuyamadım. Sen de bazen "Ya olmazsa" diye düşünüyor musun?', [
    _R('Her gece. Kimseye söyleme', 'Söylemem. Sen de benimkini söyleme.',
        Fx(mood: 6, fear: -5, rel: {'post': 10}), _sadik),
    _R('Hayır', 'Yalan söylerken nokta koyuyorsun.', Fx(rel: {'post': -3}),
        _hirsli),
  ]),
  // ── Menajer ──
  Message('menajer_saat', 'menajer',
      'Yarın 05.30. Neden diye sorma, güneş ışığı ücretsiz.', [
    _R('Hazırım', 'İşte bu yüzden seni seviyorlar.',
        Fx(energy: -8, rel: {'post': 6}), _sadik),
    _R('05.30 diye bir saat yok', 'Var. Kapındayım.',
        Fx(mood: 4, rel: {'post': -5}), _asi),
    _R('Işık bende olacaksa gelirim', 'Pazarlık mı bu? Tamam, ilk kare senin.',
        Fx(fans: 250, energy: -8, rel: {'post': 1, 'all': -2}), _hirsli),
  ]),
  Message('menajer_sil', 'menajer',
      'Dün geceki paylaşımı sil. Marka aradı. İki kere.', [
    _R('Sildim', 'Teşekkürler. Bir kriz eksik.',
        Fx(fans: -80, rel: {'post': 6}), _sadik),
    _R('Silmiyorum, doğruydu', 'Umarım kiran da doğru zamanda ödenir.',
        Fx(fans: 700, image: -4, rel: {'post': -9}), _asi),
  ], when: _watched),
  Message('menajer_plan', 'menajer',
      'Beş yıl sonra kendini nerede görüyorsun? Form dolduruyorum, kısa yaz.', [
    _R('Aynı grupta, daha büyük sahnede', 'Yazdım. Güzel cevap.',
        Fx(rel: {'post': 4, 'all': 2}), _sadik),
    _R('Senin koltuğunda', 'Formda öyle bir kutu yok.',
        Fx(charm: 2, rel: {'post': -3}), _hirsli),
    _R('Denizde', 'Ben de.', Fx(mood: 7), _asi),
  ]),
  // ── Grup sohbeti ──
  Message('grup_kurabiye', 'grup',
      'Dolaptaki son kurabiyeyi alan itiraf etsin. Kamera kaydı var.', [
    _R('Bendim, yenisini yaptım', 'Tuzluymuş ama affedildin.',
        Fx(money: -60, mood: 4, rel: {'all': 4}), _sadik),
    _R('Kamera yok, blöf yapıyorsunuz', 'Kahretsin.',
        Fx(charm: 1, mood: 5, rel: {'all': 1}), _asi),
    _R('Daha önemli işlerimiz var', '(Görüldü)', Fx(rel: {'all': -4}), _hirsli),
  ]),
  Message('grup_kacis', 'grup',
      'Bu gece çatıdan kaçıp denize gidiyoruz. Menajere söyleyen yüzmez.', [
    _R('Havlular bende', 'Saat üçte su buz gibiydi. En iyi gece.',
        Fx(energy: -10, mood: 14, rel: {'all': 7, 'menajer': -3}), _asi),
    _R('Yarın kayıt var, uyuyun', 'Uyuduk. Pek konuşmadık.',
        Fx(energy: 6, rel: {'all': -4, 'menajer': 4}), _hirsli),
    _R('Gelirim ama birde döneriz', 'İkide döndük. Sayılır.',
        Fx(energy: -4, mood: 8, rel: {'all': 5}), _sadik),
  ]),
  Message(
      'grup_ad',
      'grup',
      'Sohbetin adını değiştiriyoruz. Oylama: "Beş Uykusuz" mu, "Terli Yıldızlar" mı?',
      [
        _R('Beş Uykusuz', 'Oy birliği. Kimse uyumuyordu zaten.',
            Fx(mood: 5, rel: {'all': 3}), _sadik),
        _R('"Ben ve Dört Kişi"', 'Gruptan çıkarıldın. Şaka. Geri alındın.',
            Fx(charm: 1, mood: 5, rel: {'all': -1}), _hirsli),
      ]),
  // ── Bir üye ──
  Message('uye_ses', 'uye', 'Bugün nakaratta sesim çatladı. Herkes duydu mu?', [
    _R(
        'Ben duymadım, yarın beraber çalışalım',
        'Yalancısın ama teşekkür ederim.',
        Fx(energy: -5, rel: {'post': 10}),
        _sadik),
    _R('Duydum. İstersen o bölümü ben söylerim', 'Vay. Peki.',
        Fx(rel: {'post': -9}), _hirsli),
    _R('Çatlaklardan ışık girer', 'Bunu bileğime yazacağım.',
        Fx(charm: 1, rel: {'post': 6}), _asi),
  ]),
  Message(
      'uye_sir', 'uye', 'Bunu kimseye söyleme. Başka bir şirket bana yazdı.', [
    _R(
        'Sırrın bende. Ne istiyorsun?',
        'Kalmak galiba. Birinin sormasını bekliyordum.',
        Fx(lead: 4, rel: {'post': 12}),
        _sadik,
        'uye_kaldi'),
    _R('Menajer bilmeli', 'Sana yazdığıma pişman oldum.',
        Fx(rel: {'post': -14, 'menajer': 8}), _hirsli),
    _R('Git, dünyayı yak', 'Ha! Gitmiyorum. Ama iyi geldi.',
        Fx(mood: 4, rel: {'post': 5}), _asi),
  ]),
  Message(
      'uye_kaldi',
      'uye',
      'Bu hafta bir karar verdik galiba. Hepimiz buradayız. Kahveler benden.',
      [
        _R('Şekersiz', 'Biliyorum. Yıllardır biliyorum.',
            Fx(mood: 8, rel: {'all': 5}), _sadik),
        _R('Çift shot, yarın provayı uçuralım', 'Hah, işte bizim yıldız.',
            Fx(energy: 8, rel: {'all': 2}), _hirsli),
      ],
      follow: true),
  Message(
      'uye_fark', 'uye', 'Klipte bana altı saniye düşmüş. Sana kırk. Saydım.', [
    _R('Bir sonrakinde yer değiştirelim', 'Ciddi misin? Tamam. TAMAM!',
        Fx(fans: -60, rel: {'post': 13}), _sadik),
    _R('Kurguyu ben yapmadım', 'Doğru. Sadece saydım.', Fx(rel: {'post': -5})),
    _R('Kırkı da hak ettim', 'Mesaj alındı.', Fx(charm: 1, rel: {'post': -12}),
        _hirsli),
  ], when: _sung),
  // ── Sevgili ──
  Message('ask_ozlem', 'sevgili',
      'Televizyonda seni gördüm. Ekranı öptüm, tozluymuş.', [
    _R('Cuma gecem senin', 'Takvime yazdım. Kalın kalemle.',
        Fx(mood: 10, rel: {'post': 9}), _sadik),
    _R('Turne bitsin, söz', 'Söz defterin doldu biliyor musun?',
        Fx(rel: {'post': -5}), _hirsli),
    _R('Ekranı sil, canlı geliyorum', 'Kapıyı açık bırakıyorum.',
        Fx(energy: -8, mood: 12, rel: {'post': 11}), _asi),
  ], when: _car),
  Message('ask_haber', 'sevgili',
      'Magazinde "yalnız görüldü" yazmışlar. Ben yanındaydım. Kesmişler.', [
    _R('Yarın el ele çıkalım', 'Emin misin? Eminsin. Peki!',
        Fx(fans: 300, mood: 6, rel: {'post': 10, 'hayran': -3}), _asi),
    _R('Böylesi daha rahat', 'Senin için. Belki.',
        Fx(image: 2, rel: {'post': -6}), _hirsli),
  ], when: _famous),
  // ── Ünlü çevre ──
  Message('unlu_parti', 'unlu',
      'Bu gece çatıda küçük bir davet. "Küçük" derken iki yüz kişi.', [
    _R('Geliyorum', 'Fotoğrafların sabaha her yerdeydi.',
        Fx(energy: -10, fans: 450, rel: {'post': 7}), _hirsli),
    _R('Bu gece grubumla kalacağım', 'Tatlı. Sıkıcı ama tatlı.',
        Fx(mood: 4, rel: {'post': -3, 'all': 4}), _sadik),
    _R('Gelirim ama terlikle', 'Terliğin gündem oldu.',
        Fx(energy: -8, fans: 600, image: -2, rel: {'post': 5}), _asi),
  ]),
  Message('unlu_iyilik', 'unlu',
      'Ufak bir rica: yeni videomu paylaşır mısın? Adını da andım.', [
    _R('Hemen', 'Borçlandım, unutmam.', Fx(fans: 150, rel: {'post': 9}),
        _sadik),
    _R('Karşılığında ne var?', 'Ooo. Bir sonraki videoda sen varsın.',
        Fx(fans: 500, rel: {'post': 1}), _hirsli),
    _R('Önce izleyeyim', 'Dürüstsün. Alışık değilim.',
        Fx(image: 2, rel: {'post': 2}), _asi),
  ]),
  // ── Kurs günleri ──
  Message('kurs_hoca', 'friend',
      'Hoca bugün senin adını iki kere söyledi. Saydım.', [
    _R('İyi anlamda mı?', 'Birinde evet.', Fx(mood: 4, rel: {'post': 4})),
    _R('Üçe çıkaracağım', 'Hırsını sevsinler.',
        Fx(charm: 1, rel: {'post': 2}), _hirsli),
  ], when: _prep),
  Message('kurs_masraf', 'anne',
      'Kurs nasıl gidiyor? Parası yetiyor mu, doğru söyle.', [
    _R('Yetiyor, merak etme', 'Aferin. Yine de bir şeyler yolladım.',
        Fx(money: 200, rel: {'post': 3}), _sadik),
    _R('Zor ama değiyor', 'Sesin iyi geliyor. Demek değiyor.',
        Fx(mood: 7, rel: {'post': 5})),
  ], when: _prep),
  Message('kurs_sira', 'rival', 'Yarınki derste ön sıra benim. Haberin olsun.', [
    _R('Erken gelen alır', 'Kapıda yatarım, görürsün.',
        Fx(mood: 4, rel: {'post': 2}), _asi),
    _R('Senin olsun, arkadan da görülürüm', 'Bunu düşüneceğim.',
        Fx(charm: 2, rel: {'post': 3})),
  ], when: _prep),
  // ── Büyük günler ──
  Message(
      'grup_yorgun',
      'grup',
      'Oylama: menajerden bir hafta izin isteyelim mi? Dört evet var.',
      [
        _R('Ben konuşurum', 'Üç gün aldın. Kahramansın.',
            Fx(energy: 14, lead: 5, rel: {'all': 7, 'menajer': -5}), _sadik),
        _R('Hayır, zirveye az kaldı', 'Zirve hep az kalıyor.',
            Fx(rel: {'all': -7, 'menajer': 6}), _hirsli),
        _R('İzin istemeyelim, gidelim', 'Telefonlar kapandı. Deniz açıktı.',
            Fx(energy: 18, image: -3, rel: {'all': 8, 'menajer': -12}), _asi),
      ],
      when: _tired),
  Message(
      'menajer_kutla',
      'menajer',
      'Rakamlara baktım. Sonra bir daha baktım. Sen de bak.',
      [
        _R('Hepimizin başarısı', 'Bunu söyleyeceğini biliyordum.',
            Fx(mood: 6, rel: {'all': 5, 'post': 3}), _sadik),
        _R('Maaşıma da bakalım mı?', 'Kahveni bitir, konuşuruz.',
            Fx(money: 2500, rel: {'post': -3}), _hirsli),
      ],
      when: _hit),
];

bool _notBroke(SoloState s) => s.money > 1800 && relationOf(s, 'friend') > 25;
bool _tired(SoloState s) => _grp(s) && s.energy < 45;
bool _sung(SoloState s) => _car(s) && s.songs.isNotEmpty;
bool _watched(SoloState s) => _car(s) && s.fans >= 5000;
bool _famous(SoloState s) => _car(s) && s.fans >= 50000;
bool _hit(SoloState s) => _car(s) && s.songs.any((x) => x.position <= 5);

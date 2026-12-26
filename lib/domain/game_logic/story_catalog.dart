import '../../data/database/app_database.dart';
import 'event_engine.dart';
import 'perks.dart';

class StoryChoice {
  final String label, outcome;
  final EventEffect effect;
  final String? next; // null: hikâye biter
  final Perk? perk;
  final int bond; // ikili hikâyede iki üyenin kimyası
  const StoryChoice(this.label, this.outcome, this.effect,
      {this.next, this.perk, this.bond = 0});
}

class StoryNode {
  final String title, text;
  final List<StoryChoice> choices;
  const StoryNode(this.title, this.text, this.choices);
}

class Story {
  final String key, title;
  final bool pair;
  final bool Function(
      ({PlayerIdol idol, GeneratedCharacter char, String position})) fits;
  final Map<String, StoryNode> nodes; // ilk anahtar başlangıçtır
  const Story(this.key, this.title, this.fits, this.nodes, {this.pair = false});
}

typedef _E = EventEffect;
typedef _C = StoryChoice;
typedef _N = StoryNode;

String storyEventType(String key, String node) => 'story:$key:$node';
(String, String)? parseStoryType(String type) {
  final p = type.split(':');
  if (p.length != 3 || p[0] != 'story') return null;
  return storyOf(p[1])?.nodes.containsKey(p[2]) ?? false ? (p[1], p[2]) : null;
}

Story? storyOf(String key) => kStories.where((s) => s.key == key).firstOrNull;

String fillNames(String s, String name, String? other) =>
    s.replaceAll('{name}', name).replaceAll('{other}', other ?? 'arkadaşı');

/// Her düğümde en az bir bedava seçim vardır (testle denetlenir).
final List<Story> kStories = [
  Story('ses_kaybi', 'Kısılan Ses', (m) => m.idol.fatigue >= 25, const {
    '1': _N(
        'Sabah provası',
        '{name} sabah provasında yüksek notaya çıkamadı. "Bir şey yok" diyor ama sesi çatallı.',
        [
          _C(
              'Doktora götür',
              'Doktor ses tellerinde yorgunluk buldu. {name} erken fark edildiği için şanslı.',
              _E(money: -2500, moodTarget: 4, loyaltyTarget: 4),
              next: '2a'),
          _C(
              'Bir hafta sustur',
              '{name} not kâğıtlarıyla konuşmaya başladı. Yatakhanede herkes buna çok güldü.',
              _E(moodAll: 2),
              next: '2a'),
          _C(
              'Provaya devam',
              '{name} dişini sıktı ama akşam sesi iyice kısıldı.',
              _E(moodTarget: -8, loyaltyTarget: -4),
              next: '2b'),
        ]),
    '2a': _N(
        'Sessiz günler',
        'Dinlenmek iyi geldi ama {name} yerinin dolacağından korkuyor. Geceleri uyuyamıyor.',
        [
          _C(
              '"Yerin garanti" de',
              '{name} rahat bir nefes aldı ve ilk kez deliksiz uyudu.',
              _E(moodTarget: 10, loyaltyTarget: 6),
              next: '3'),
          _C(
              'Şan koçu tut',
              'Koç, {name} için yeni bir nefes tekniği hazırladı.',
              _E(money: -4000, moodTarget: 6),
              next: '3'),
        ]),
    '2b': _N('Sahnede kriz',
        'Küçük bir canlı yayında {name} nakaratta sustu. Video yayılıyor.', [
      _C('Gerçeği açıkla', 'Fanlar geçmiş olsun mesajları yağdırdı.',
          _E(reputation: 3, moodTarget: 6, followers: 3000),
          next: '3'),
      _C(
          '"Teknik arıza" de',
          'Kimse pek inanmadı. {name} yalnız kaldığını hissetti.',
          _E(reputation: -3, moodTarget: -6),
          next: '3'),
    ]),
    '3': _N(
        'Dönüş',
        '{name} yeniden mikrofonun başında. Eskisi gibi zorlamak yerine yeni bir ses rengi buldu.',
        [
          _C(
              'Yeni rengini kullan',
              'Stüdyoda herkes sustu ve dinledi. {name} artık bambaşka söylüyor.',
              _E(moodTarget: 8),
              perk: Perk.altinSes),
          _C('Acele etme, dinlensin', '{name} kendine bakmayı öğrendi.',
              _E(moodTarget: 6, loyaltyTarget: 6),
              perk: Perk.dayanikli),
        ]),
  }),
  Story('aile', 'Evden Gelen Telefon', (m) => m.idol.loyalty < 80, const {
    '1': _N('Annesi arıyor',
        '{name} telefonda sessizce ağlıyor. Ailesi okula dönmesini istiyor.', [
      _C(
          'Aileyi ajansa davet et',
          'Annesi binayı gezdi, yatakhaneye dolma bıraktı.',
          _E(moodTarget: 6, loyaltyTarget: 6),
          next: '2a'),
      _C('Karışma', '{name} meseleyi tek başına çözmeye çalıştı.',
          _E(moodTarget: -5, loyaltyTarget: -3),
          next: '2b'),
    ]),
    '2a': _N('Bir şart',
        'Ailesi razı ama bir şartları var: {name} derslerini de bitirecek.', [
      _C('Özel öğretmen ayarla', 'Yatakhanenin mutfağı akşamları sınıfa döndü.',
          _E(money: -3500, loyaltyTarget: 8),
          next: '3'),
      _C(
          'Program yap, kendi çalışsın',
          '{name} kulisten ders notlarıyla çıkmaya başladı.',
          _E(moodTarget: 2, loyaltyTarget: 4),
          next: '3'),
    ]),
    '2b': _N('Bavul', '{name} bavulunu topladı. "Belki de haklılar" diyor.', [
      _C('Oturup dinle', 'Üç saat konuştunuz. Bavul dolaba geri döndü.',
          _E(moodTarget: 8, loyaltyTarget: 8),
          next: '3'),
      _C('Kararı ona bırak', 'Kaldı ama gözü hep kapıda.',
          _E(moodTarget: -4, loyaltyTarget: -6),
          next: '3'),
    ]),
    '3': _N(
        'Ön sıra',
        'Ailesi ilk kez konser salonunda, en ön sırada. {name} onları görünce durdu.',
        [
          _C(
              'Şarkıyı onlara adasın',
              'Babası ayağa kalkıp alkışladı. Salonda kuru göz kalmadı.',
              _E(moodTarget: 12, followers: 5000, reputation: 2),
              perk: Perk.huzur),
          _C('Kuliste buluştur', 'Kapıyı kapattın. O an yalnızca onlarındı.',
              _E(moodTarget: 10, loyaltyTarget: 10),
              perk: Perk.huzur),
        ]),
  }),
  Story('gizli_besteci', 'Mor Defter', (m) => m.char.openness >= 50, const {
    '1': _N(
        'Kayıp defter',
        'Stüdyoda mor bir defter bulundu. İçi şarkı sözleriyle dolu; yazı {name} üyesine ait.',
        [
          _C(
              'Defteri gizlice geri ver',
              '{name} kızardı: "Okudun mu? Lütfen kimseye söyleme."',
              _E(loyaltyTarget: 6),
              next: '2a'),
          _C('Herkese oku', 'Grup bayıldı ama {name} odasına kapandı.',
              _E(moodTarget: -8, chemistryAll: 1),
              next: '2b'),
        ]),
    '2a': _N(
        'İlk demo',
        '{name} gece yarısı kapını çaldı. Elinde telefonla kaydedilmiş bir demo var.',
        [
          _C('Stüdyoyu aç', 'Sabaha kadar çalıştınız. Demo artık bir şarkı.',
              _E(moodTarget: 10),
              next: '3'),
          _C(
              'Tanınmış prodüktöre götür',
              'Prodüktör iki kez dinledi: "Bunu kim yazdı?"',
              _E(money: -5000, moodTarget: 8, reputation: 2),
              next: '3'),
        ]),
    '2b': _N(
        'Kapalı kapı',
        '{name} iki gündür konuşmuyor. Kapının altından bir not attı: "Onlar benimdi."',
        [
          _C('Özür dile', 'Kapı aralandı. Bu bir başlangıç.',
              _E(moodTarget: 8, loyaltyTarget: 4),
              next: '3'),
          _C('Grup topluca özür dilesin', 'Altı kişi kapıda pasta ile bekledi.',
              _E(moodTarget: 6, chemistryAll: 2),
              next: '3'),
        ]),
    '3': _N(
        'İmza', 'Şarkı hazır. {name} adının yazılıp yazılmayacağını soruyor.', [
      _C(
          'Adını kocaman yaz',
          '"Söz ve müzik: {name}." Fanlar bunu dövme bile yaptırdı.',
          _E(moodTarget: 10, followers: 6000),
          perk: Perk.besteci),
      _C(
          'Takma ad kullansın',
          'Gizemli bestecinin kim olduğu haftalarca konuşuldu.',
          _E(followers: 9000, moodTarget: 4),
          perk: Perk.besteci),
    ]),
  }),
  Story('eski_dost', 'Karşı Kulis', (m) => m.char.extraversion >= 40, const {
    '1': _N(
        'Tanıdık yüz',
        '{name}, Neon Kuğu\'nun yeni üyesini görünce dondu. İkisi çocukluk arkadaşıymış.',
        [
          _C(
              'Buluşmalarına izin ver',
              'Saatlerce konuştular. Birileri uzaktan fotoğraf çekti.',
              _E(moodTarget: 8),
              next: '2a'),
          _C(
              'Mesafeli kalsın',
              '{name} başını eğip geçti. Arkadaşı arkasından baktı.',
              _E(moodTarget: -6),
              next: '2b'),
        ]),
    '2a': _N(
        'Fotoğraf',
        '"Rakip gruplar gizlice buluştu!" haberi her yerde. Fanlar ikiye bölündü.',
        [
          _C(
              'Dostluğu sahiplen',
              '"On yıllık dostuz" paylaşımı rekor beğeni aldı.',
              _E(reputation: 3, followers: 8000, moodTarget: 6),
              next: '3'),
          _C('Sessiz kal', 'Dedikodu birkaç gün sürdü, sonra söndü.',
              _E(scandalHeat: 6),
              next: '3'),
        ]),
    '2b': _N(
        'Mektup',
        'Arkadaşından bir mektup geldi: "Seni sahnede her gördüğümde gurur duyuyorum."',
        [
          _C('Cevap yazsın', '{name} dört sayfa yazdı, ikisini yırttı.',
              _E(moodTarget: 9),
              next: '3'),
          _C(
              'Mektubu sakla',
              '{name} bir hafta sonra mektubu çekmecende buldu.',
              _E(moodTarget: -8, loyaltyTarget: -8),
              next: '3'),
        ]),
    '3': _N(
        'Aynı sahne',
        'Bir ödül gecesinde iki grup aynı sahnede. Sunucu {name} ile arkadaşını yan yana getirdi.',
        [
          _C(
              'Birlikte dans etsinler',
              'İki dakikalık doğaçlama gecenin en çok izlenen anı oldu.',
              _E(followers: 12000, reputation: 3, moodTarget: 8),
              perk: Perk.sahne),
          _C('Sıcak bir selam yeter', 'Kısa bir kucaklaşma, uzun bir alkış.',
              _E(reputation: 2, moodTarget: 8),
              perk: Perk.fanDostu),
        ]),
  }),
  Story('liderlik', 'Kaptan Kim?', (m) => m.position == 'leader', const {
    '1': _N(
        'Bölünen oda',
        'Üyeler yeni dansı beğenmedi ama lider {name} ısrar ediyor. Odada iki taraf var.',
        [
          _C(
              'Liderin arkasında dur',
              'Prova sürdü ama kimse şarkı aralarında konuşmadı.',
              _E(loyaltyTarget: 5, chemistryAll: -2),
              next: '2b'),
          _C('Oylama yap', 'Oylama 3-3 bitti. En azından herkes konuştu.',
              _E(moodTarget: -3, chemistryAll: 1),
              next: '2a'),
        ]),
    '2a': _N('Yorgun lider',
        '{name} sana geldi: "Belki de lider ben olmamalıyım."', [
      _C('Neden seçtiğini anlat', '{name} dinledi. Defterine bir şey not etti.',
          _E(moodTarget: 9, loyaltyTarget: 6),
          next: '3'),
      _C('Yükü paylaştır', 'Her üye bir işin sorumlusu oldu. {name} hafifledi.',
          _E(moodTarget: 5, chemistryAll: 3),
          next: '3'),
    ]),
    '2b': _N('Boş prova', 'Salı günü provaya yalnızca {name} geldi.', [
      _C(
          'Herkesi topla, konuşsunlar',
          'İki saat bağırış, bir saat gülüşme. Sonunda pizza.',
          _E(chemistryAll: 3, moodAll: 2),
          next: '3'),
      _C('Ceza ver', 'Herkes provaya geldi. Yüzler asık.',
          _E(chemistryAll: -3, moodAll: -4),
          next: '3'),
    ]),
    '3': _N('Sahne öncesi',
        'Sahneye beş dakika var. {name} herkesi çember yaptı ve sana baktı.', [
      _C(
          'Sözü ona bırak',
          '"Birlikte düşeriz, birlikte kalkarız." Sahne o gece başkaydı.',
          _E(chemistryAll: 5, moodAll: 4),
          perk: Perk.huzur),
      _C('Çembere sen de katıl', 'Yedi el üst üste. Kimse o anı unutmadı.',
          _E(chemistryAll: 3, loyaltyAll: 3),
          perk: Perk.dayanikli),
    ]),
  }),
  Story('sahne_korkusu', 'Işıklar Yanınca',
      (m) => m.char.neuroticism >= 45, const {
    '1': _N('Titreyen eller',
        'Sahneye çıkmadan önce {name} ellerini saklıyor. Titriyorlar.', [
      _C(
          'Elini tut, birlikte nefes alın',
          'Dört say, tut, dört say, bırak. Titreme azaldı.',
          _E(moodTarget: 6, loyaltyTarget: 5),
          next: '2a'),
      _C('"Alışırsın" de', '{name} başını salladı ama sahnede adımını şaşırdı.',
          _E(moodTarget: -7),
          next: '2b'),
    ]),
    '2a': _N('Küçük adımlar',
        '{name} boş salonda tek başına prova yapmak istiyor.', [
      _C(
          'En arkadan izle',
          'Şarkı bitince arkadan tek kişilik alkış geldi. {name} güldü.',
          _E(moodTarget: 8),
          next: '3'),
      _C('Uzmanla görüştür', 'Üç seans sonra {name} kendi yöntemini buldu.',
          _E(money: -3000, moodTarget: 10),
          next: '3'),
    ]),
    '2b': _N('Donma',
        'Canlı yayında {name} on saniye kıpırdamadı. Kulise koşarak indi.', [
      _C(
          'Arkasından git',
          'Merdivende oturdunuz. "Ben de korkuyorum bazen" dedin.',
          _E(moodTarget: 9, loyaltyTarget: 6),
          next: '3'),
      _C(
          'Fanlara sor: siz ne yapıyorsunuz?',
          'Binlerce kişi kendi korkusunu yazdı. {name} hepsini okudu.',
          _E(followers: 5000, moodTarget: 7),
          next: '3'),
    ]),
    '3': _N(
        'Büyük gece',
        'Salon dolu. {name} perdenin arkasında gözlerini kapattı, sonra sana baktı.',
        [
          _C(
              '"Hazırsın" de',
              'Işıklar yandı ve {name} ilk kez seyircinin gözünün içine baktı.',
              _E(moodTarget: 12, followers: 4000),
              perk: Perk.sahne),
          _C('İlk şarkıda arkada dursun',
              'İkinci şarkıda kendiliğinden öne çıktı.', _E(moodTarget: 9),
              perk: Perk.huzur),
        ]),
  }),
  Story('kus_ikili', 'Küs İkili', (m) => true, pair: true, const {
    '1': _N(
        'Kırık kupa',
        '{name} ile {other} konuşmuyor. Her şey kırılan bir kupayla başlamış.',
        [
          _C('Aynı odaya ver', 'İlk gece araya valizlerden duvar ördüler.',
              _E(),
              next: '2a', bond: 4),
          _C('Zamana bırak', 'Sessizlik diğerlerine de bulaştı.',
              _E(moodAll: -2),
              next: '2b', bond: -4),
        ]),
    '2a': _N('Duvarın ardı',
        'Gece {other} valizlerin üstünden bir çikolata uzattı.', [
      _C('Görmemiş gibi yap', 'Sabah duvarda bir valiz eksikti.',
          _E(moodTarget: 5),
          next: '3', bond: 8),
      _C('İkisine bir düet ver', 'Aynı mikrofona eğilmek zorunda kaldılar.',
          _E(moodTarget: 3),
          next: '3', bond: 7),
    ]),
    '2b': _N('Prova kavgası',
        '{name} dansta {other} üyesinin ayağına bastı. "Bilerek yaptın!"', [
      _C(
          'İkisini de dinle',
          'Meğer kupa, {other} üyesinin ninesinden kalmaymış. {name} bilmiyordu.',
          _E(),
          next: '3',
          bond: 8),
      _C('Yerlerini değiştir', 'Sorun çözülmedi, yalnızca uzaklaştı.',
          _E(moodTarget: -3),
          next: '3', bond: -2),
    ]),
    '3': _N(
        'Yeni kupa',
        '{name} internetten aynı kupayı aramış, bulamamış. Kendisi boyamış; biraz yamuk.',
        [
          _C(
              'Hediyeyi akşam yemeğinde versin',
              '{other} kupaya sarılıp ağladı. Artık o yamuk kupadan başkasını kullanmıyor.',
              _E(moodAll: 4, chemistryAll: 2),
              perk: Perk.huzur,
              bond: 20),
          _C(
              'Videoya çek',
              'Fanlar yamuk kupanın kopyasını yaptı. İkili bir efsane doğdu.',
              _E(followers: 9000, moodTarget: 3),
              perk: Perk.fanDostu,
              bond: 12),
        ]),
  }),
  Story('solo', 'Tek Kişilik Işık',
      (m) => m.char.startingFame + m.idol.popularityBonus >= 55, const {
    '1': _N(
        'Gizli teklif',
        'Büyük bir yapımcı {name} için solo albüm teklif etti. {name} bunu sana kendisi anlattı.',
        [
          _C(
              'Dürüstlüğü için teşekkür et',
              '{name}: "Grubu bırakmak istemiyorum. Ama denemek istiyorum."',
              _E(loyaltyTarget: 8, moodTarget: 4),
              next: '2a'),
          _C(
              'Teklifi reddet',
              '{name} başını salladı ama gözlerinin içi söndü.',
              _E(moodTarget: -9, loyaltyTarget: -6),
              next: '2b'),
        ]),
    '2a': _N('Bir şarkı',
        'Orta yol: tek bir solo şarkı. Ama diğer üyeler henüz bilmiyor.', [
      _C(
          'Gruba birlikte söyleyin',
          'Kısa bir sessizlik, sonra alkış. "Arka vokal benim!"',
          _E(chemistryAll: 2, moodTarget: 6),
          next: '3'),
      _C('Önce kaydet, sonra söyle', 'Haberi internetten öğrendiler.',
          _E(chemistryAll: -4, followers: 6000),
          next: '3'),
    ]),
    '2b': _N(
        'Pencere kenarı',
        '{name} provada geri planda durmaya başladı. Enerjisi grubu da düşürüyor.',
        [
          _C(
              'Fikrini değiştir, izin ver',
              '"Gerçekten mi?" {name} seni havaya kaldırmaya çalıştı.',
              _E(moodTarget: 14, loyaltyTarget: 8),
              next: '3'),
          _C('Grupta solo bölüm ver',
              'Konserde iki dakika yalnızca {name} için.', _E(moodTarget: 8),
              next: '3'),
        ]),
    '3': _N(
        'Perde',
        'Sahnede tek ışık, tek mikrofon. Kuliste bütün grup {name} için bekliyor.',
        [
          _C(
              'Finalde grubu sahneye çağır',
              'Son nakaratı birlikte söylediler. Salon yıkıldı.',
              _E(followers: 10000, chemistryAll: 3, moodAll: 3),
              perk: Perk.sahne),
          _C(
              'Bu gece onun olsun',
              '{name} için unutulmaz bir gece. Ertesi sabah provaya ilk o geldi.',
              _E(followers: 14000, moodTarget: 10, loyaltyTarget: 6),
              perk: Perk.sahne),
        ]),
  }),
];

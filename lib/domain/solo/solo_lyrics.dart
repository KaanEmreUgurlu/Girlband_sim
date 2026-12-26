/// Söz defteri. Her tema: 3 giriş, 3 nakarat (akılda kalıcı, şiirsel,
/// iddialı), 2 rap ve 2 köprü. Sözlerin tamamı özgündür.
class SongTheme {
  final String key, label, hint;
  final List<String> verse, chorus, rap, bridge, words;
  const SongTheme(this.key, this.label, this.hint,
      {required this.verse,
      required this.chorus,
      required this.rap,
      required this.bridge,
      required this.words});
}

class SongStyle {
  final String key, label, hint;
  final int quality, drift; // ayda düşülen sıra
  final double scandal, fans;
  const SongStyle(this.key, this.label, this.hint, this.quality, this.drift,
      this.scandal, this.fans);
}

const List<String> kHookLabels = ['Akılda kalıcı', 'Şiirsel', 'İddialı'];

const List<SongStyle> kStyles = [
  SongStyle('guvenli', 'Güvenli', 'Sürpriz yok, uzun süre çalar', 0, 2, 0, 1),
  SongStyle('duygusal', 'Duygusal', 'Hayranların kalbine yazar', 1, 2, .02, 1),
  SongStyle('nostaljik', 'Nostaljik', 'Listede en uzun kalan', 0, 1, .02, .9),
  SongStyle('cesur', 'Cesur', 'Büyük nakarat, biraz tartışma', 3, 3, .12, 1.1),
  SongStyle(
      'viral', 'Viral', 'Bir haftada her yerde, sonra yok', 1, 6, .1, 1.6),
  SongStyle('sert', 'Sert', 'Ya bayılırlar ya kızarlar', 5, 4, .3, 1.2),
  SongStyle('deneysel', 'Deneysel', 'Ya başyapıt ya fiyasko', 0, 3, .08, 1),
];

const List<SongTheme> kThemes = [
  SongTheme('ask', 'Aşk', 'Kalbin hızlı attığı anlar', words: [
    'Kalp', 'Randevu', 'Yakın', 'Mıknatıs' //
  ], verse: [
    'Adın düştü ekranıma, gece birden kısaldı\nBin kişinin arasında gözüm sende takıldı',
    'Asansörde iki kat, sana yetmedi zaman\nKapı açılsın istemem, dursun bütün bu akşam',
    'Montunu verdin bana, üstüm başım sen koktu\nSokak lambası bile bizi görünce yandı',
  ], chorus: [
    'Çal çal çal kapımı, evdeyim\nBir sen eksiksin, bir de ben deliyim',
    'Sen bir kıyı, ben geç kalmış bir deniz\nHer dalgada adını yazıp silerim',
    'Kalbimi istiyorsan sıraya gir\nBenim aşkım manşet, seninki bir satır',
  ], rap: [
    'Mesajın geldi, okudum, beklettim\nÜç nokta yandı, söndü; ben hep izledim',
    'Pil yüzde iki, kalbim yüzde yüz\nNerede kaldın diye sormam, yolun açık, dümdüz',
  ], bridge: [
    'Söyleme, biliyorum\nSusunca da duyuyorum',
    'Bir adım sen at\nGerisi bizim hayat',
  ]),
  SongTheme('kirik', 'Kırık kalp', 'Ayrılık ve sonrası', words: [
    'Cam', 'Son Mesaj', 'Boş Sandalye', 'Unut' //
  ], verse: [
    'İki fincan çıkardım, birini geri koydum\nAlışkanlık dediğin en uzun yalanmış, duydum',
    'Fotoğrafı kestim ama elin kaldı omzumda\nBir şehir dolusu insan, bir eksik var yanımda',
    'Numaranı sildim, parmaklarım ezberde\nHangi tuşa bassam çıkıyor adın yine',
  ], chorus: [
    'Gitti gitti gitti, bitti bu film\nJenerikte adın yok, oh, temizlendim',
    'Kırık cam da güneşi tutar elinde\nBen bin parçada bin kez parlıyorum yine',
    'Ağladığım son şarkı buydu, iyi dinle\nBir sonrakinde dans edeceğim ismine',
  ], rap: [
    'Özür diledin, not aldım, on üzerinden iki\nYeni sayfa açtım, kapağı parlak, içi yeni',
    'Sen bana dersmişsin, ben sınıfı geçtim\nDiplomamı astım, seni duvardan seçtim',
  ], bridge: [
    'Bir gün geçer demiştin\nBugün o bir gündü',
    'Kapıyı ben kapattım\nAnahtar bende kaldı',
  ]),
  SongTheme('gece', 'Gece ve şehir', 'Işıklar, taksiler, sabaha karşı', words: [
    'Neon', 'Son Tren', 'Sabaha Karşı', 'Çatı' //
  ], verse: [
    'Taksi radyosunda bizim şarkı, cam buğulu\nŞoför sordu: Nereye? Dedim: Işık olduğu',
    'Çatıya çıktık beş kişi, ayaklar boşlukta\nŞehir bize göz kırptı sarı bir soruşta',
    'Dükkânlar kapandı, tabelalar uyanık\nBu saatte sokakta yalnız kediyle tanışık',
  ], chorus: [
    'Işıklar yansın, bu gece bizim\nUyku yarın olur, bu gece bizim',
    'Gece bir ceket gibi iner omzuma\nCebinde yıldızlar, dokunur avucuma',
    'Şehir uyusun, ben tahtımı kurarım\nSabah olmasın dersem, sabahı durdururum',
  ], rap: [
    'Saat üç, kaldırım sahne, vitrin seyirci\nAdımımı duyan sokak bana ritim verdi',
    'Kırmızı ışık, dans et; yeşil yandı, koş\nBu gecenin kuralı yok, o yüzden hoş',
  ], bridge: [
    'Bir durak daha\nİnmeyelim daha',
    'Gün ağarırken\nBiz hâlâ buradayken',
  ]),
  SongTheme('guc', 'Özgüven', 'Kimseye benzememek', words: [
    'Taç', 'Benim Adım', 'Ayna', 'Kural Yok' //
  ], verse: [
    'Bana küçük dediler, ayakkabım büyüktü\nİçine umut koydum, yol kendini büyüttü',
    'Aynaya dedim ki: Bugün de sen kazandın\nO bana göz kırptı: Zaten hep sen yazardın',
    'Kapıyı çaldım, açan olmadı, tamam\nPencereyi boyadım, artık orası salon',
  ], chorus: [
    'Ben ben ben, tam böyle iyiyim\nBeğenmeyen gitsin, ben benimleyim',
    'Kendi gölgemde serinledim yıllarca\nŞimdi ışık benim, düşsün bütün duvarlara',
    'Tacımı kendim yaptım, geri veremem\nTahtta yer yok, kusura bakma, inemem',
  ], rap: [
    'Hayır dedikleri gün takvimde bayram\nHer kapalı kapı bana yeni bir plan',
    'İmzam büyük harf, noktam altın\nSen dedikodu yaz, ben tarih yazdım',
  ], bridge: [
    'Düştüysem ne olmuş\nYer de benim sahnem',
    'Adımı söyle\nBir daha, bir daha',
  ]),
  SongTheme('dost', 'Arkadaşlık', 'Beraber büyüyenler', words: [
    'Beş Kişi', 'Söz', 'Aynı Sıra', 'Elim Elinde' //
  ], verse: [
    'Tek simit beş parça, en büyüğü sana\nParamız yoktu ama yetiyordu kahkaha',
    'Kulis dar, ayna tek, sıra bekleyen beş yüz\nBiri ağlarsa eğer, beşimiz birden süslüyüz',
    'Sırrını bana verdin, cebimde taşıyorum\nDüşürsem ses çıkarır, o yüzden sıkı tutuyorum',
  ], chorus: [
    'Biz biz biz, bir de bu şarkı\nDünya dönsün, bozulmasın bu takım',
    'Aynı ağacın dalında beş ayrı rüzgâr\nBiri kırılsa köküm sızlar',
    'Bize laf eden önce beşimizi geçsin\nBir taş atan eve beş cam ödesin',
  ], rap: [
    'Sen düş, ben tutarım, o çeker, bu güler\nBeş farklı kahve, tek masa, aynı seher',
    'Kavga ettik, sustuk, sonra pizza geldi\nSon dilimi bıraktı ya, işte o an yetti',
  ], bridge: [
    'Yıllar sonra bile\nAynı sırada bekle',
    'Birimiz sussa\nDördümüz söyler',
  ]),
  SongTheme('hayal', 'Hayaller', 'Küçük odadan büyük sahneye', words: [
    'Valiz', 'İlk Işık', 'Uçurtma', 'Bir Gün' //
  ], verse: [
    'Bir valiz, bir bilet, cepte yarım cesaret\nAnnem kapıda durdu, dedi: Kendine emanet',
    'Bodrum katı penceresi, ayakkabı manzarası\nHer topuk sesi bana bir alkış parçası',
    'Fırçayı mikrofon yaptım, yatağı stadyum\nSeyircim iki oyuncak, ikisi de hayranım',
  ], chorus: [
    'Uç uç uç, ip bende kalsın\nBulut da sensin, gökyüzü de sensin',
    'Küçük bir odada büyüttüm göğü\nTavanı sökünce gördüm, hep içindeydi',
    'Bana olmaz diyenler ön sırada şimdi\nBiletleri benden, alkış mecburi',
  ], rap: [
    'Sabah altı, prova; gece on, vardiya\nUykumu sattım, aldım ufak bir rüya',
    'Defterde plan, planda ben, bende inat\nHaritada yoksa yol, ben çizerim kat kat',
  ], bridge: [
    'Bir gün diyordum\nBugünmüş',
    'Işığı kapatma\nYeni başladım',
  ]),
  SongTheme('anne', 'Anneme', 'Söylenmemiş son cümle', words: [
    'Kapı Açık', 'Yemek Yedin mi', 'Kavanoz', 'Ses Kaydı' //
  ], verse: [
    'Telefonum çalıyor sandım, elim gitti ekrana\nSaat senin saatin, kimse yazmıyor bana',
    'Kavanozun kapağında hâlâ senin yazın\nAçmaya kıyamadım, içinde duruyor yazın',
    'Kapıda sarılmıştın, montumu düzeltip\nBilseydim o gün, dururdum biraz daha beklerdim',
  ], chorus: [
    'Yedim anne, yedim, merak etme\nÜstümü de giydim, sen üşüme',
    'Bir ışık bırakıyorum her gece sahnede\nBelki geçersin diye, belki görürsün diye',
    'Bütün alkışları toplayıp getirsem\nBir kere daha sesini verirler mi bilmem',
  ], rap: [
    'Sesli mesajın on dört saniye\nBin kere dinledim, bitmesin diye',
    'Herkes adımı biliyor, sen kuzum derdin\nBüyüdüm sandım, meğer sen büyüktün',
  ], bridge: [
    'Kapı açık\nHep açık',
    'İyi geceler\nBuradayım',
  ]),
];

SongTheme themeOf(String key) =>
    kThemes.firstWhere((t) => t.key == key, orElse: () => kThemes.first);
SongStyle styleOf(String key) =>
    kStyles.firstWhere((t) => t.key == key, orElse: () => kStyles.first);

/// Kafiye oyunu: satır, doğru cevap (ilk) ve iki yanlış.
const List<(String, List<String>)> kRhymes = [
  (
    'Işıklar yandı, başladı bu gece\nAdımı söyle, hece...',
    ['hece', 'yavaş', 'sokak']
  ),
  (
    'Elimde mikrofon, cebimde rüya\nYetmez bana bu küçük...',
    ['dünya', 'şehir', 'oda']
  ),
  (
    'Sen konuş dur, ben çoktan yazdım\nİlk sıraya adımı...',
    ['kazdım', 'koydum', 'verdim']
  ),
  (
    'Kapı kapalıysa pencere var\nİçeride ateş, dışarıda...',
    ['kar', 'yağmur', 'gece']
  ),
  (
    'Dün bodrum kat, bugün son kat\nHâlâ aynıyım, bir tek saatim...',
    ['bayat', 'yeni', 'altın']
  ),
  (
    'Beş kişi tek ses, bozulmaz takım\nDünya bir yana, biz bir...',
    ['akım', 'aile', 'grup']
  ),
  (
    'Yorumları okudum, güldüm geçtim\nEn güzel cevabı sahnede...',
    ['seçtim', 'verdim', 'buldum']
  ),
  (
    'Topuk sesim ritim, sokak sahne\nBu şarkı bitmeden gitme...',
    ['ne', 'dur', 'evine']
  ),
  (
    'Dedin ki olmaz, dedim ki bekle\nBir taş da sen koy, üstüne...',
    ['ekle', 'yaz', 'bırak']
  ),
  (
    'Gökyüzü geniş, kanadım ince\nYine de uçarım gün...',
    ['bitince', 'doğarken', 'boyu']
  ),
  (
    'Adım afişte, gözüm yolda\nBir eski dua hep...',
    ['kolda', 'benimle', 'cepte']
  ),
  (
    'Pembe bir duman, neon bir iz\nYerimizi sorma, en önde...',
    ['biziz', 'olduk', 'varız']
  ),
  (
    'Sözüm keskin, dilim tatlı\nBen tek kişiyim ama yüz...',
    ['atlı', 'kişi', 'gibi']
  ),
  (
    'Saat kaç bilmem, takvim yalan\nBenden geriye şarkım...',
    ['kalan', 'olur', 'yeter']
  ),
];

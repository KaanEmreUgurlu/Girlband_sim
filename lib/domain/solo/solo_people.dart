/// Şehrin ünlüleri. Hepsi kurgudur; hikâye yazılınca isimler ve tanıtımlar
/// yalnızca buradan değiştirilir.
class Contact {
  final String name, job, hello;
  final int portrait;
  final int fans; // kaç takipçiden sonra seni fark eder
  final bool romantic;
  const Contact(this.name, this.portrait, this.job, this.fans, this.hello,
      {this.romantic = false});
}

const int motherPortrait = 75;

const List<Contact> kContacts = [
  Contact('Rüzgâr', 61, 'Dans videoları', 3000,
      'Sahnedeki dönüşünü elli kere denedim, olmadı. Öğretir misin?',
      romantic: true),
  Contact('Pelin', 67, 'Güzellik influencer\'ı', 5000,
      'Tatlım, cildin parlıyor! Bir makyaj videosu çekelim mi?'),
  Contact('Mavi', 64, 'Moda influencer\'ı', 8000,
      'O ceketi kim seçti? Sen seçtiysen tanışmamız lazım.',
      romantic: true),
  Contact('Yonca', 74, 'Podcast sunucusu', 10000,
      'Herkes şarkını konuşuyor, ben seni konuşmak istiyorum.'),
  Contact('Poyraz', 62, 'Oyun yayıncısı', 12000,
      'Yayında şarkın çaldı, sohbet durmadı. Bir gece konuk olsana?',
      romantic: true),
  Contact('Kutay', 73, 'Magazin sayfası', 20000,
      'Hakkında bir şey duydum. Önce sana sormak istedim.'),
  Contact('Toprak', 63, 'Gezgin', 30000,
      'Turnelerde şehirleri görebiliyor musun? Ben gösterebilirim.',
      romantic: true),
  Contact('Suna', 69, 'Stil ikonu', 45000,
      'Davet listeme adını yazdım. Siyah giyme, herkes siyah giyiyor.'),
  Contact('İdil', 65, 'Oyuncu', 60000,
      'Sette bütün gün senin şarkın çaldı. Bir kahve borcun var.',
      romantic: true),
  Contact('Tibet', 70, 'Televizyon sunucusu', 75000,
      'Koltuğum hazır. Sorularım da.'),
  Contact(
      'Bora', 66, 'DJ', 90000, 'Sesini bir döngüye aldım. Kızma, önce dinle.',
      romantic: true),
  Contact('Atlas', 72, 'Futbolcu', 110000,
      'Maçtan önce hep seni dinliyorum. Cumartesi tribünde yerin var.',
      romantic: true),
  Contact('Fırat', 68, 'Komedyen', 130000,
      'Taklidini yaptım, iki milyon izlendi. Özür mü dilesem, teşekkür mü?'),
  Contact('Lara', 71, 'Süperstar', 200000,
      'Ben de senin yaşındayken böyle bakıyordum. Gel, konuşalım.'),
];

Contact? contactOf(String? name) {
  for (final c in kContacts) {
    if (c.name == name) return c;
  }
  return null;
}

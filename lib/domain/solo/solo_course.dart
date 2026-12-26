import 'solo_events.dart';

/// Kursiyerken gidilen üç kurs: anahtar → tabelasındaki ad.
const Map<String, String> kCourses = {
  'vokal': 'Mahalle Müzik Evi',
  'dans': 'Ritim Dans Stüdyosu',
  'rap': 'Yeraltı Rap Atölyesi',
};

SoloEvent _meet(String key, String title, String text, String a, String aOut,
        String b, String bOut) =>
    SoloEvent(key, title, text, (s) => false, [
      SoloChoice(a, aOut, const Fx(bond: 15, mood: 5)),
      SoloChoice(b, bOut, const Fx(skill: 3)),
    ]);

/// Kurstaki ilk tanışma; her oyunda biri seçilir.
final List<SoloEvent> kMeetings = [
  _meet(
      'baslangic',
      'Karışan ayakkabılar',
      '{kurs}, ilk ders. Soyunma odasında biri senin ayakkabını giymiş: {friend}. "Benimkilerden rahatmış," diyor ve çıkarmaya niyeti yok.',
      'Gül ve onunkileri giy',
      'Ders boyunca ikiniz de yanlış ayakkabıyla dolaştınız. Artık bir şakanız var.',
      'Geri iste ve ısınmaya başla',
      '{friend} omuz silkip geri verdi: "Ciddisin. Sevdim." Sen çoktan aynanın karşısındaydın.'),
  _meet(
      'tanisma_hata',
      'Aynı anda yanlış',
      '{kurs} salonunda herkes sağa döndü, iki kişi sola: sen ve {friend}. Hoca ikinize baktı, {friend} seni işaret etti.',
      'Sen de onu işaret et',
      'Hoca ikinizi de en öne aldı. Gülmemek dersten zordu.',
      'Özür dile, hatanı çalış',
      'Teneffüste aynı dönüşü yirmi kez yaptın. {friend} kapıdan baktı: "İnat da varmış."'),
  _meet(
      'tanisma_kulaklik',
      'Tek kulaklık',
      '{kurs} merdiveninde sıra bekliyorsun. {friend} yanına çöktü, kulaklığın tekini uzattı: "Bunu dinlemeden içeri girme."',
      'Dinle ve ne düşündüğünü söyle',
      'Şarkıyı kötü buldun, açıkça söyledin. {friend} beş dakika sustu, sonra hak verdi.',
      '"Kendi listem var" de',
      '"Göster o zaman," dedi {friend}. Göstermedin, içeride söyledin.'),
  _meet(
      'tanisma_simit',
      'Son simit',
      '{kurs} karşısındaki tezgâhta tek simit kaldı. {friend} ile aynı anda uzandınız. İkiniz de öğle yemeği yememişsiniz.',
      'Ortadan böl',
      'Kaldırımda yediniz. Konu kiradan hayallere nasıl geldi, hatırlamıyorsun.',
      'Ona bırak, derse erken gir',
      'Boş salonda yarım saat fazladan çalıştın. {friend} çıkışta sana yarım simit getirmişti.'),
  _meet(
      'tanisma_kayit',
      'Kayıt sırası',
      '{kurs} kayıt masasında paran yirmi lira eksik çıktı. Arkandaki {friend} parayı masaya koydu: "Faizi ağır, baştan söyleyeyim."',
      'Kabul et, faizi sor',
      'Faiz, bir çaymış. O çay üç saat sürdü.',
      'Teşekkür et, eksiği sonra öde',
      'Yarın öderim dedin. O akşam evde çalışıp dersin parasını hak etmeye karar verdin.'),
];

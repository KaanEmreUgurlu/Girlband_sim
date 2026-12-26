# Girlband Simulator: pixel-pop dönüşümü

Durum: **tamamlandı** (1.1.0) · 25 Aralık 2026

## Amaç

Oyun şu an "yapay zekâ yapmış" gibi duruyor ve haftalar "İlerle"ye basmaktan ibaret kalabiliyor. Bu çalışma oyuna kendine ait, ışıltılı bir pop dünyası ve her hafta verilecek gerçek kararlar kazandırır.

**Senin kararların**
- Pixel-art; neon pembe, mor ve mavi. Ahşap, tuğla ve kâğıt dokusu yok.
- Onaylanan görünüm: `design/stil-denemesi/`.
- Beş özelliğin hepsi: haftalık program, canlı rakipler, üye hikâyeleri, ritim oyunu, müzik ve ses.
- Rakibin adı "Manifesto" olarak kalıyor.

**Kapsam dışı:** idol simulator (ayrı proje), çevrimiçi özellikler, reklam, oyun içi satın alma, başka dil.

**Olursa başarısız sayarız**
- Mevcut kayıtlar silinirse.
- Yazılar küçük telefonda okunmazsa.
- Eski yuvarlak kartlar ile yeni piksel ekranlar son sürümde yan yana kalırsa.

## Yaklaşımlar

| Yol | Artısı | Eksisi |
|---|---|---|
| **A. Flutter'da kalıp piksel parçalar yapmak (seçilen)** | Çalışan oyun kuralları, testler ve kayıtlar aynen kalır; ekranlar sırayla geçer | Animasyonları kendimiz yazarız |
| B. Flame oyun motoruna taşımak | Animasyon ve ritim oyunu için hazır araçlar | Oyunun çoğu liste ve menü; hepsi baştan yazılır |
| C. Sadece renkleri ve resimleri değiştirmek | En hızlısı | Aynı kartlar pembe olur, asıl sorun çözülmez |

## Ekranlar

Sekmelerin yerini ajans binası alır. Ana ekran binadır; bir odaya dokununca o odanın işleri açılır.

| Bugün | Yeni yeri |
|---|---|
| Kamp: seçmeler | **Sahne:** adaylar spot altında, jüri kartıyla; ızgara görünümü de var |
| Kamp: eleme, Koçlar | **Prova Odası** |
| Şarkılar, albüm, liste | **Stüdyo** |
| Finans, PR, reklam, sponsor, bekleyen kararlar | **Ofis** |
| Grup, üye ilişkileri, üye bakımı | **Yatakhane** |
| Sosyal medya, fan yorumları | **Kafe** (telefon ekranı) |
| Konser ve tur | Binanın **çatı tabelası** |
| Gazete, ödül töreni, raporlar | Tam ekran piksel sahneler |

- Üst şeritte tarih, para ve bildirim; altta seçili üye ve "Haftayı bitir" bulunur.
- Debüt öncesinde stüdyo ve kafe kapalıdır, ışıkları sönüktür. Oyuncu ilerledikçe bina canlanır.
- Mevsime göre gökyüzü değişir. Ünlem işareti olan odada bekleyen iş vardır.
- Emojilerin yerini piksel ikonlar alır.

## Görsel kurallar

- Yumuşak gradyan, bulanık gölge ve bulanık parlama yok. Geçişler nokta desenli.
- Pikseller hep tam sayı katında büyür, bulanıklaşmaz. Ekran genişliğine göre düzen esner.
- Yazı: oyuna özel piksel yazı tipi (Türkçe + ₺). Ayarlarda "sade yazı" seçeneği Baloo 2'ye geçirir.
- Dokunma alanları en az 48 dp. Yanıp sönmeyi kapatan "sakin ışıklar" ayarı var.
- Tek görünüm olur; açık/koyu tema seçeneği kalkar.

**Karakterler:** 60 farklı karakter, her birinde 5 ifade (normal, mutlu, yorgun, kızgın, üzgün). En az 4 yüz şekli, 5 göz tipi, 14 saç modeli, 10 kıyafet. İfade, üyenin moraline ve yorgunluğuna göre değişir. Küçük hallerinde yürüme, dans, şarkı ve uyku kareleri bulunur. Eski kayıtlardaki üyeler de yeni portre alır; adları ve değerleri aynı kalır, **yüzleri değişir**.

## Özellikler

### 1. Haftalık program
Her üye haftayı bir odada geçirir. Program değiştirilmezse sonraki hafta tekrarlanır; "hepsi provaya" ve "yorgunlar dinlensin" kısayolları vardır.

| Oda | Kazanç | Bedel |
|---|---|---|
| Prova Odası | Bugünkü haftalık eğitim | Yorgunluk |
| Stüdyo | Sıradaki şarkıya kalite puanı | Yorgunluk |
| Yatakhane | Yorgunluk düşer, moral artar | Gelişim yok |
| Kafe | Fan buluşması: fandom sadakati, takipçi | Az yorgunluk |
| Ofis | TV ve reklam çekimi: bireysel ün, takipçi | Yorgunluk, diğer üyelerde kıskançlık ihtimali |

Program debütten sonra açılır. Herkes provadaysa sonuç bugünküyle aynıdır; böylece mevcut denge bozulmaz. Koddaki yarım hesap potansiyel sınırını aşıyor ve fazla ödül veriyor; kullanılmayacak, sayılar simülasyon testiyle ayarlanacak.

### 2. Canlı rakipler
Manifesto ve üç kurgusal grup: **Neon Kuğu** (dans), **Gece Sefası** (balat), **Kozmik** (rap). Her birinin gücü, tarzı ve sana karşı tavrı vardır.
- Şarkı çıkarır ve listede yer kaparlar; aynı hafta çıkarsanız ikiniz de etkilenirsiniz.
- Ödüllere aday olur, düşük sadakatli üyene teklif götürürler (bugünkü transfer kararı kullanılır).
- "Rakibi Geçtin" başarımı Manifesto'ya bağlı kalır.

### 3. Üye hikâyeleri
Birkaç hafta süren, 3-4 bölümlük olay zincirleri. İlk sürümde 8 hikâye: ses kaybı, aile baskısı, gizli besteci, eski dostun rakip grupta olması, liderlik krizi, sahne korkusu, küs ikili, solo teklifi.
- Hangi üyeye geleceğini kişiliği, morali ve ilişkileri belirler. Aynı anda en fazla bir hikâye sürer.
- Seçimler sonraki bölümü değiştirir; son bölüm üyeye kalıcı bir özellik kazandırır.
- Her seçimde bedava en az bir yol bulunur.

### 4. Ritim oyunu
Konserde isteğe bağlı, yaklaşık 40 saniyelik bölüm: 3 şerit, düşen yıldızlar.
- Sonuç konser gelirini en fazla %15 artırır; "atla" cezasızdır ve bugünkü sonucu verir.
- Üç zorluk ve ses gecikmesi ayarı vardır. Sonuç bir konser için bir kez sayılır.

### 5. Müzik ve ses
Kodla üretilen, telifsiz chiptune: menü, bina, konser için 3 farklı parça, ödül töreni ve yaklaşık 12 efekt. Müzik ve efekt ayrı ayrı kapatılır. Uygulama arka plana geçince ses durur.

## Teknik kararlar (benim)

- `lib/main.dart` (8.597 satır) ekranlar taşındıkça `lib/screens/` altına bölünür. Oyun kuralları `lib/domain/` içinde kalır.
- Çizimler `design/` altındaki Python kodundan üretilip `assets/` içine hazır resim olarak konur. Oyun çalışırken çizim üretmez.
- Program, hikâye ve rakip durumu için veritabanı 1. sürümden 2. sürüme geçer: yalnızca yeni tablolar eklenir, eskiler değişmez. Geçiş gerçek bir sürüm 1 kaydıyla test edilir.
- Yeni bağımlılık yalnızca ses çalma paketi. İnternet izni gerekmez.
- Eski portreler ve kullanılmayan görseller, son ekran da taşınınca kaldırılır.
- Her aşamada analiz ve mevcut 26 test temiz kalır; yeni kurallar kendi testleriyle gelir. Ekranlar 360 dp genişlikte taşma testinden geçer.

## Sıra

Her aşama sonunda oyun oynanabilir durumda olur ve sana gösterilir.

1. **Temel:** yazı tipi, piksel panel/buton/ikonlar, 60 karakter, ana menü.
2. **Bina ve ekranlar:** bütün ekranlar yeni stile geçer.
3. **Haftalık program**
4. **Canlı rakipler**
5. **Üye hikâyeleri**
6. **Müzik ve ses**
7. **Ritim oyunu** (müziğe bağlı olduğu için sonda)
8. **Yayın hazırlığı:** ikon, mağaza görselleri, README, sürüm numarası.

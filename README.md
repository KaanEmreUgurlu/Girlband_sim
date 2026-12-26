<p align="center"><img src="docs/gorseller/kapak.png" width="820" alt="Girlband Simulator"></p>

<h3 align="center">Seçmelerden stadyuma: kendi kız grubunun hikâyesini yaz.</h3>

<p align="center">
<img src="https://img.shields.io/badge/sürüm-2.0.0-e83e96?style=for-the-badge" alt="Sürüm 2.0.0">
<img src="https://img.shields.io/badge/Flutter-Dart-3b8beb-3b8beb?style=for-the-badge" alt="Flutter ve Dart">
<img src="https://img.shields.io/badge/Android_|_iOS-8a63c8-8a63c8?style=for-the-badge" alt="Android ve iOS">
<img src="https://img.shields.io/badge/testler-189_geçti-2ea44f-2ea44f?style=for-the-badge" alt="189 test">
</p>

<p align="center">
Türkçe, pixel-art bir müzik kariyeri simülasyonu. İster ajans kurup grubunu yönet, ister sahneye kendin çık.<br>
Bütün çizimler, müzikler, ses efektleri ve yazı tipi <b>bu oyun için kodla üretildi</b>.
</p>

<p align="center"><img src="docs/gorseller/tanitim.gif" width="684" alt="Kursa yürüyüş, tanışma ve debüt sahnesi"></p>

<p align="center"><img src="docs/gorseller/ayrac.png" width="456" alt=""></p>

## ✨ Öne çıkanlar

| | |
| --- | --- |
| 🏢 **İki kariyer** | Menajer ve İdol Kariyeri, her birinde üç ayrı kayıt |
| 🗓️ **Takvimli yolculuk** | 12 hafta hazırlık, 8 hafta elemeli kamp, canlı final |
| 🎮 **Altı mini oyun** | Dans Düellosu, Ritim, Nota Avı, Koreografi, Kafiye Savaşı, Sahne Akışı |
| 💬 **Yaşayan dünya** | Aşamana göre değişen yorumlar, mesajlar, sırlar ve ezeli rakip |
| 🎨 **Özgün üretim** | Python ile çizilen pixel-art ve bestelenen müzikler |
| 📴 **Çevrimdışı** | Hesap yok, bütün kayıtlar cihazda |

## 🛠️ Teknik bakış

- **Flutter + Riverpod**, oyun kuralları arayüzden ayrı bir `domain` katmanında
- **Drift (SQLite)** ile menajer kariyeri, **JSON** tabanlı kayıtla idol kariyeri
- Sprite, oda, bina ve ses üreten **Python** araç zinciri (`design/pixel/`)
- **189 test:** oyun kuralları, binlerce haftalık denge simülasyonu ve arayüz akışları

<p align="center"><img src="docs/gorseller/ayrac.png" width="456" alt=""></p>

## 📱 Oyundan görüntüler

### Başlangıç

<table align="center">
<tr>
<td align="center"><img src="docs/gorseller/menu.png" width="230" alt="Ana menü"><br><sub><b>Ana menü</b></sub></td>
<td align="center"><img src="docs/gorseller/kariyer.png" width="230" alt="İki kariyer"><br><sub><b>İki kariyer</b></sub></td>
<td align="center"><img src="docs/gorseller/kayitlar.png" width="230" alt="Üç kayıt yeri"><br><sub><b>Üç kayıt yeri</b></sub></td>
</tr>
<tr>
<td align="center"><img src="docs/gorseller/hazirlik.png" width="230" alt="Hazırlık haftası"><br><sub><b>Hazırlık haftası</b></sub></td>
<td align="center"><img src="docs/gorseller/secmeler.png" width="230" alt="Seçme takvimi"><br><sub><b>Seçme takvimi</b></sub></td>
<td align="center"><img src="docs/gorseller/duello.png" width="230" alt="Dans düellosu"><br><sub><b>Dans düellosu</b></sub></td>
</tr>
</table>

### Menajer Kariyeri

<table align="center">
<tr>
<td align="center"><img src="docs/ekranlar/2-bina.png" width="230" alt="Ajans binası"><br><sub><b>Ajans binası</b></sub></td>
<td align="center"><img src="docs/ekranlar/3-program.png" width="230" alt="Haftalık program"><br><sub><b>Haftalık program</b></sub></td>
<td align="center"><img src="docs/ekranlar/5-konser.png" width="230" alt="Konser"><br><sub><b>Konser</b></sub></td>
</tr>
</table>

### İdol Kariyeri

<table align="center">
<tr>
<td align="center"><img src="docs/ekranlar/aday-akis.png" width="230" alt="Akış"><br><sub><b>Akış</b></sub></td>
<td align="center"><img src="docs/ekranlar/aday-klip.png" width="230" alt="Klip çekimi"><br><sub><b>Klip çekimi</b></sub></td>
<td align="center"><img src="docs/ekranlar/aday-gardirop.png" width="230" alt="Gardırop"><br><sub><b>Gardırop</b></sub></td>
</tr>
<tr>
<td align="center"><img src="docs/ekranlar/aday-grup-evi.png" width="230" alt="Grup evi"><br><sub><b>Grup evi</b></sub></td>
<td align="center"><img src="docs/ekranlar/aday-sir.png" width="230" alt="Sırlar"><br><sub><b>Sırlar</b></sub></td>
<td align="center"><img src="docs/ekranlar/aday-yolculuk.png" width="230" alt="Turne yolu"><br><sub><b>Turne yolu</b></sub></td>
</tr>
<tr>
<td align="center"><img src="docs/ekranlar/aday-fotograflar.png" width="230" alt="Kariyer albümü"><br><sub><b>Kariyer albümü</b></sub></td>
<td align="center"><img src="docs/ekranlar/aday-kart.png" width="230" alt="Kariyer kartı"><br><sub><b>Kariyer kartı</b></sub></td>
<td align="center"><img src="docs/ekranlar/aday-juri.png" width="230" alt="Jüri koltuğu"><br><sub><b>Jüri koltuğu</b></sub></td>
</tr>
</table>

<p align="center"><img src="docs/gorseller/ayrac.png" width="456" alt=""></p>

## Menajer Kariyeri

1. **Seçmeler:** 50 aday arasından 20 stajyer seç.
2. **Eleme:** Koçlarla eğit, ayda en fazla 2 eleme yaparak kadroyu 10 kişiye indir.
3. **Debüt:** 6 kişilik grubunu kur ve adını koy.
4. **Yüksel:** Şarkı, albüm, konser, tur, PR ve sponsorluklarla büyü.
5. **Haftalık program:** Üyeleri ajans binasındaki odalara gönder: prova, stüdyo, dinlenme, fan buluşması veya TV.
6. **Kararlar:** Skandalları, transfer tekliflerini ve birkaç hafta süren 8 üye hikâyesini yönet.
7. **Rakipler:** Dört kurgusal grup şarkı çıkarır, listede yer kapar ve üyelerine göz diker.
8. **Ritim oyunu:** Konserde istersen sahneye çık, hasılatı artır.

Ana hedef, tek bir kariyerde bütün çekirdek başarımları açmak.

## İdol Kariyeri

Menajer kariyerinden ayrı kaydedilir. Bu kez gruba girmeye çalışan tek kişisin:

1. **Karakter:** İsim, yüz, güçlü yön, zayıflık ve gideceğin kursu seç.
2. **Hazırlık (12 hafta):** Haftada 3 hakkını derslere, işe, arkadaşlarına veya dinlenmeye ayır. Kurs gösterileri ve yarışmalarla sahne deneyimi kazan.
3. **Seçme:** Her ajansın tek seçme günü vardır. Mini oyunu oyna ve jürinin üç sorusunu yanıtla. İki sezon hakkın var.
4. **Kamp (8 hafta):** 48 saatlik görevler, üçerli takımlar, MVP puanı ve son şans düellosu. 10 adaydan ilk 5'e kal.
5. **Müzik:** Şarkının temasını, tarzını, sözlerini ve adını seç, kayda gir. Gruptaki yerin sabit; ek bölüm isteyip parlarsan olay olursun. Çıkmamış şarkılar kaydedip albümde ilk kez duyur, şirketin getirdiği üç sahneden birini seç.
6. **Akış (ajansa girince):** Hayranların, eleştirenlerin, basının ve ünlülerin yorumlarını oku, cevap ver, paylaşım yap.
7. **İlişkiler:** Beş yakının düzenli ilgi ister; grubun, ünlü çevren ve basın olaylarla değişir.
8. **İşler:** Marka anlaşmaları, koçlar, kampanyalar, aylık hesap ve başarımlar.
9. **Şöhret:** Beş yıldız seviyesi, solo ve transfer teklifleri, motor, araba ve minibüs. Gruptayken son söz menajerin, soloda senin.
10. **Telefon ve kişilik:** Mesajlara verdiğin cevaplar seni asi, sadık ya da hırslı yapar.
11. **Turne:** Yılda bir rota seç, otobüste olanlara karar ver, sesini son geceye sakla.
12. **Ezeli rakip:** Seçmede tanıştığın biri başka grupta yıldız olur; aynı gece şarkı çıkarır, sana meydan okur ve yıllara yayılan bir hikâyesi vardır.
13. **Kendi hikâyen:** Geçmişini, çocukluk arkadaşını, seni sevmeyen kurs tanıdığını ya da kardeşini kendin yaz; seninle yarışır, kendi olaylarını getirirler. Günlük tutabilirsin.
14. **Aşk:** Ayrılık, barışma, evlilik ve fark edilmesi gereken sağlıksız ilişkiler.
15. **Gardırop ve klip:** Saç, kıyafet, sahne kostümü; klibin mekânı, fikri ve setteki sürprizler.
16. **Yaş, okul ve hayran kulübü:** Doğum günleri, sınavlar, kulübünün adı, rengi ve hayran buluşmaları.
17. **Jüri koltuğu:** Kariyerin bitince yeni adayları sen seçer, yetiştirir ve gruplarını sahneye çıkarırsın.
18. **Grup evi:** Debütten sonra beş kişi aynı evde yaşarsınız: yatakhane, mutfak, salon, prova odası, hazırlık odası ve teras. Şöhret büyüdükçe ev de büyür. Kendi evin bodrumdan deniz kenarında villaya uzanır.
19. **Sırlar:** Yakınların bazen bir şey saklar. İpuçlarını topla, doğru tahminle yüzleş ya da patlamasını bekle.
20. **Kariyer albümü:** Büyük anlar piksel fotoğraf olur, kariyer bitince paylaşılabilen bir özet kartı çıkar.
21. **Üç kayıt yeri:** Aynı anda üç ayrı hikâye oynanır; biten kariyerlerin kartları saklanır.
22. **Ani haberler:** Skandallar, grupça linçler, sızan şarkılar, kayıplar. Ağır olaylar yeni aday ekranından kapatılabilir.

**Sağlık, para ve yatırım:** yorgun çalışırsan hastalanırsın; ün büyüdükçe giderler artar, ev, kafe ve moda hattına yatırım yapabilirsin.

Altı mini oyun: Dans Düellosu, Ritim, Nota Avı (vokal), Koreografi (dans), Kafiye Savaşı (rap) ve Sahne Akışı (konser).

Üç zorluk var: kolay, normal, zor. 13 farklı son ve rol var. Debüt eden karakterin, sonraki menajer kariyerlerinin seçmelerine katılır.

## Kurulum

```bash
flutter pub get
flutter run
```

Testler ve statik analiz:

```bash
flutter analyze
flutter test
```

Veritabanı tabloları (`lib/data/database/tables/tables.dart`) değişirse kodu yeniden üret:

```bash
dart run build_runner build
```

İmzalı Android sürümü için `android/key.properties` gerekir (repoda yoktur).
Dosya yoksa release derlemesi debug anahtarıyla imzalanır.

## Proje yapısı

| Klasör | İçerik |
| --- | --- |
| `lib/main.dart` | Uygulama girişi ve arayüz provider'ları |
| `lib/game/` | Oyun ekranları: bina, odalar, program, rakipler, ritim |
| `lib/audio/` | Müzik ve efekt çalma, konser notaları |
| `lib/domain/game_logic/` | Oyun kuralları: zaman, eğitim, şarkı, olay, ekonomi |
| `lib/domain/solo/` | Aday modu: kurallar, olaylar, kayıt. Kişiler `solo_people.dart`, sözler `solo_lyrics.dart`, telefon mesajları `solo_messages.dart`, oyuncunun eklediği kişiler `solo_cast_events.dart`, aşk `solo_love_events.dart`, rakibin hikâyesi `solo_foe_events.dart`, grup evi `solo_house.dart`, sırlar `solo_secret.dart`, mekânlar `solo_places.dart`, yol olayları `solo_road_events.dart` içinde |
| `lib/data/` | Drift (SQLite) veritabanı ve başlangıç verileri |
| `lib/providers/` | Kariyer durumu ve kullanım limitleri |
| `lib/pixel/` | Piksel panel, buton, ikon, yazı ve portre araçları |
| `lib/screens/` | Açılış, ana menü ve ayarlar |
| `design/pixel/` | Portreleri, odaları, simgeyi, yazı tipini ve sesleri üreten Python kodu |
| `design/eski/` | Kullanımdan kalkan eski görseller |
| `lib/theme/` | Renkler, tema ve ortak bileşenler |
| `test/` | Regresyon, simülasyon ve arayüz akış testleri |

Müzik, efektler ve bütün çizimler bu oyun için üretildi (`design/pixel/`).

Manifesto, Neon Kuğu, Gece Sefası ve Kozmik kurgusal gruplardır.

Yazı tipleri: oyuna özel GirlbandPixel ve [Baloo 2](https://github.com/EkType/Baloo2), SIL Open Font License 1.1.

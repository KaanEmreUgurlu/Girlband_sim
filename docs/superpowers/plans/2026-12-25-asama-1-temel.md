# Aşama 1: Temel, uygulama planı

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Yürütme: bu oturumda, sırayla.

**Goal:** Piksel yazı tipi, bileşenler, 60 karakter ve yeni açılış/ana menü/ayarlar; diğer ekranlar yeni renklerle oynanabilir kalır.

**Architecture:** Python (`design/pixel/`) hazır varlık üretir, Flutter tam sayı pikselde çizer. `lib/pixel/` ekranlardan bağımsız araç takımıdır; taşınan ekranlar `lib/screens/` altına geçer.

**Tech Stack:** Flutter 3.44, Riverpod 2, Python + Pillow + numpy + fontTools (yalnızca üretimde).

**Spec:** `docs/superpowers/specs/2026-12-25-pixel-pop-tasarim.md`

## Global Constraints
- Veritabanı şeması değişmez; `imagePath` değeri (`assets/idols/N.png`) karakter kimliği olarak kalır.
- Yumuşak gradyan ve bulanık gölge yok; yeni bağımlılık yok; dokunma alanı en az 48 dp.
- 360 dp genişlikte taşma yok; her görevden sonra `flutter analyze` ve bütün testler temiz.

## Review Focus
- Çok küçük/büyük ekran yoğunluğu: piksel birimi tam sayı kalır, en az 1 olur.
- Eski kayıttaki 1..45 dışı, boş veya bozuk `imagePath`: çökmez, yedek gösterir.
- 24 harflik ajans adı ana menü butonunda taşmaz.
- Sistem yazı büyütmesi 1.5x iken menü ve ayarlar taşmaz.
- Eski açık tema tercihi (`darkTheme=false`) kayıtlıyken yeni görünüm bozulmaz.

## Görevler
- [x] **1. Yazı tipi:** `design/pixel/yazi_tipi.py` → `assets/fonts/GirlbandPixel.ttf` (em = 10 piksel). Üretici, `lib/` içindeki emoji olmayan her karakterin yazı tipinde bulunduğunu denetler, eksikte hata verir.
- [x] **2. Karakterler:** `design/pixel/karakterler.py` → `assets/portraits/1..60.png` (320x64: normal, mutlu, yorgun, kızgın, üzgün). 60 görselin birbirinden farklı olduğu denetlenir.
- [x] **3. `lib/pixel/pixel.dart`:** `double pixelUnit(BuildContext)`, `PixelPanel`, `PixelButton`, `PixelIcon(PixelGlyph)`, `PixelText`, `PixelPortrait(imagePath, mood)`, `Mood moodOf(int mood, int fatigue)`, `int? portraitId(String?)`. Test: `test/pixel_test.dart`.
- [x] **4. Tema:** tek neon palet, köşeli kenarlar, gölgesiz; `GameBackground` piksel gece göğü; `CharacterAvatar` yeni portreleri gösterir; karakter üretici 60 yüz kullanır.
- [x] **5. Ekranlar:** `lib/screens/` altında açılış, ana menü, ayarlar. Ayarlar: ses, `simpleText`, `calmLights`; tema anahtarı kalkar. Test: `test/menu_test.dart` (360x740, uzun ad, 1.5x yazı).
- [x] **6. Doğrulama:** ayrı paket kimliğiyle emülatörde ekran görüntüsü; mevcut kurulum ve kayıt silinmez.

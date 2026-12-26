# 1.11.0 — Tek "Kariyer" menüsü

**Amaç:** Menüyü sadeleştirmek; iki mod aynı mantıkla çalışsın.

- Ana menü: Devam Et (son oynanan) · Kariyer · Geçmiş · Nasıl Oynanır · Ayarlar.
- Kariyer → Menajer Kariyeri | İdol Kariyeri. Her birinde 3 kayıt yeri.
- İdol ekranı: mevcut yerler, biten kariyer kartları, jüri.
- Menajer: 3 kariyer yan yana; eski aktif kariyer 1. yere geçer; silinen arşivlenir.
- Genel Başarımlar ekranı kalkar; anlamlı hedefler menajer kariyeri başarımlarına ek (çekirdek olmayan) olarak taşınır. Kariyerler arası olanlar düşer. Eski veri silinmez.
- İdol → menajer seçmelerindeki "tanıdık yüz" bağı kalır.

## Yaklaşımlar
Tek veritabanı + seçili kariyer kimliği (seçilen; geçmiş ortak kalır, ortak tablolar testle denetlenir) | yer başına ayrı veritabanı (izole ama geçmiş bölünür).

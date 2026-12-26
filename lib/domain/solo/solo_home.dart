import 'solo_state.dart';

class Home {
  final String name, text;
  final int deposit, rent, comfort;
  const Home(this.name, this.text, this.deposit, this.rent, this.comfort);
}

/// Kira hazırlıkta haftalık, kariyerde yarım aylıktır.
const List<Home> kHomes = [
  Home('Bodrum katı', 'Ucuz, nemli ve boru sesli.', 0, 120, 0),
  Home('Küçük oda', 'Dar ama senin.', 800, 250, 2),
  Home('Stüdyo daire', 'İki pencere, bol ışık.', 6000, 600, 5),
  Home('Manzaralı daire', 'Şehir ayaklarının altında.', 25000, 1500, 9),
  Home('Çatı katı', 'Boydan boya cam. Yıldızlara komşu.', 90000, 3500, 14),
  Home('Deniz kenarında villa', 'Palmiyeler, avize ve kendi havuzun.', 320000,
      8000, 20),
];

class HomeItem {
  final String key, name, text;
  final int price, comfort;
  const HomeItem(this.key, this.name, this.text, this.price, this.comfort);
}

/// Çizim sırası da budur (halı en altta).
const List<HomeItem> kHomeItems = [
  HomeItem('hali', 'Pembe halı', 'Ev daha sıcak', 500, 2),
  HomeItem('poster', 'Konser posteri', 'Hayalini hatırlatır', 150, 1),
  HomeItem('isik', 'Işık zinciri', 'Akşamlar güzelleşir', 250, 1),
  HomeItem('neon', 'Neon yıldız', 'Fotoğraflarda çok güzel', 1800, 3),
  HomeItem('bitki', 'Saksı bitkisi', 'Ona isim verebilirsin', 200, 1),
  HomeItem('ayna', 'Ampullü ayna', 'Evde çalışma daha verimli', 700, 1),
  HomeItem('yayin', 'Yayın köşesi', 'Videoların daha çok izlenir', 1200, 1),
  HomeItem('disko', 'Disko topu', 'Her akşam parti', 2500, 3),
  HomeItem('klavye', 'Klavye', 'Şarkı yazmak hızlanır', 3200, 2),
  HomeItem('kedi', 'Kedi', 'Yatağın yeni sahibi', 900, 5),
  HomeItem('raf', 'Ödül rafı', 'Dolmayı bekliyor', 1500, 2),
];

class Treat {
  final String key, name, text;
  final int price;
  final bool once;
  const Treat(this.key, this.name, this.text, this.price, {this.once = false});
}

const List<Treat> kTreats = [
  Treat('icecek', 'Enerji içeceği', 'Enerji +30. Üst üste içme', 250),
  Treat('cicek', 'Sevgiline çiçek', 'Aranız ısınır', 600),
  Treat('anne', 'Annene para gönder', 'Annenle ilişkin güçlenir', 800),
  Treat('ders', 'Özel ders', 'En iyi yeteneğin gelişir', 900),
  Treat('stil', 'Stilist', 'Karizma +4, yaşam tarzı +3', 1200),
  Treat('tatil', 'Kısa tatil', 'Moral ve enerji tazelenir', 2600),
  Treat('bagis', 'Müzik bursu ver', 'İmaj +8, hayranlar sever', 3000),
  Treat('taki', 'Yıldız kolye', 'Yaşam tarzı +12', 12000, once: true),
  Treat('anne_ev', 'Annene deniz evi', 'Hep istediği balkon', 150000,
      once: true),
  Treat('studyo', 'Kendi stüdyon', 'Her şarkının kalitesi artar', 250000,
      once: true),
  Treat('marka', 'Kendi markan', 'Her ay +6.000₺ kazandırır', 400000,
      once: true),
];

int comfortOf(SoloState s) =>
    kHomes[s.home].comfort +
    kHomeItems
        .where((i) => s.items.contains(i.key))
        .fold(0, (t, i) => t + i.comfort);

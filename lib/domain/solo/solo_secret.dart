part of 'solo_game.dart';

/// Yakınındaki birinin sakladığı şey. İpuçları tek tek gelir; ne olduğunu
/// oyuncu tahmin eder.
class SecretKind {
  final String key;

  /// Yüzleşirken seçilen tahmin.
  final String guess;
  final List<String> clues;
  final String truth, burst;
  final Fx good, bad; // doğru yüzleşme, kendiliğinden patlama
  final String badge;
  const SecretKind(this.key, this.guess, this.badge, this.clues, this.truth,
      this.good, this.burst, this.bad);
}

const List<SecretKind> kSecretKinds = [
  SecretKind(
      'sizdiran',
      'Basına haber sızdırıyor',
      'Haber kaynağı',
      [
        '{kim} yanına gelince telefonu ters çevirdi. Ekranda bir saat ve "yarın yayında" yazıyordu.',
        'Yalnız {kim} ile konuştuğun bir şey sabah manşetteydi. Kelimesi kelimesine.',
        '{kim} bir muhabire adıyla seslendi. Muhabir de "Yine görüşürüz" dedi.',
      ],
      '{kim} uzun süre halıya baktı. "Önce küçük şeylerdi, sonra durduramadım." O gün muhabirin numarasını birlikte sildiniz.',
      Fx(lead: 8, image: 6, rel: {'sir': 14, 'basin': 6}),
      'Muhabir kaynağını açıkladı: {kim}. Yıllardır okuduğun haberlerin yarısını o vermiş.',
      Fx(mood: -14, image: -7, rel: {'sir': -25})),
  SecretKind(
      'yardim',
      'Sana gizlice yardım ediyor',
      'Gizli el',
      [
        'Ödenmesi gereken bir fatura çoktan ödenmiş. Görevli "Bir arkadaşınız" dedi.',
        'Hakkındaki en kötü yorumların altında hep aynı kişi seni savunuyor. {kim} gibi yazıyor.',
        '{kim} cebinden senin eski seçme numaranı düşürdü. "Uğur getiriyor" deyip geri aldı.',
      ],
      '{kim} kızardı: "Bilmeni istemedim, teşekkür edersin diye korktum." Teşekkür ettin. Ağladı.',
      Fx(mood: 18, energy: 8, rel: {'sir': 22}),
      'Eski bir makbuz ortaya çıktı: En zor ayında kiranı {kim} ödemiş. Bunca zaman sustu, sen de fark etmedin.',
      Fx(mood: 4, rel: {'sir': 6})),
  SecretKind(
      'borc',
      'Borç içinde',
      'Boş zarf',
      [
        '{kim} çok sevdiği kulaklığını satmış. "Zaten ağırdı" dedi.',
        'Telefonu susmuyor, {kim} açmıyor. Arayanın adı yalnızca "AÇMA".',
        '{kim} yemekte su istedi, "Tokum" dedi. Sonra senin tabağına baktı.',
      ],
      '{kim} rakamı fısıldadı. Birlikte bir ödeme planı yaptınız. İlk kez rahat uyumuş.',
      Fx(lead: 8, mood: 6, rel: {'sir': 20}),
      'Kapıya icra memuru geldi. {kim} ayakkabılarını giyip çıktı, iki gün dönmedi.',
      Fx(mood: -10, rel: {'sir': -10, 'all': -4})),
  SecretKind(
      'gorusme',
      'Başka bir ajansla görüşüyor',
      'Kapalı kapı',
      [
        '{kim} çantasında iki kartvizit taşıyor. Biri sizin ajansınızın değil.',
        '"Sözleşme kaç yılda biter?" {kim} bunu üçüncü kez sordu.',
        '{kim} "dişçiye" gitti. Döndüğünde elinde rakip binanın ziyaretçi kartı vardı.',
      ],
      '{kim} dosyayı masaya koydu. "Beni istiyorlar ama ben burada istenmek istiyorum." Dosyayı birlikte yırttınız.',
      Fx(lead: 10, rel: {'sir': 18, 'all': 4}),
      'Görüşmenin fotoğrafı basında: {kim} rakip ajansın kapısında, elinde kalem.',
      Fx(mood: -10, image: -4, rel: {'sir': -18, 'all': -6})),
  SecretKind(
      'yazar',
      'Takma adla şarkı yazıyor',
      'Hayalet kalem',
      [
        'Listedeki bir şarkının sözü {kim} geçen hafta söylediği cümleyle aynı.',
        '{kim} gece yarısı peçeteye bir şeyler yazıyor. Yaklaşınca peçeteyi yedi.',
        'Ödül töreninde "Kuzey" adlı söz yazarı gelmedi. {kim} o an ayağa kalkıp oturdu.',
      ],
      '"Kuzey benim." {kim} defterini ilk kez birine gösterdi. Bir sayfası senin için yazılmış.',
      Fx(song: 28, mood: 10, rel: {'sir': 16}),
      'Gizemli söz yazarı kimliğini açıkladı: {kim}. Röportajda "Kimse sormadı" dedi. Sen de sormamıştın.',
      Fx(mood: -5, rel: {'sir': -9})),
  SecretKind(
      'hesap',
      'Senin hayran hesabını yönetiyor',
      'Bir numaralı hayran',
      [
        'En büyük hayran hesabın, yalnız kuliste olanların görebileceği bir açıdan fotoğraf attı.',
        'Hesap sustuğunda {kim} uçaktaydı. Uçak indi, hesap uyandı.',
        '{kim} telefonunu açık unutmuş. İçinde senin fotoğraflarınla dolu bir klasör var, adı "taslaklar".',
      ],
      '{kim} yakalandı ve güldü: "Birinin güzel açılarını seçmesi lazımdı." Hesap artık resmî.',
      Fx(fans: 3500, mood: 12, rel: {'sir': 15, 'hayran': 6}),
      'Hesap yanlışlıkla {kim} adına giriş yaptı. İnternet bütün gün güldü, o bütün gün saklandı.',
      Fx(fans: 900, mood: 3, rel: {'sir': -5})),
  SecretKind(
      'aile',
      'Çok ünlü bir ailenin çocuğu',
      'Saklı soyadı',
      [
        '{kim} soyadını soran formu boş bırakıp teslim etti.',
        'Kuliste yaşlı bir oyuncu durdu, {kim} ile uzun uzun bakıştı ve "Aynı annen" dedi.',
        '{kim} televizyondaki eski filmi kapattı. Film bitmesine iki dakika vardı.',
      ],
      '"Beni ben olduğum için seçsinler istedim." {kim} o gece size annesinin eski filmini kendisi açtı.',
      Fx(mood: 8, image: 5, rel: {'sir': 18, 'basin': 4}),
      'Dergi kapağı: {kim} ve ünlü ailesi. Altında "Torpil mi?" yazıyor. Seni de sordular.',
      Fx(mood: -7, image: -6, rel: {'sir': -8})),
  SecretKind(
      'rakip',
      'Rakip gruptan biriyle görüşüyor',
      'Yasak bölge',
      [
        '{kim} rakip grubun yeni şarkısını, çıkmadan bir gün önce mırıldanıyordu.',
        '{kim} yeni bir ceketle geldi. Etiketinde başka bir ajansın adı yazıyor.',
        'Kuliste iki kahve aldı. Biri rakip kulise girdi, {kim} eli boş döndü.',
      ],
      '{kim} fısıldadı: "Müzikten hiç konuşmuyoruz, söz." Artık size yalan söylemek zorunda değil.',
      Fx(mood: 7, rel: {'sir': 17}),
      'İki grubun hayranları aynı fotoğrafa bakıyor: {kim} ve rakip gruptan biri, el ele.',
      Fx(mood: -5, image: -5, fans: 700, rel: {'sir': -14, 'all': -4})),
];

SecretKind secretKind(String key) =>
    kSecretKinds.firstWhere((k) => k.key == key);

extension SoloSecrets on SoloGame {
  static const int secretGap = 16;

  Secret? get secret => s.secrets.where((x) => x.open).firstOrNull;
  List<Secret> get solvedSecrets =>
      s.secrets.where((x) => x.state == 'cozuldu').toList();

  int? secretFace(Secret x) =>
      s.mates.where((p) => p.name == x.who).firstOrNull?.portrait ??
      (x.who == s.friend ? s.friendPortrait : faceOf(s, x.who));

  bool _around(String n) =>
      n == s.friend ||
      s.cast.any((p) => p.name == n) ||
      !boss && s.mates.any((p) => p.name == n);

  String secretText(Secret x, String t) => t.replaceAll('{kim}', x.who);
  List<String> cluesOf(Secret x) => [
        for (final c in secretKind(x.kind).clues.take(x.clues)) secretText(x, c)
      ];

  void _secretTurn(List<String> notes) {
    final x = secret;
    if (x == null) {
      final from = s.secrets.isEmpty ? 5 : s.secrets.last.turn + secretGap;
      if (s.turn < from || _rng.nextDouble() > .3) return;
      final done = {for (final o in s.secrets) o.kind};
      final kinds = kSecretKinds.where((k) => !done.contains(k.key)).toList();
      final who = {
        if (!boss)
          for (final p in s.mates) p.name,
        s.friend,
        for (final p in s.cast)
          if (p.name != s.partner && p.name != s.ex && p.name != s.rival)
            p.name,
      }.where((n) => !s.secrets.any((o) => o.who == n)).toList();
      if (kinds.isEmpty || who.isEmpty) return;
      final fresh = Secret(who[_rng.nextInt(who.length)],
          kinds[_rng.nextInt(kinds.length)].key, s.turn);
      s.secrets = [...s.secrets, fresh];
      _clue(fresh, notes);
      return;
    }
    if (!_around(x.who)) {
      x.state = 'gitti'; // gruptan ayrıldı, sırrı da onunla gitti
      return;
    }
    if (x.clues < 3) {
      if (s.turn - x.turn >= 3 && _rng.nextDouble() < .6) _clue(x, notes);
    } else if (s.turn - x.turn >= 9) {
      // Sorulmayan sır kendiliğinden ortaya çıkar.
      x
        ..state = 'patladi'
        ..turn = s.turn;
      final k = secretKind(x.kind);
      final text = secretText(x, k.burst);
      final fx = _secretFx(x, k.bad);
      note(text);
      _post('basin', '${x.who} hakkındaki gerçek ortaya çıktı.');
      notes.add('$text ($fx)');
    }
  }

  void _clue(Secret x, List<String> notes) {
    final text = secretText(x, secretKind(x.kind).clues[x.clues]);
    x
      ..clues += 1
      ..turn = s.turn;
    note('İpucu: $text');
    notes.add('Dikkatini çekti: $text');
  }

  String _secretFx(Secret x, Fx fx) {
    final keep = s.kisi;
    s.kisi = x.who;
    final out = _applyFx(Fx(
        energy: fx.energy,
        mood: fx.mood,
        fans: fx.fans,
        lead: fx.lead,
        song: fx.song,
        image: fx.image,
        rel: {
          for (final e in fx.rel.entries)
            if (e.key != 'all' || !boss)
              e.key == 'sir' ? 'kisi' : e.key: e.value
        }));
    s.kisi = keep;
    return out;
  }

  /// Yüzleşirken önüne gelen üç tahmin; dönemden döneme değişmez.
  List<SecretKind> theories(Secret x) {
    final r = Random(x.who.hashCodeStable * 31 + x.kind.length);
    final wrong = kSecretKinds.where((k) => k.key != x.kind).toList()
      ..shuffle(r);
    return [secretKind(x.kind), ...wrong.take(2)]..shuffle(r);
  }

  String? confrontBlocked(Secret x) => s.event != null || s.pending.isNotEmpty
      ? 'Önce seni bekleyen olaya karar ver.'
      : x.clues < 2
          ? 'Elinde yeterince ipucu yok.'
          : s.used.contains('yuzles')
              ? 'Bu dönem sordun. Biraz zaman ver.'
              : null;

  ({bool right, String text, String effects})? confront(Secret x, String kind) {
    if (!x.open || confrontBlocked(x) != null) return null;
    s.used.add('yuzles');
    if (kind == x.kind) {
      final k = secretKind(kind);
      x
        ..state = 'cozuldu'
        ..turn = s.turn;
      final text = secretText(x, k.truth), fx = _secretFx(x, k.good);
      note('${k.badge}: ${x.who} bana gerçeği anlattı.');
      _snap('sir_${x.kind}', '${k.badge}: ${x.who}', 'kafe',
          faces: [if (secretFace(x) case final f?) f]);
      _clamp();
      return (right: true, text: text, effects: fx);
    }
    x.misses++;
    // İkinci yanlış suçlamadan sonra bir daha konuşmaz.
    final over = x.misses >= 2;
    if (over) x.state = 'kapandi';
    final fx = _secretFx(x, Fx(mood: -5, rel: {'sir': over ? -16 : -9}));
    _clamp();
    return (
      right: false,
      text: over
          ? '${x.who} ceketini aldı: "Bir daha bana hiçbir şey sorma." Sırrı onunla kaldı.'
          : '${x.who} sana uzun uzun baktı. "Benim hakkımda gerçekten bunu mu düşünüyorsun?"',
      effects: fx
    );
  }
}

extension on String {
  // Dart'ın hashCode'u sürümler arasında değişebilir.
  int get hashCodeStable =>
      codeUnits.fold(7, (a, b) => (a * 31 + b) & 0xffffff);
}

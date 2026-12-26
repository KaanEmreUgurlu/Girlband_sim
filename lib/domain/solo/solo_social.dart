part of 'solo_game.dart';

// Akış: yorumlar, cevaplar, kendi gönderilerin.

class ReplyOption {
  final String label;
  final double chance; // iyi sonuç olasılığı
  final Fx good, bad;
  final String yes, no;
  const ReplyOption(this.label, this.good, this.yes,
      {this.chance = 1, this.bad = const Fx(), this.no = ''});
}

/// Yorum türüne göre cevaplar.
const Map<String, List<ReplyOption>> kReplies = {
  'hayran': [
    ReplyOption('Teşekkür et', Fx(fans: 40, rel: {'hayran': 2}),
        'BANA CEVAP YAZDI! Bu ekran görüntüsünü çerçeveleteceğim.'),
    ReplyOption('Kalp bırak', Fx(mood: 2, rel: {'hayran': 1}),
        'Kalp geldi. Bugünlük bana yeter.'),
    ReplyOption('"En sevdiğin an hangisiydi?" diye sor',
        Fx(fans: 60, mood: 3, rel: {'hayran': 3}),
        'Güldüğün an. Hazırlıksızdın, çok gerçekti.'),
  ],
  'hater': [
    ReplyOption('Espriyle geç', Fx(fans: 220, image: 2, mood: 4),
        'Tamam, buna güldüm. Bir şans daha vereceğim.',
        chance: .6,
        bad: Fx(image: -3, mood: -4),
        no: 'Espri anlaşılmadı, ekran görüntüsü dolaşıyor.'),
    ReplyOption('Sert cevap ver', Fx(fans: 320, image: -5, rel: {'basin': -3}),
        'Yıldız sinirlendi! Akşam haberlerinde görüşürüz.'),
    ReplyOption('Nazikçe sor: "Neyi sevmedin?"', Fx(charm: 1, image: 3),
        'Beklemiyordum. Nakarat fena değildi aslında.'),
  ],
  'uye': [
    ReplyOption('Destek ol', Fx(rel: {'post': 5}), 'İyi ki varsın.'),
    ReplyOption('Takıl biraz', Fx(mood: 4, fans: 120, rel: {'post': 4}),
        'Kuliste görüşürüz, intikamım soğuk olacak.',
        chance: .7,
        bad: Fx(rel: {'post': -6}),
        no: 'Bunu herkesin önünde yazman gerekmiyordu.'),
  ],
  'rakip': [
    ReplyOption('Saygıyla yanıtla', Fx(image: 3),
        'Kendisi kibarmış. Yine de biz daha iyiyiz.'),
    ReplyOption('Laf at', Fx(fans: 380, image: -4, mood: 3),
        'Savaş ilan edildi. Patlamış mısır nerede?'),
  ],
  'basin': [
    ReplyOption('Açıklama yap', Fx(image: 2, rel: {'basin': 4}),
        'Açıklama için teşekkürler, haberi güncelledik.'),
    ReplyOption(
        'Yalanla', Fx(image: 5, fans: 100), 'Kaynağımız geri adım attı.',
        chance: .55,
        bad: Fx(image: -6, rel: {'basin': -5}),
        no: 'Elimizde fotoğraf var. Yarın yayında.'),
  ],
  'unlu': [
    ReplyOption('Geri yaz', Fx(fans: 90, rel: {'post': 6}),
        'Bu hafta görüşüyoruz, kaçmak yok.'),
    ReplyOption('Paylaşımını paylaş', Fx(fans: 260, rel: {'post': 3}),
        'Seninkiler buraya geldi, hoş geldiler!'),
  ],
  'anne': [
    ReplyOption('"Yedim, merak etme"', Fx(mood: 5, rel: {'anne': 5}),
        'Aferin kuzuma. Üstünü de ört.'),
    ReplyOption('Kalp gönder', Fx(mood: 3, rel: {'anne': 3}),
        'Bu kalp nasıl yapılıyor? Komşuya sordum.'),
  ],
  'dost': [
    ReplyOption('Eski günlerden bir anı yaz', Fx(mood: 5, rel: {'friend': 6}),
        'Bunu unutmamana inanamıyorum.'),
    ReplyOption('Yakında görüşelim de', Fx(rel: {'friend': 2}),
        'Hep öyle diyorsun. Ama bekliyorum.'),
  ],
};

/// Belli yorumların kendi cevapları.
const Map<String, List<ReplyOption>> kPostReplies = {
  'Konser ne zaman? Kumbara kırıldı, hazırım.': [
    ReplyOption('"Yakında, kulağın bizde olsun"',
        Fx(fans: 80, rel: {'hayran': 3}), 'Kumbarayı yeniden dolduruyorum!'),
    ReplyOption('"Söz veremem ama istiyorum"',
        Fx(image: 2, rel: {'hayran': 2}), 'Dürüst cevap. Beklerim.'),
  ],
  'Bugün moralim bozuktu, {name} videosuna denk geldim. Düzeldi.': [
    ReplyOption('"Ne oldu, anlatmak ister misin?"',
        Fx(image: 3, rel: {'hayran': 4}), 'Sorduğun için bile iyi geldi.'),
    ReplyOption('"Yarın daha iyi olacak"', Fx(mood: 3, rel: {'hayran': 2}),
        'Bunu senden duymak başka.'),
  ],
  '{name} elenmesin, daha yeni alışıyorum.': [
    ReplyOption('"Elimden geleni yapacağım"', Fx(fans: 50, rel: {'hayran': 3}),
        'Yaparsın! Burada bekliyorum.'),
    ReplyOption('Cevap yazmadan beğen', Fx(mood: 2), 'Beğendi. Gördü beni!'),
  ],
  '{name} ilk elemede gider, yazın bir kenara.': [
    ReplyOption('"Yazdım, görüşürüz"', Fx(fans: 90, mood: 3, image: -2),
        'Cesaretliymiş. Bekleyip göreceğiz.'),
    ReplyOption('Görmezden gel', Fx(mood: -2, image: 2),
        'Ses yok. Sıkıldım, gidiyorum.'),
  ],
};

/// Paylaşabileceğin gönderiler.
enum ShareKind {
  selfie('Ayna karşısında', 'Karizma işe yarar'),
  kulis('Kulisten bir kare', 'Hayranlar içeriyi sever'),
  dert('İçini dök', 'Rahatlatır, bazen yanlış anlaşılır'),
  grup('Grup fotoğrafı', 'Uyumu güçlendirir'),
  sevgili('Onunla bir kare', 'Aşkını ilan et');

  const ShareKind(this.label, this.hint);
  final String label, hint;
}

const _nick = [
  'yıldıztozu', 'neonkalp', 'gecekuşu', 'nakaratçı', 'pembebulut', //
  'sonsıra', 'plakdolabı', 'mordüş', 'kasetçalar', 'ikincibis',
  'fısıltı07', 'limonata', 'uykusuz', 'ayışığı', 'köşebaşı',
];

const _fanTrainee = [
  '{agency} adayları arasında {name} gözüme çarptı.',
  '{name} elenmesin, daha yeni alışıyorum.',
  'Prova videosunda arkada biri vardı, adı {name} galiba.',
  'Henüz kimse bilmiyor ama ben {name} diyorum.',
];
const _fanCar = [
  'Bu hesabı küçükken takip ettim diye anlatacağım.',
  '{name} güldüğü an ekran görüntüsü aldım, duvar kâğıdım oldu.',
  '{name} ve {mate} aynı karede, internet kapanabilir.',
  'Videoyu kardeşime izlettim, o da takip etti.',
];
const _fanSong = [
  '{group} çalınca bütün servis sustu, sonra hep birlikte söyledik.',
  'Sınavdan önce {group} dinledim, geçtim. Bilim açıklasın.',
  'Bugün moralim bozuktu, {name} videosuna denk geldim. Düzeldi.',
  'Konser ne zaman? Kumbara kırıldı, hazırım.',
];
const _hateTrainee = [
  '{name} ilk elemede gider, yazın bir kenara.',
  '{name} kameraya fazla bakıyor.',
];
const _hate = [
  'Sırf magazin. {name} canlıda da böyle mi söylüyor?',
  'Her şarkı aynı. Uyanınca başka şarkı sandım, aynısıymış.',
  '{group} abartılıyor. Söyledim, rahatladım.',
  '{name} dans mı ediyor, otobüs mü bekliyor?',
];
const _rivalFan = [
  'Manifesto varken {group} dinleyen var mı gerçekten?',
  'Neon Kuğu bu dansı uykusunda yapar.',
  'Kozmik tek mısrada {group} albümünü geçer.',
];
const _press = [
  'İddia: {group} içinde soğuk rüzgârlar esiyor.',
  '{name} dün gece restorandan arka kapıdan çıktı.',
  'Kulis: {name} için yeni bir marka sırada mı?',
];
const _mateTalk = [
  'Provadan sonra yürüyemiyorum. {name} hâlâ dans ediyor, durdurun.',
  'Kulisteki son kurabiyeyi kim yedi? {name}, sana bakıyorum.',
  'Bugün sesim gitti, {name} çay yaptı. Bu kadar.',
];
const _starTalk = [
  '{name} ile dün gece çok güldük. Fotoğrafları paylaşsam mı?',
  'Bu hafta kulaklığımda tek şarkı var, {name} biliyor.',
  '{name}, bana bir bilet borcun var!',
];
const _momTrainee = [
  'Kuzum orada yemekler nasıl? Sana börek yollasam alırlar mı?',
  'Provadan çıkınca ara. Saat kaç olursa olsun.',
];
const _momNew = [
  'Seni ekranda gördüm, sesi sonuna kadar açtım.',
  'Babaannen videonu üç kez izletti. Telefonu geri alamadım.',
];
const _momTalk = [
  'Kuzum televizyonda zayıf göründün. Yemek yiyor musun?',
  'Komşular soruyor, evet, benim çocuğum o.',
];
const _friendTalk = [
  'Bugün eski kafenin önünden geçtim. Masamız boştu.',
  'Seni ekranda gördüm. El salladım, görmedin tabii.',
];

extension SoloSocial on SoloGame {
  static const int repliesPerTurn = 4;

  int get repliesLeft =>
      repliesPerTurn - s.used.where((x) => x.startsWith('cevap:')).length;
  int get unread => s.posts
      .where((p) => p.reply < 0 && p.kind != 'ben' && p.turn == s.week)
      .length;

  void _post(String kind, String text, {String? name, int? portrait}) {
    final n = name ??
        switch (kind) {
          'basin' => 'Sahne Haber',
          _ => _nick[_rng.nextInt(_nick.length)],
        };
    final likes = kind == 'ben'
        ? 0
        : (3 + sqrt(s.fans) * (.4 + _rng.nextDouble() * 1.6)).round();
    s.posts = [
      Post(kind, n, fill(text), s.week, likes, portrait: portrait),
      ...s.posts
    ].take(36).toList();
  }

  String _pick(List<String> l) {
    final recent = {for (final p in s.posts.take(24)) p.text};
    final fresh = l.where((t) => !recent.contains(fill(t))).toList();
    final from = fresh.isEmpty ? l : fresh;
    return from[_rng.nextInt(from.length)];
  }

  /// Haftanın yorumları. Kursiyeri henüz kimse konuşmaz.
  void _feed() {
    if (s.phase == SoloPhase.hazirlik) return;
    final hot = s.image < 35;
    final sung = s.songs.isNotEmpty;
    final mom = !s.flags.contains('anne_yok') && _rng.nextDouble() < .16;
    if (trainee) {
      _post('hayran', _pick(_fanTrainee));
      if (_rng.nextDouble() < (hot ? .5 : .15) && s.fans > 2000) {
        _post('hater', _pick(_hateTrainee));
      }
      if (mom) {
        _post('anne', _pick(_momTrainee),
            name: 'Annen', portrait: motherPortrait);
      }
      return;
    }
    if (s.mates.isNotEmpty && s.path != SoloPath.solo) {
      s.who ??= s.mates.first.name;
    }
    _post('hayran', _pick([..._fanCar, if (sung) ..._fanSong]));
    if (sung && _rng.nextDouble() < (hot ? .9 : .5) && s.fans > 5000) {
      if (_rng.nextBool()) {
        _post('rakip', _pick(_rivalFan));
      } else {
        _post('hater', _pick(_hate));
      }
    }
    if (s.path != SoloPath.solo && _rng.nextDouble() < .4) {
      final m = s.mates[_rng.nextInt(s.mates.length)];
      _post('uye', _pick(_mateTalk), name: m.name, portrait: m.portrait);
    }
    if (s.fans >= 10000 && _rng.nextDouble() < (hot ? .5 : .22)) {
      _post('basin', _pick(_press));
    }
    if (s.circle.isNotEmpty && _rng.nextDouble() < .35) {
      final c = contactOf(s.circle[_rng.nextInt(s.circle.length)])!;
      _post('unlu', _pick(_starTalk), name: c.name, portrait: c.portrait);
    }
    if (mom) {
      _post('anne', _pick(s.fans >= 100000 ? _momTalk : _momNew),
          name: 'Annen', portrait: motherPortrait);
    }
    if (s.bond > 15 && _rng.nextDouble() < .12) {
      _post('dost', _pick(_friendTalk),
          name: s.friend, portrait: s.friendPortrait);
    }
  }

  // Olaydan sonra internetin tepkisi.
  void _buzzAfter(String title, int image) {
    if (s.phase == SoloPhase.hazirlik) return;
    if (image <= -6) {
      _post('hater', '"$title" meselesi için hâlâ açıklama bekliyoruz.');
    } else if (image >= 5) {
      _post('hayran', '{name} bu hafta kalbimi kazandı. Örnek olsun.');
    }
  }

  /// Cevaplar önce yorumun kendisine, yoksa türüne göre.
  List<ReplyOption> repliesFor(Post p) =>
      kPostReplies.entries
          .where((e) => fill(e.key) == p.text)
          .firstOrNull
          ?.value ??
      kReplies[p.kind] ??
      const [];

  /// Yoruma cevap verir; etkilerin özetini döndürür.
  String? answer(Post p, int i) {
    if (p.reply >= 0) return null;
    if (repliesLeft <= 0) return 'Şimdilik yeterince ekrana baktın.';
    final o = repliesFor(p)[i];
    s.used.add('cevap:${s.used.length}:${p.text.hashCode}');
    final ok = _rng.nextDouble() < o.chance;
    if (const {'Laf at', 'Sert cevap ver'}.contains(o.label)) {
      _trait(Persona.asi, 1);
    }
    p
      ..reply = i
      ..answer = ok ? o.yes : o.no;
    return _applyFx(ok ? o.good : o.bad, post: p.name);
  }

  String _applyFx(Fx f, {String? post, String? postKey}) {
    final parts = <String>[];
    void ch(String n, int v) {
      if (v != 0) parts.add('$n ${v > 0 ? '+' : '−'}${v.abs()}');
    }

    // Küçük hesabın paylaşımı az kişiye ulaşır.
    final reach = f.fans > 0 ? (s.fans / 3000).clamp(.1, 1.0) : 1.0;
    final fans = f.fans == 0
        ? 0
        : (f.fans *
                reach *
                (1 + sqrt(s.fans) / 180) *
                (persona == Persona.asi && f.fans > 0 ? 1.25 : 1))
            .round();
    s
      ..fans += fans
      ..mood += f.mood
      ..charm += f.charm
      ..image += f.image
      ..energy += f.energy
      ..money += f.money
      ..lead += f.lead
      ..song += f.song
      ..fear += f.fear;
    if (f.skill case final n?) {
      s.skills[s.best] = min(100, s.skills[s.best]! + n);
      ch(s.best.label, n);
    }
    ch('Enerji', f.energy);
    ch('Para', f.money);
    ch('Takipçi', fans);
    ch('Moral', f.mood);
    ch('Karizma', f.charm);
    ch('İmaj', f.image);
    ch('Beste', f.song);
    f.rel.forEach((k, v) {
      final key = k == 'post' && post != null ? postKey ?? keyOf(s, post) : k;
      _eventRel(key, v);
      ch(key == k ? relLabel(k) : post!, v);
    });
    _clamp();
    return parts.join(' · ');
  }

  String? shareBlocked(ShareKind k) => s.used.contains('paylas')
      ? 'Bu dönem zaten paylaşım yaptın.'
      : s.energy < 4
          ? 'Telefonu tutacak hâlin yok.'
          : null;

  List<ShareKind> get shares => [
        ShareKind.selfie, ShareKind.kulis, ShareKind.dert, //
        if (career && s.path != SoloPath.solo) ShareKind.grup,
        if (s.love >= 2) ShareKind.sevgili,
      ];

  String share(ShareKind k) {
    final why = shareBlocked(k);
    if (why != null) return why;
    s
      ..used.add('paylas')
      ..energy -= 4;
    final base = 60 + s.charm * 3;
    final (text, fx) = switch (k) {
      ShareKind.selfie => (
          'Bugünün ışığı güzeldi.',
          Fx(fans: base + 60, charm: 1)
        ),
      ShareKind.kulis => (
          'Perdenin arkası: iki kahve, bir panik, bol kahkaha.',
          Fx(fans: base, rel: const {'hayran': 4})
        ),
      ShareKind.dert => _rng.nextDouble() < .7
          ? (
              'Bazen gülümsemek de çalışmak. Bugün çalışmıyorum.',
              const Fx(fans: 90, mood: 10, image: 2, rel: {'hayran': 3})
            )
          : (
              'Kimseye bir şey anlatamıyorum artık.',
              const Fx(fans: 180, mood: 6, image: -5)
            ),
      ShareKind.grup => (
          'Beşimiz, tek kare, sıfır filtre.',
          Fx(fans: base, rel: const {'all': 3})
        ),
      ShareKind.sevgili => (
          s.flags.contains('ask_acik')
              ? 'Yine biz.'
              : 'Saklamaktan yoruldum. Bu, {partner}.',
          s.flags.contains('ask_acik')
              ? const Fx(fans: 150, mood: 4, rel: {'sevgili': 5})
              : const Fx(
                  fans: 900, mood: 10, rel: {'sevgili': 14, 'hayran': -4})
        ),
    };
    if (k == ShareKind.sevgili) s.flags.add('ask_acik');
    _post('ben', text, name: s.name, portrait: s.portrait);
    final out = _applyFx(fx);
    final mine = s.posts.first;
    s.posts = [
      Post('ben', mine.name, mine.text, mine.turn,
          (s.fans * .05).round() + 12 + _rng.nextInt(20),
          portrait: s.portrait),
      ...s.posts.skip(1)
    ];
    // Kursiyerin paylaşımına yabancılar yorum yazmaz.
    if (s.phase == SoloPhase.hazirlik) return out;
    _post(
        'hayran',
        const [
          'Bildirim gelince otobüsten iniyordum, inemedim.',
          'Bugünkü mutluluk dozum tamam.',
          'Bu kare duvarıma gidiyor.',
        ][_rng.nextInt(3)]);
    _clamp();
    return out;
  }
}

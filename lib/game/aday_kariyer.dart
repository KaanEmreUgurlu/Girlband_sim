part of '../main.dart';

// Aday modunun kariyer ekranları: büyük anlar, ilişkiler, ev ve özgeçmiş.

typedef _Done = void Function(
    String title, String text, String effects, bool good);

/// Zamanı durduran anlar: parça paylaşımı, sahne, düello, ödül, sözleşme.
class _BigMoment extends StatefulWidget {
  final SoloGame g;
  final VoidCallback onStage, onDuel, onAwards, onRecord;
  final ValueChanged<String> onRest;
  final void Function(int) onOffer;
  final void Function(Gig) onShow;
  final VoidCallback onCancel, onSkipTour;
  final void Function(TourRoute) onRoute;
  final void Function(int) onRoad;
  final void Function(SingMode) onNight;
  final void Function(Skill?) onFace;
  final _Done onDone;
  final void Function(ClipPlace, ClipConcept, ClipBudget, bool) onClip;
  final VoidCallback onRefresh;
  const _BigMoment(this.g,
      {super.key,
      required this.onClip,
      required this.onRefresh,
      required this.onStage,
      required this.onRest,
      required this.onDuel,
      required this.onAwards,
      required this.onRecord,
      required this.onOffer,
      required this.onShow,
      required this.onCancel,
      required this.onSkipTour,
      required this.onRoute,
      required this.onRoad,
      required this.onNight,
      required this.onFace,
      required this.onDone});
  @override
  State<_BigMoment> createState() => _BigMomentState();
}

class _BigMomentState extends State<_BigMoment> {
  SongPart? _part;

  static String _odds(double p) => p >= .7
      ? 'şansın yüksek'
      : p >= .45
          ? 'yarı yarıya'
          : 'zor';

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final g = widget.g, s = g.s;
    Widget panel(String title, List<Widget> kids,
            [List<Color> ramp = Px.gold]) =>
        PixelPanel(
          ramp: ramp,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PixelText(title, scale: 2),
            SizedBox(height: 4 * u),
            for (final k in kids) ...[k, SizedBox(height: 3 * u)],
          ]),
        );
    PixelButton go(String label, VoidCallback f,
            [List<Color> ramp = Px.lilac]) =>
        PixelButton(label: label, ramp: ramp, maxLines: 3, onTap: f);

    Widget guest(Contact c, String text) => Row(children: [
          PixelPortrait(id: c.portrait, size: 52 * u, mood: Mood.happy),
          SizedBox(width: 5 * u),
          Expanded(child: PixelText(text)),
        ]);

    switch (s.pending.first) {
      case 'klip':
        return _ClipView(g, onShoot: widget.onClip, onSkip: () {
          g.skipClip();
          widget.onRefresh();
        });
      case 'kulup':
        return _FoundClub(g,
            onDone: () => widget.onDone(
                s.club!,
                'Bir saat içinde bütün profil resimleri aynı renge döndü.',
                'Hayranlar +10 · Hayran buluşması açıldı',
                true));
      case 'dogum' || 'sinav' || 'dugun' || 'bulusma':
        return PixelPanel(
          ramp: Px.gold,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final w in _lifeMoment(g, u, widget.onDone)) ...[
              w,
              SizedBox(height: 3 * u)
            ],
          ]),
        );
      case 'yazim':
        return _WriteSong(g,
            onDone: (vote) => widget.onDone(
                '"${s.draft!.title}"',
                s.path == SoloPath.solo
                    ? 'Sözler tamam. Şimdi nasıl duyulacağına karar vereceksin.'
                    : 'Sözleri masaya koydun. Herkes önce kendi satırını aradı. Bölümler yakında dağıtılacak.',
                vote,
                true));
      case 'kayit':
        return panel('Kayıt odası', [
          PixelText(
              'Kırmızı ışık yandı. "${s.draft?.title}" için senin bölümün: ${g.takeSkill.label}.'),
          if (s.draft case final d?) _LyricSheet(d.lines, s.name),
          go('Kayda gir', widget.onRecord, Px.pink),
        ]);
      case 'teklif':
        final c = contactOf(s.star!)!;
        void reply(bool yes) => widget.onDone(
            yes ? 'İlk akşam yemeği' : 'Nazik bir hayır',
            g.answerCrush(yes),
            yes ? '${c.name} ile flört ediyorsun' : '',
            true);
        return panel(
            'Beklenmedik mesaj',
            [
              guest(c,
                  '${c.name}, ${c.job.toLowerCase()}. ${fmtMoney(c.fans)} takipçiden beri seni izliyormuş.'),
              PixelText(
                  '"${s.name}, uzun zamandır yazmak istiyordum. Senden hoşlanıyorum. Benimle yemeğe çıkar mısın?"'),
              go('Kabul et', () => reply(true), Px.pink),
              go('"Arkadaş kalalım"', () => reply(false)),
              const PixelText(
                  'Kabul edersen onunla ilgilenmen gerekir. Aranmayan aşk en hızlı soğuyan ilişkidir.',
                  color: Px.textSoft),
            ],
            Px.pink);
      case 'yeni_kisi':
        final c = contactOf(s.star!)!;
        void reply(bool yes) => widget.onDone(
            yes ? 'Çevren genişliyor' : 'Mesafe', g.meetContact(yes), '', true);
        return panel('Yeni bir tanışma', [
          guest(c, '${c.name}\n${c.job}'),
          PixelText('"${c.hello}"'),
          go('Tanış', () => reply(true), Px.pink),
          go('Mesafeni koru', () => reply(false)),
        ]);
      case 'yildiz':
        return panel(
            'Yıldız seviyesi ${g.star}',
            [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < 5; i++)
                  Padding(
                    padding: EdgeInsets.all(2 * u),
                    child: PixelIcon(PixelGlyph.star,
                        scale: 2,
                        color: i < g.star ? Px.gold[2] : Px.paperDark),
                  ),
              ]),
              PixelText(const [
                '',
                'Markette iki kişi seni tanıdı. Biri poşetini imzalattı. Artık "Tanınan isim"sin.',
                'Adını artık hecelemene gerek yok. Artık "Yıldız"sın.',
                'Kapında bir minibüs bekliyor. Şoför adını tabelaya yazmamış, gerek görmemiş. Artık "Süperstar"sın.',
                'Çocuklar doğum günlerinde senin gibi giyiniyor. Artık "İkon"sun.',
              ][g.star - 1]),
              PixelText(
                  'Maaş, reklam ve marka ücretlerin arttı. Vergi %${kStarTax[g.star - 1]}, aylık ekip ve yaşam gideri ${fmtMoney(kStarCost[g.star - 1])}₺.',
                  color: Px.textSoft),
              go('Kutla', () {
                GameAudio.play(Sfx.kutla);
                g.starSeen();
                widget.onDone(g.starName,
                    'Bu gece telefonu ters çevirip uyudun.', 'Moral +10', true);
              }, Px.pink),
            ],
            Px.gold);
      case 'transfer':
        final o = g.offer!;
        void reply(int i) => widget.onOffer(i);
        return panel(
            switch (o.kind) {
              'davet' => 'Özel davet',
              'grup' => 'Transfer teklifi',
              _ => 'Başka bir menajer',
            },
            [
              PixelText(switch (o.kind) {
                'davet' =>
                  '${o.from} seni izlemiş. Seçme yok, sıra yok: "Yarın gelirsen yerin hazır."',
                'grup' => g.trainee
                    ? '${o.from} bir üyesini kaybetti ve yerine seni istiyor: "Elemeleri bekleme, bizimle bu hafta sahneye çık."'
                    : '${o.from} seni kadrosuna istiyor: "Senin sesin bizim sahnemizde nasıl duyulur, hiç düşündün mü?"',
                _ =>
                  '${o.from} kahvesine dokunmadan konuştu: "${g.scoutLine(o.from)}"',
              }),
              PixelText(
                  '${o.kind == 'davet' ? 'Yol parası' : 'İmza parası'}: ${fmtMoney(o.bonus)}₺',
                  color: Px.textSoft),
              go(
                  switch (o.kind) {
                    'davet' => 'Kabul et, stajyer ol',
                    'grup' => g.career && !g.boss
                        ? '${o.from} grubuna geç\n(hayranlar kırılır, arşiv eski grupta kalır)'
                        : '${o.from} grubuna katıl',
                    _ => g.boss
                        ? 'Yeni menajerle anlaş'
                        : 'Solo imzala\n(kararlar sana geçer, grubun kırılır)',
                  },
                  () => reply(0),
                  Px.pink),
              if (g.career)
                go('Menajerine koz olarak göster\n${_odds(g.trust)}',
                    () => reply(1)),
              go(
                  g.career && !g.boss
                      ? 'Reddet, grubunda kal'
                      : 'Teşekkür et, reddet',
                  () => reply(2)),
            ],
            Px.gold);
      case 'duello':
        return panel(
            'Son şans düellosu',
            [
              PixelText(
                  '${s.who} ile karşı karşıyasın. Tek şarkı, tek kazanan. Kaybeden valizini toplar.'),
              go('Düelloya çık', widget.onDuel, Px.red),
            ],
            Px.red);
      case 'sahne':
        return panel('Yeni şarkı gecesi', [
          PixelText(s.path == SoloPath.solo
              ? 'Perde arkasında tek başınasın. ${s.concept.label} ağırlıklı yeni şarkın ilk kez duyulacak.'
              : '${s.group} yeni şarkısını ilk kez söyleyecek. Senin payın %${s.share}.'),
          go(g.ailment == null ? 'Sahneye çık' : 'Acıya rağmen çık',
              widget.onStage, Px.pink),
          if (g.ailment != null)
            go('Dinlen, bu gece çıkma', () => widget.onRest('sahne'), Px.blue),
        ]);
      case 'odul':
        return panel('Yılın ödül gecesi', [
          const PixelText(
              'Kırmızı halı, yüzlerce flaş. Bu yıl ne yaptıysan bu gece konuşulacak.'),
          go('Törene git', widget.onAwards, Px.pink),
        ]);
      case 'konsept':
        return panel('Yeni solo şarkın', [
          const PixelText('Bütün şarkı senin. Nasıl duyulsun?'),
          for (final k in Skill.values)
            go(
                switch (k) {
                  Skill.vokal => 'Büyük bir balad (Vokal ${s.skills[k]})',
                  Skill.dans => 'Dans pisti şarkısı (Dans ${s.skills[k]})',
                  Skill.rap => 'Sert ve hızlı (Rap ${s.skills[k]})',
                }, () {
              g.pickConcept(k);
              widget.onDone('Karar verildi',
                  'Stüdyonun ışığı yandı. Üç adım sonra sahnedesin.', '', true);
            }),
        ]);
      case 'sozlesme':
        void sign(int i) => widget.onDone('Sözleşme', g.signContract(i),
            'Aylık ${fmtMoney(g.monthlyPay)}₺', true);
        return panel('Sözleşme masası', [
          PixelText(
              'Üç yıl bitti. Masada yeni bir sözleşme var. Aylık ücretin ${fmtMoney(g.monthlyPay)}₺.'),
          go('İmzala (ücret artar)', () => sign(0), Px.pink),
          go('Pazarlık et [riskli]', () => sign(1)),
          if (s.path != SoloPath.solo)
            go('Gruptan ayrıl, solo devam et', () => sign(2)),
          go('Sahneyi bırak (kariyer biter)', () => sign(3), Px.red),
        ]);
      case 'turne':
        return _TourView(g,
            onRoute: widget.onRoute,
            onRoad: widget.onRoad,
            onNight: widget.onNight,
            onSkip: widget.onSkipTour);
      case 'kapisma':
        return _FaceOffView(g, widget.onFace);
      case 'konser':
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              panel('Sıradaki sahne', [
                PixelText(
                    'Menajer masaya kâğıtları dizdi: "Takvim boş kalmaz. Birini seçin." Bu gece 2 hak ve ${SoloBand.gigEnergy} enerji ister${s.energy < SoloBand.gigEnergy ? '. Çok yorgunsun, salonu doldurmak zorlaşır' : ''}.'),
                const PixelText('İyi performans dolma ihtimalini artırır.',
                    color: Px.textSoft),
              ]),
              for (final x in g.gigs()) ...[
                SizedBox(height: 3 * u),
                _GigCard(g, x, () => widget.onShow(x)),
              ],
              if (g.ailment != null) ...[
                SizedBox(height: 3 * u),
                panel('${g.ailment!.label} var', [
                  const PixelText('Çıkarsan puanın düşer ve iyileşmen uzar.'),
                  go('Dinlen, konseri iptal et', () => widget.onRest('konser'),
                      Px.blue),
                ]),
              ],
            ]);
      default:
        final extra = s.pending.first == 'ek';
        final p = extra ? _part : g.myPart;
        if (p == null) {
          return panel(
              'Hangi bölümü istiyorsun?',
              [
                PixelText(
                    '${g.myPart.label} zaten senin. Alışılmadık bir bölümde parlarsan herkes konuşur, batarsan da.'),
                if (s.draft case final d?) _LyricSheet(d.lines, s.name),
                for (final x in SongPart.values)
                  if (x != g.myPart)
                    go('${x.label} (${x.skill?.label ?? 'Karizma'} ${g.mySkill(x)})\n${g.contender(x).name}: ${g.mateSkill(g.contender(x), x)}',
                        () => setState(() => _part = x)),
                go('Vazgeç', widget.onCancel, Px.blue),
              ],
              Px.pink);
        }
        final foe = g.contender(p);
        return panel(
            extra ? p.label : '${foe.name} yerini istiyor',
            [
              Row(children: [
                PixelPortrait(id: foe.portrait, size: 44 * u, mood: Mood.angry),
                SizedBox(width: 5 * u),
                Expanded(
                    child: PixelText(extra
                        ? '${foe.name} kollarını kavuşturdu: "O bölüm benim, biliyorsun."'
                        : '"Kaç şarkıdır ${p.label.toLowerCase()} sende. Bu kez ben denemek istiyorum."')),
              ]),
              PixelText(
                  '${p.skill?.label ?? 'Karizma'}: sen ${g.mySkill(p)}, ${foe.name} ${g.mateSkill(foe, p)}',
                  color: Px.textSoft),
              for (final t in [...g.tactics, if (!extra) Tactic.birak])
                go(
                    t == Tactic.birak
                        ? '${t.label}\naranız düzelir'
                        : '${t.label}\n${_odds(g.partChance(p, t))}', () {
                  final r = g.fightForPart(p, t);
                  widget.onDone(
                      r.won
                          ? '${p.label} senin!'
                          : t == Tactic.birak
                              ? 'Bu kez onun'
                              : extra
                                  ? '${p.label} olmadı'
                                  : '${p.label} gitti',
                      r.text,
                      r.effects,
                      r.won || t == Tactic.birak);
                }, t == Tactic.kavga ? Px.red : Px.lilac),
              if (extra)
                go('Başka bölüme bak', () => setState(() => _part = null),
                    Px.blue),
            ],
            Px.pink);
    }
  }
}

/// Kimle aran nasıl? Beş yakının açık durur, ötekiler dokununca açılır.
class _PeopleView extends StatefulWidget {
  final SoloGame g;
  final String? last;
  final void Function(Bond b, bool gift) onMeet;
  final void Function(Bond b) onCollab;
  final void Function(String key) onClose;
  final VoidCallback onGroup, onCrew, onStory, onFans, onAlbum;
  final void Function(String title, String text, String effects, bool good)
      onSecret;
  final void Function(String) onSaid;
  const _PeopleView(this.g,
      {required this.last,
      required this.onMeet,
      required this.onCollab,
      required this.onClose,
      required this.onGroup,
      required this.onCrew,
      required this.onStory,
      required this.onFans,
      required this.onAlbum,
      required this.onSecret,
      required this.onSaid});
  @override
  State<_PeopleView> createState() => _PeopleViewState();
}

class _PeopleViewState extends State<_PeopleView> {
  String? _openKey;
  bool _leaving = false;

  static List<Color> _ramp(int v) => v >= 75
      ? Px.pink
      : v >= 45
          ? Px.lilac
          : v >= 20
              ? Px.blue
              : Px.red;

  static PixelGlyph _glyph(String key) => switch (key) {
        'anne' => PixelGlyph.home,
        'menajer' => PixelGlyph.wallet,
        'hayran' => PixelGlyph.people,
        'basin' => PixelGlyph.news,
        _ => PixelGlyph.person,
      };

  Widget _head(double u, Bond b, bool close) {
    final g = widget.g, ramp = _ramp(b.value);
    final gap = g.gapOf(b.key);
    final cold = close && gap >= 3;
    return Row(children: [
      SizedBox.square(
        dimension: (close ? 34 : 24) * u,
        child: b.portrait != null
            ? PixelPortrait(
                id: b.portrait!,
                size: (close ? 34 : 24) * u,
                mood: b.value >= 70
                    ? Mood.happy
                    : b.value < 20
                        ? Mood.angry
                        : Mood.normal)
            : Center(
                child: PixelIcon(_glyph(b.key),
                    scale: close ? 2 : 1, color: ramp[2])),
      ),
      SizedBox(width: 5 * u),
      Expanded(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PixelText(b.name, maxLines: 1),
          PixelText(g.bondLabel(b.key, b.value), color: ramp[1]),
          PixelText(cold ? 'Seni bekliyor' : b.role,
              color: cold ? Px.red[1] : Px.textSoft),
          if (close) ...[
            SizedBox(height: 2 * u),
            _Bar(b.value / 100, ramp[2]),
          ],
        ]),
      ),
    ]);
  }

  List<Widget> _buttons(double u, Bond b, bool close) {
    final g = widget.g;
    return [
      SizedBox(height: 3 * u),
      Row(children: [
        for (final gift in [false, true]) ...[
          if (gift) SizedBox(width: 3 * u),
          Expanded(
            child: PixelButton(
                key: ValueKey('${b.key}_$gift'),
                label: gift
                    ? 'Jest yap'
                    : g.meetSlots(b) == 2
                        ? 'Vakit geçir (2 hak)'
                        : 'Vakit geçir',
                ramp: g.meetBlocked(b, gift: gift) != null
                    ? Px.grey
                    : gift
                        ? Px.gold
                        : Px.pink,
                onTap: () => widget.onMeet(b, gift)),
          ),
        ],
      ]),
      if (b.name == g.s.partner) ...[
        SizedBox(height: 3 * u),
        PixelButton(
            key: const ValueKey('ayril'),
            label: _leaving ? 'Emin misin? Ayrıl' : 'Ayrıl',
            glyph: PixelGlyph.broken,
            ramp: _leaving ? Px.red : Px.lilac,
            onTap: () {
              if (!_leaving) return setState(() => _leaving = true);
              _leaving = false;
              widget.onSaid(
                  g.leavePartner() ?? 'Önce seni bekleyen olaya karar ver.');
            }),
      ],
      if (b.name == g.s.ex) ...[
        SizedBox(height: 3 * u),
        PixelButton(
            key: const ValueKey('baris'),
            label: 'Barışmayı dene (1 hak)',
            glyph: PixelGlyph.heart,
            ramp: g.reuniteBlocked() == null ? Px.pink : Px.grey,
            onTap: () =>
                widget.onSaid(g.reuniteBlocked() ?? g.tryReunite()!.text)),
      ],
      if (b.key.startsWith('c:')) ...[
        SizedBox(height: 3 * u),
        PixelButton(
            key: ValueKey('${b.key}_video'),
            label: 'Ortak video çek',
            glyph: PixelGlyph.camera,
            ramp: g.collabBlocked(b) == null ? Px.lilac : Px.grey,
            onTap: () => widget.onCollab(b)),
      ],
      if (!close && !SoloFame.offices.contains(b.key)) ...[
        SizedBox(height: 3 * u),
        PixelButton(
            key: ValueKey('${b.key}_yakin'),
            label: 'Yakınına al',
            glyph: PixelGlyph.heart,
            ramp: Px.blue,
            onTap: () {
              setState(() => _openKey = null);
              widget.onClose(b.key);
            }),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final g = widget.g, s = g.s;
    final all = g.bonds();
    final keys = g.closeKeys();
    final close = [
      for (final k in keys) all.firstWhere((b) => b.key == k),
    ];
    final far = all.where((b) => !keys.contains(b.key)).toList();
    bool mate(Bond b) => g.career && s.mates.any((p) => p.name == b.name);
    final groups = <(String, List<Bond>)>[
      (
        g.boss ? 'Eski grubun' : 'Grubun',
        far.where(mate).toList(),
      ),
      ('Ünlü çevren', far.where((b) => b.key.startsWith('c:')).toList()),
      (
        'Diğerleri',
        far
            .where((b) =>
                !mate(b) &&
                !b.key.startsWith('c:') &&
                !SoloFame.offices.contains(b.key))
            .toList()
      ),
      ('İş', far.where((b) => SoloFame.offices.contains(b.key)).toList()),
    ];
    Widget title(String t) => Padding(
          padding: EdgeInsets.all(3 * u),
          child: PixelText(t, scale: 2, color: Px.pink[3]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: EdgeInsets.all(3 * u),
        child: Semantics(
          liveRegion: true,
          child: PixelText(
              widget.last ??
                  'Yalnızca yakınların düzenli ilgi ister. Vakit geçirmek 1 hak, jest ${SoloCareer.giftPrice}₺. Kalan hakkın: ${s.slots}',
              color: Colors.white),
        ),
      ),
      PixelButton(
          key: const ValueKey('hikaye'),
          label: 'Hikâyen ve günlüğün',
          glyph: PixelGlyph.heart,
          ramp: Px.gold,
          onTap: widget.onStory),
      SizedBox(height: 3 * u),
      PixelButton(
          key: const ValueKey('album'),
          label: 'Kariyer albümün (${s.album.length})',
          glyph: PixelGlyph.camera,
          ramp: Px.lilac,
          onTap: widget.onAlbum),
      SizedBox(height: 3 * u),
      if (g.career) _SecretCard(g, widget.onSecret),
      if (g.career && s.club != null) ...[
        _ClubCard(g, widget.onFans),
        SizedBox(height: 3 * u),
      ],
      if (g.career && s.foe != null) ...[
        _FoeCard(g),
        SizedBox(height: 3 * u),
      ],
      if (g.career && !g.boss) ...[
        PixelButton(
            key: const ValueKey('kadro'),
            label: 'Grup kadrosu ve yetenekler',
            glyph: PixelGlyph.star,
            ramp: Px.lilac,
            onTap: widget.onCrew),
        SizedBox(height: 3 * u),
        PixelButton(
            key: const ValueKey('grupla_takil'),
            label: 'Grupla takıl (1 hak)\nHerkesle aranı ısıtır',
            glyph: PixelGlyph.people,
            maxLines: 3,
            ramp: g.blocked(SoloAction.grup) == null ? Px.gold : Px.grey,
            onTap: widget.onGroup),
        SizedBox(height: 3 * u),
      ],
      title('Yakınların'),
      for (final b in close) ...[
        PixelPanel(
          ramp: _ramp(b.value),
          padding: const EdgeInsets.all(3),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [_head(u, b, true), ..._buttons(u, b, true)]),
        ),
        SizedBox(height: 3 * u),
      ],
      for (final (name, list) in groups)
        if (list.isNotEmpty) ...[
          title(name),
          for (final b in list) ...[
            Semantics(
              button: true,
              expanded: _openKey == b.key,
              child: GestureDetector(
                key: ValueKey('kisi_${b.key}'),
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    setState(() => _openKey = _openKey == b.key ? null : b.key),
                child: PixelPanel(
                  ramp: Px.lilac,
                  padding: const EdgeInsets.all(2),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Expanded(child: _head(u, b, false)),
                          PixelIcon(
                              _openKey == b.key
                                  ? PixelGlyph.up
                                  : PixelGlyph.down,
                              color: Px.lilac[1]),
                        ]),
                        if (_openKey == b.key) ..._buttons(u, b, false),
                      ]),
                ),
              ),
            ),
            SizedBox(height: 2 * u),
          ],
        ],
    ]);
  }
}

/// Ev, eşya ve kendine harcama. Sahnede ev anında değişir.
class _ShopView extends StatefulWidget {
  final SoloGame g;
  final void Function(int) onMove;
  final VoidCallback onHouse;
  final void Function(Ride) onRide;
  final void Function(String) onChanged;
  const _ShopView(this.g,
      {required this.onMove,
      required this.onHouse,
      required this.onRide,
      required this.onChanged});
  @override
  State<_ShopView> createState() => _ShopViewState();
}

class _ShopViewState extends State<_ShopView> {
  int _tab = 0;
  String? _msg;

  void _say(String m, bool ok) {
    GameAudio.play(ok ? Sfx.para : Sfx.red);
    setState(() => _msg = m);
    if (ok) widget.onChanged(m);
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final g = widget.g, s = g.s;
    Widget row(String name, String text, String button, bool on,
            VoidCallback tap) =>
        Padding(
          padding: EdgeInsets.only(bottom: 3 * u),
          child: PixelPanel(
            ramp: on ? Px.pink : Px.lilac,
            padding: const EdgeInsets.all(3),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PixelText(name),
                      PixelText(text, color: Px.textSoft),
                    ]),
              ),
              SizedBox(width: 4 * u),
              SizedBox(
                width: 78 * u,
                child: PixelButton(
                    key: ValueKey('al_$name'),
                    label: button,
                    ramp: on ? Px.gold : Px.grey,
                    onTap: tap),
              ),
            ]),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _SoloTabs([
        'Eşya',
        'Taşın',
        'Araç',
        'Kendin',
        'Gardırop',
        if (g.career) 'Yatırım'
      ], _tab, (i) => setState(() => _tab = i)),
      if (_tab != 4)
        Padding(
          padding: EdgeInsets.all(4 * u),
          child: PixelText(
              _msg ??
                  '${g.inHouse ? g.houseName : kHomes[s.home].name} · Konfor ${g.comfort} · Yaşam tarzı ${s.lux}\nKonfor moralini, yaşam tarzı reklam ücretini artırır.',
              color: Colors.white),
        ),
      if (_tab == 0)
        for (final i in kHomeItems)
          row(
              i.name,
              '${i.text}. Konfor +${i.comfort}',
              s.items.contains(i.key) ? 'Evde' : '${fmtMoney(i.price)}₺',
              !s.items.contains(i.key) && s.money >= i.price, () {
            if (s.items.contains(i.key)) return _say('Bu zaten evinde.', false);
            final ok = g.buyItem(i);
            _say(ok ? '${i.name} yerini buldu!' : 'Paran yetmiyor.', ok);
          }),
      if (_tab == 1 && g.hasHouse) ...[
        Center(child: _HouseRooms('salon', 'mutfak', g.houseLevel, 0)),
        row(g.houseName, 'Beş kişi, tek ev. Kira ajanstan, eşyalar ortak.',
            g.inHouse ? 'Evin' : 'Taşın', !g.inHouse, () {
          g.inHouse ? _say('Burada yaşıyorsun.', false) : widget.onHouse();
        }),
      ],
      if (_tab == 1)
        for (final (i, h) in kHomes.indexed) ...[
          Center(
              child: _HomeArt(i, i == s.home ? s.items : const {},
                  photo: i == s.home && s.flags.contains('anne_yok'))),
          row(
              h.name,
              '${h.text} Konfor ${h.comfort}. ${g.career ? 'Aylık ${fmtMoney(g.priced(h.rent) * 2)}₺' : 'Haftalık ${g.priced(h.rent)}₺'} kira',
              i == s.home
                  ? (g.inHouse ? 'Geri dön' : 'Evin')
                  : h.deposit == 0
                      ? 'Ücretsiz'
                      : '${fmtMoney(h.deposit)}₺',
              g.homeBlocked(i) == null, () {
            final why = g.homeBlocked(i);
            why == null ? widget.onMove(i) : _say(why, false);
          }),
        ],
      if (_tab == 2)
        for (final r in Ride.values) ...[
          Center(child: _RideArt(r, s.portrait, 0)),
          SizedBox(height: 2 * u),
          row(
              r.label,
              r.text,
              g.owns(r)
                  ? (g.ride == r ? 'Kullanımda' : 'Kullan')
                  : r.price == 0
                      ? 'Kilitli'
                      : '${fmtMoney(r.price)}₺',
              g.rideBlocked(r) == null, () {
            final why = g.rideBlocked(r);
            why == null ? widget.onRide(r) : _say(why, false);
          }),
        ],
      if (_tab == 4) _WardrobeView(g, onChanged: () => widget.onChanged('')),
      if (_tab == 5)
        for (final v in Venture.values)
          row(
              v.label,
              '${v.text}. Dönemde +${fmtMoney(v == Venture.moda ? g.priced(v.gain) : v.gain)}₺, zarar riski %${(v.risk * 100).round()} (−${fmtMoney(v.loss)}₺).',
              s.ventures.containsKey(v.name)
                  ? 'Sat: ${fmtMoney(g.saleValue(v))}₺'
                  : '${fmtMoney(g.venturePrice(v))}₺',
              s.ventures.containsKey(v.name) || g.investBlocked(v) == null, () {
            if (s.ventures.containsKey(v.name)) {
              g.sell(v);
              _say('${v.label} satıldı.', true);
            } else {
              final why = g.investBlocked(v);
              if (why == null) g.invest(v);
              _say(why ?? '${v.label} artık senin.', why == null);
            }
          }),
      if (_tab == 3)
        for (final t in kTreats)
          row(
              t.name,
              t.text,
              t.once && s.flags.contains('al:${t.key}')
                  ? 'Senin'
                  : '${fmtMoney(t.price)}₺',
              g.treatBlocked(t) == null, () {
            final why = g.treatBlocked(t);
            if (why == null) g.treat(t);
            _say(why ?? '${t.name}: ${t.text}', why == null);
          }),
    ]);
  }
}

/// Özgeçmiş: grup, sözleşme, şarkılar ve ödüller.
class _CareerView extends StatelessWidget {
  final SoloGame g;
  final VoidCallback onQuit;
  const _CareerView(this.g, {required this.onQuit});

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final s = g.s;
    final months = (s.contractEnd - s.turn + 1) ~/ 2;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PixelPanel(
        ramp: Px.gold,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PixelText(s.path == SoloPath.solo ? s.name : s.group, scale: 2),
          SizedBox(height: 3 * u),
          PixelText(switch (s.path) {
            SoloPath.grup => 'Rolün: ${s.role?.label ?? ''}',
            SoloPath.ikisi =>
              'Grupta ${s.role?.label ?? ''}, yanında solo kariyer',
            SoloPath.solo => 'Solo sanatçı',
          }),
          if (s.path != SoloPath.solo)
            PixelText('Üyeler: ${s.mates.map((p) => p.name).join(', ')}',
                color: Px.textSoft),
          SizedBox(height: 3 * u),
          PixelText('Sözleşme: $months ay kaldı'),
          PixelText('Aylık gelir: ${fmtMoney(g.monthlyPay + g.royalties)}₺'),
          PixelText('Reklam ücretin: ${fmtMoney(g.adPay)}₺'),
          PixelText('MVP: ${s.mvp} · İmaj: ${s.image}'),
          PixelText(
              'Yaşın: ${g.age}${g.student ? ' · Okul ${g.coursesPassed}/${SoloFamily.courses} ders' : s.flags.contains('mezun') ? ' · Mezun' : ''}'),
          if (g.career) PixelText('Zorluk: ${s.level.label}'),
        ]),
      ),
      SizedBox(height: 4 * u),
      PixelPanel(
        ramp: Px.blue,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PixelText('Ödüllerin (${s.awards.length})', scale: 2),
          if (s.awards.isEmpty)
            const PixelText('Raf seni bekliyor.', color: Px.textSoft),
          for (final a in s.awards.reversed)
            Row(children: [
              PixelIcon(PixelGlyph.trophy, color: Px.gold[2]),
              SizedBox(width: 4 * u),
              Expanded(child: PixelText(a)),
            ]),
        ]),
      ),
      SizedBox(height: 4 * u),
      PixelButton(label: 'Sahneleri bırak', ramp: Px.grey, onTap: onQuit),
    ]);
  }
}

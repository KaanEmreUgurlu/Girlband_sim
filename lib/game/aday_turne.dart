part of '../main.dart';

// Aday modunun turne ve ezeli rakip ekranları.

/// Turne: rota seç, yolda karar ver, geceyi nasıl söyleyeceğine karar ver.
class _TourView extends StatelessWidget {
  final SoloGame g;
  final void Function(TourRoute) onRoute;
  final void Function(int) onRoad;
  final void Function(SingMode) onNight;
  final VoidCallback onSkip;
  const _TourView(this.g,
      {required this.onRoute,
      required this.onRoad,
      required this.onNight,
      required this.onSkip});

  static Widget _meter(double u, String label, int v, List<Color> ramp) =>
      Semantics(
        label: '$label $v',
        excludeSemantics: true,
        child: Padding(
          padding: EdgeInsets.only(bottom: u),
          child: Row(children: [
            Expanded(flex: 5, child: PixelText(label, maxLines: 1)),
            Expanded(flex: 6, child: _Bar(v / 100, ramp[2])),
            Expanded(
                flex: 2,
                child: PixelText('$v', align: TextAlign.right, maxLines: 1)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final t = g.s.tour;
    if (t == null) return _routes(u);
    final r = routeOf(t.route), city = r.cities[t.stop];
    final road = roadOf(t.road);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PixelPanel(
        ramp: Px.gold,
        padding: const EdgeInsets.all(4),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PixelText('${r.label} · ${t.stop + 1}/${r.cities.length}'),
          PixelText(
              [for (final (i, c) in r.cities.indexed) i == t.stop ? '[$c]' : c]
                  .join(' > '),
              color: Px.textSoft),
          SizedBox(height: 2 * u),
          _meter(u, 'Sesin', t.voice, t.voice < 30 ? Px.red : Px.pink),
          _meter(u, 'Yolculuk havası', t.bus, Px.blue),
          PixelText(
              'Şimdiye kadar +${fmtMoney(t.money)}₺ · ${t.full} dolu gece',
              color: Px.textSoft),
        ]),
      ),
      SizedBox(height: 3 * u),
      if (road != null)
        PixelPanel(
          ramp: Px.blue,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PixelText(g.fill(road.title), scale: 2),
            SizedBox(height: 3 * u),
            PixelText(g.fill(road.text)),
            SizedBox(height: 5 * u),
            for (final (i, c) in road.choices.indexed) ...[
              PixelButton(
                  key: ValueKey('yol_$i'),
                  label:
                      '${g.fill(c.label)}${c.fx.money < 0 ? ' (${fmtMoney(-c.fx.money)}₺)' : ''}',
                  maxLines: 3,
                  ramp: c.fx.money < 0 && g.s.money < -c.fx.money
                      ? Px.grey
                      : Px.lilac,
                  onTap: () => onRoad(i)),
              SizedBox(height: 3 * u),
            ],
          ]),
        )
      else
        PixelPanel(
          ramp: Px.pink,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PixelText('Bu gece $city', scale: 2),
            SizedBox(height: 3 * u),
            PixelText(g.lastNight
                ? 'Son gece. ${fmtMoney(g.hallOf(r))} kişilik salon, çantalar kapıda. Bu geceyi sen söyleyeceksin.'
                : '${fmtMoney(g.hallOf(r))} kişilik salon. Sesini nasıl kullanacaksın?'),
            SizedBox(height: 5 * u),
            for (final m in SingMode.values) ...[
              PixelButton(
                  key: ValueKey('ses_${m.name}'),
                  label:
                      '${m.label}\nDolma %${(g.nightOdds(m) * 100).round()} · Ses −${m.cost + r.strain}${g.voiceRisk(m) > 0 ? '\nSesin gidebilir: %${(g.voiceRisk(m) * 100).round()}' : ''}',
                  maxLines: 4,
                  ramp: g.voiceRisk(m) >= .4
                      ? Px.red
                      : m == SingMode.tam
                          ? Px.pink
                          : Px.lilac,
                  onTap: () => onNight(m)),
              SizedBox(height: 3 * u),
            ],
          ]),
        ),
    ]);
  }

  Widget _routes(double u) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PixelPanel(
          ramp: Px.gold,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const PixelText('Turne zamanı', scale: 2),
            SizedBox(height: 4 * u),
            PixelText(g.boss
                ? 'Harita masada, kalem sende. Nereden başlıyoruz?'
                : 'Menajer duvara bir harita astı: "Turneye çıkıyoruz. Hangisi olsun?"'),
            const PixelText(
                'Turne bu dönemin tamamını alır. Sesini son geceye saklamayı unutma.',
                color: Px.textSoft),
          ]),
        ),
        for (final r in g.routes()) ...[
          SizedBox(height: 3 * u),
          PixelPanel(
            ramp: r.from >= 3 ? Px.pink : Px.blue,
            padding: const EdgeInsets.all(4),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PixelText(r.label, scale: 2),
                  PixelText(r.text, color: Px.textSoft),
                  SizedBox(height: 2 * u),
                  PixelText(r.cities.join(' > ')),
                  PixelText(
                      '${fmtMoney(g.hallOf(r))} kişilik salonlar · hepsi dolarsa ${fmtMoney(g.tourPay(r))}₺'),
                  PixelText(
                      'Ses yükü: ${r.strain >= 7 ? 'ağır' : r.strain >= 5 ? 'orta' : 'hafif'}'),
                  SizedBox(height: 3 * u),
                  PixelButton(
                      key: ValueKey('rota_${r.key}'),
                      label: 'Yola çık',
                      glyph: PixelGlyph.star,
                      onTap: () => onRoute(r)),
                ]),
          ),
        ],
        if (g.boss) ...[
          SizedBox(height: 3 * u),
          PixelButton(
              label: 'Bu yıl evde kal (dinlenirsin)',
              maxLines: 2,
              ramp: Px.lilac,
              onTap: onSkip),
        ],
      ]);
}

/// Rakibin karşına çıktığı an.
class _FaceOffView extends StatelessWidget {
  final SoloGame g;
  final void Function(Skill?) onFace;
  const _FaceOffView(this.g, this.onFace);

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return PixelPanel(
      ramp: Px.red,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const PixelText('Meydan okuma', scale: 2),
        SizedBox(height: 4 * u),
        _Versus(g),
        SizedBox(height: 4 * u),
        PixelText(
            'Canlı yayın, tek sahne. ${g.s.rival} mikrofonu sana uzatıyor: "Neyle istersen."'),
        SizedBox(height: 4 * u),
        for (final k in Skill.values) ...[
          PixelButton(
              key: ValueKey('kapis_${k.name}'),
              label:
                  '${k.label}\nsen ${g.s.skills[k]}, ${g.s.rival} ${g.foeSkill(k)}',
              maxLines: 3,
              ramp: k == g.s.foe!.strength ? Px.red : Px.pink,
              onTap: () => onFace(k)),
          SizedBox(height: 3 * u),
        ],
        PixelButton(
            key: const ValueKey('kapis_el'),
            label: 'Elini uzat, yarışma\naranız düzelir',
            maxLines: 3,
            ramp: Px.blue,
            onTap: () => onFace(null)),
      ]),
    );
  }
}

/// İki portre, skor ve takipçiler.
class _Versus extends StatelessWidget {
  final SoloGame g;
  const _Versus(this.g);

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final s = g.s, f = s.foe!;
    Widget side(String name, String sub, int face, int fans, bool ahead) =>
        Expanded(
          flex: 5,
          child: Column(children: [
            PixelPortrait(
                id: face, size: 48 * u, mood: ahead ? Mood.happy : Mood.angry),
            PixelText(name, maxLines: 1, align: TextAlign.center),
            PixelText(sub,
                maxLines: 1, align: TextAlign.center, color: Px.textSoft),
            PixelText(fmtMoney(fans),
                maxLines: 1, align: TextAlign.center, color: Px.pink[1]),
          ]),
        );
    return Row(children: [
      side(s.name, s.path == SoloPath.solo ? 'Solo' : s.group, s.portrait,
          s.fans, f.mine >= f.hers),
      Expanded(
          flex: 4,
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: PixelText('${f.mine} - ${f.hers}', scale: 2))),
      side(s.rival, f.group, s.rivalPortrait, f.fans, f.hers > f.mine),
    ]);
  }
}

/// İlişkiler ekranının başındaki rakip kartı.
class _FoeCard extends StatelessWidget {
  final SoloGame g;
  const _FoeCard(this.g);

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final song = g.s.foe!.songs.lastOrNull;
    return PixelPanel(
      key: const ValueKey('ezeli'),
      ramp: Px.red,
      padding: const EdgeInsets.all(4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PixelText('Ezeli rakibin · ${g.foeLabel}'),
        SizedBox(height: 2 * u),
        _Versus(g),
        SizedBox(height: 2 * u),
        PixelText(
            song == null
                ? 'İlk karşılaşma yakında.'
                : 'Son şarkısı "${song.title}", en iyi ${song.position}. sıra.',
            color: Px.textSoft),
      ]),
    );
  }
}

part of '../main.dart';

/// İşler: markalar, koçlar, kampanyalar, aylık hesap ve özgeçmiş.
class _WorkView extends StatefulWidget {
  final SoloGame g;
  final VoidCallback onChanged, onQuit;
  const _WorkView(this.g, {required this.onChanged, required this.onQuit});
  @override
  State<_WorkView> createState() => _WorkViewState();
}

class _WorkViewState extends State<_WorkView> {
  int _tab = 0;
  String? _msg;

  void _do(String msg, {bool ok = true}) {
    GameAudio.play(ok ? Sfx.onay : Sfx.red);
    setState(() => _msg = msg);
    if (ok) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final g = widget.g, s = g.s;
    Widget card(
            String title, String text, String button, bool on, VoidCallback tap,
            {List<Color> ramp = Px.lilac}) =>
        Padding(
          padding: EdgeInsets.only(bottom: 3 * u),
          child: PixelPanel(
            ramp: ramp,
            padding: const EdgeInsets.all(4),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PixelText(title),
                  PixelText(text, color: Px.textSoft),
                  SizedBox(height: 2 * u),
                  PixelButton(
                      key: ValueKey('is_$title'),
                      label: button,
                      ramp: on ? Px.pink : Px.grey,
                      maxLines: 2,
                      onTap: tap),
                ]),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _SoloTabs(
          const ['Markalar', 'Ekip', 'Hesap', 'Özgeçmiş'],
          _tab,
          (i) => setState(() {
                _tab = i;
                _msg = null;
              })),
      if (_msg case final m?)
        Padding(
          padding: EdgeInsets.all(3 * u),
          child: Semantics(
              liveRegion: true, child: PixelText(m, color: Colors.white)),
        ),
      if (_tab == 0) ...[
        for (final d in s.deals)
          Padding(
            padding: EdgeInsets.only(bottom: 3 * u),
            child: PixelPanel(
              ramp: Px.gold,
              child: PixelText(
                  '${d.brand}: her ay +${fmtMoney(d.pay)}₺ · ${(d.until - s.turn + 1) ~/ 2} ay kaldı'),
            ),
          ),
        if (g.offers.isEmpty)
          const PixelText('Masada yeni teklif yok. Takipçin arttıkça gelecek.',
              color: Colors.white),
        for (final b in g.offers)
          card(
              b.name,
              '${b.text}. Her ay +${fmtMoney(g.payOf(b))}₺, 6 ay. İmaj ${b.image} ister (sende ${s.image}).',
              g.dealBlocked(b) ?? 'İmzala',
              g.dealBlocked(b) == null, () {
            final ok = g.sign(b);
            _do(
                ok
                    ? '${b.name} ile anlaştın. İmajın çok düşerse bozarlar.'
                    : g.dealBlocked(b)!,
                ok: ok);
          }),
      ],
      if (_tab == 1) ...[
        for (final c in kCoaches)
          card(
              c.name,
              '${c.text}. ${c.skill.label} dersleri %40 verimli olur. Aylık ${fmtMoney(g.coachWage)}₺.',
              s.coaches.contains(c.skill.name) ? 'Yolları ayır' : 'İşe al',
              true, () {
            g.toggleCoach(c);
            _do(s.coaches.contains(c.skill.name)
                ? '${c.name} ekibinde.'
                : '${c.name} ile vedalaştın.');
          }, ramp: s.coaches.contains(c.skill.name) ? Px.gold : Px.lilac),
        if (g.boss)
          card(
              'Dans ekibi',
              'Sahnede arkanı doldurur, solo şarkıların daha iyi başlar. Aylık ${fmtMoney(g.crewWage)}₺.',
              s.coaches.contains(kCrew) ? 'Yolları ayır' : 'İşe al',
              true, () {
            g.toggleCrew();
            _do(s.coaches.contains(kCrew)
                ? 'Dans ekibin hazır.'
                : 'Dans ekibiyle vedalaştın.');
          }, ramp: s.coaches.contains(kCrew) ? Px.gold : Px.lilac)
        else
          Padding(
            padding: EdgeInsets.all(3 * u),
            child: const PixelText(
                'Kampanyalara menajerin karar verir ve parasını ajans öder. Sen yalnızca önerebilirsin.',
                color: Colors.white),
          ),
        for (final c in kCampaigns)
          card(
              c.name,
              g.boss ? '${c.text}. ${fmtMoney(c.price)}₺' : c.text,
              g.campaignBlocked(c) ?? (g.boss ? 'Başlat' : 'Menajere öner'),
              g.campaignBlocked(c) == null, () {
            if (!g.boss) {
              final r = g.propose(c);
              _do(r.text, ok: r.ok);
              if (!r.ok) widget.onChanged();
              return;
            }
            final why = g.campaignBlocked(c);
            _do(why ?? '${c.name}: ${g.campaign(c)}', ok: why == null);
          }, ramp: Px.blue),
      ],
      if (_tab == 2)
        PixelPanel(
          ramp: Px.gold,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const PixelText('Geçen ayın hesabı', scale: 2),
            SizedBox(height: 3 * u),
            if (s.bill.isEmpty)
              const PixelText('İlk hesap ay sonunda gelir.',
                  color: Px.textSoft),
            for (final l in s.bill)
              Builder(builder: (_) {
                final a = l.split('|');
                final v = int.parse(a[1]);
                return Row(children: [
                  Expanded(child: PixelText(a[0])),
                  PixelText('${v < 0 ? '−' : '+'}${fmtMoney(v.abs())}₺',
                      color: v < 0 ? Px.red[1] : Px.ink),
                ]);
              }),
          ]),
        ),
      if (_tab == 3) ...[
        _CareerView(g, onQuit: widget.onQuit),
        SizedBox(height: 4 * u),
        PixelPanel(
          ramp: Px.gold,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PixelText('Başarımlar ${s.badges.length}/${kBadges.length}',
                scale: 2),
            SizedBox(height: 3 * u),
            for (final b in kBadges)
              Padding(
                padding: EdgeInsets.only(bottom: 2 * u),
                child: Row(children: [
                  PixelIcon(PixelGlyph.medal,
                      color:
                          s.badges.contains(b.key) ? Px.gold[2] : Px.paperDark),
                  SizedBox(width: 4 * u),
                  Expanded(
                      child: PixelText('${b.name}: ${b.text}',
                          color:
                              s.badges.contains(b.key) ? Px.ink : Px.textSoft)),
                ]),
              ),
          ]),
        ),
      ],
    ]);
  }
}

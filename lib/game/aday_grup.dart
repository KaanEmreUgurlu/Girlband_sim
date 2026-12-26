part of '../main.dart';

// Aday modunun grup ve telefon ekranları: kadro, konser masası, mesajlar.

/// Kim neyi söyler, kim ne kadar iyi?
class _CrewView extends StatelessWidget {
  final SoloGame g;
  const _CrewView(this.g);

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final s = g.s;
    Widget one(String name, int face, String place, SongPart? own,
            int Function(SongPart) value, bool me) =>
        Padding(
          padding: EdgeInsets.only(bottom: 3 * u),
          child: PixelPanel(
            ramp: me ? Px.gold : Px.lilac,
            padding: const EdgeInsets.all(3),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    PixelPortrait(id: face, size: 34 * u),
                    SizedBox(width: 5 * u),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PixelText(me ? '$name (sen)' : name, maxLines: 1),
                            PixelText(place,
                                color: me ? Px.gold[1] : Px.pink[1]),
                          ]),
                    ),
                  ]),
                  SizedBox(height: 2 * u),
                  for (final x in SongPart.values)
                    Semantics(
                      label: '${x.skill?.label ?? 'Karizma'} ${value(x)}',
                      excludeSemantics: true,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: u),
                        child: Row(children: [
                          Expanded(
                              flex: 4,
                              child: PixelText(x.skill?.label ?? 'Karizma',
                                  maxLines: 1,
                                  color: x == own ? Px.ink : Px.textSoft)),
                          Expanded(
                              flex: 6,
                              child: _Bar(value(x) / 100,
                                  x == own ? Px.pink[2] : Px.lilac[2])),
                          Expanded(
                              flex: 2,
                              child: PixelText('${value(x)}',
                                  align: TextAlign.right, maxLines: 1)),
                        ]),
                      ),
                    ),
                ]),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: EdgeInsets.all(3 * u),
        child: const PixelText(
            'Her şarkıda herkes kendi yerini söyler. Dört beş şarkıda bir biri yerini isteyebilir.',
            color: Colors.white),
      ),
      one(s.name, s.portrait, SoloBand.positionName(g.myPart), g.myPart,
          g.mySkill, true),
      for (final p in s.mates)
        one(p.name, p.portrait, g.positionOf(p), g.partOf(p),
            (x) => g.mateSkill(p, x), false),
    ]);
  }
}

/// Bir gecenin kartı: nerede, ne kadar riskli, ne kazandırır.
class _GigCard extends StatelessWidget {
  final SoloGame g;
  final Gig gig;
  final VoidCallback? onTap;
  const _GigCard(this.g, this.gig, this.onTap);

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final odds = (g.gigOdds(gig) * 100).round();
    return PixelPanel(
      ramp: odds >= 70
          ? Px.blue
          : odds >= 45
              ? Px.gold
              : Px.red,
      padding: const EdgeInsets.all(4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PixelText(gig.title, scale: 2),
        PixelText(gig.kind.text, color: Px.textSoft),
        SizedBox(height: 2 * u),
        PixelText(
            '${fmtMoney(gig.kind.seats)} kişi · dolarsa ${fmtMoney(g.gigPay(gig))}₺'),
        PixelText('Dolma ihtimali %$odds'),
        SizedBox(height: u),
        _Bar(
            odds / 100,
            odds >= 70
                ? Px.blue[2]
                : odds >= 45
                    ? Px.gold[2]
                    : Px.red[2]),
        SizedBox(height: 3 * u),
        PixelButton(
            key: ValueKey('konser_${gig.kind.key}'),
            label: 'Bunu seç',
            glyph: PixelGlyph.mic,
            ramp: onTap == null ? Px.grey : Px.pink,
            onTap: onTap),
      ]),
    );
  }
}

/// Telefon: kişiler, konuşmalar ve cevapların seni nasıl değiştirdiği.
class _ChatView extends StatefulWidget {
  final SoloGame g;
  final VoidCallback onChanged;
  const _ChatView(this.g, {required this.onChanged});
  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  String? _open; // konuşulan kişi
  String? _msg;

  Widget _face(double u, Post c, double size) => SizedBox.square(
        dimension: size,
        child: c.portrait != null
            ? PixelPortrait(id: c.portrait!, size: size)
            : ColoredBox(
                color: Px.lilac[4],
                child: Center(
                    child: PixelIcon(
                        messageOf(c.kind)?.from == 'grup'
                            ? PixelGlyph.people
                            : PixelGlyph.wallet,
                        color: Px.lilac[1]))),
      );

  Widget _bubble(double u, String text, bool me) => Align(
        alignment: me ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin:
              EdgeInsets.fromLTRB(me ? 24 * u : 0, 0, me ? 0 : 24 * u, 2 * u),
          padding: EdgeInsets.all(4 * u),
          decoration: BoxDecoration(
            color: me ? Px.pink[4] : Px.lilac[4],
            border: Border.all(color: me ? Px.pink[2] : Px.lilac[2], width: u),
          ),
          child: PixelText(text),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final g = widget.g, s = g.s;
    final who = _open;
    if (who != null) {
      final talk = s.chats.where((c) => c.name == who).toList();
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PixelButton(
            label: 'Bütün mesajlar',
            glyph: PixelGlyph.back,
            ramp: Px.lilac,
            onTap: () => setState(() {
                  _open = null;
                  _msg = null;
                })),
        SizedBox(height: 3 * u),
        PixelPanel(
          padding: const EdgeInsets.all(4),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              _face(u, talk.first, 28 * u),
              SizedBox(width: 4 * u),
              Expanded(child: PixelText(who, scale: 2, maxLines: 1)),
            ]),
            SizedBox(height: 4 * u),
            for (final c in talk.take(6).toList().reversed) ..._talk(u, g, c),
            if (_msg case final m? when m.isNotEmpty)
              Semantics(
                  liveRegion: true, child: PixelText(m, color: Px.pink[1])),
          ]),
        ),
      ]);
    }
    final seen = <String>{};
    final people = [
      for (final c in s.chats)
        if (seen.add(c.name)) c
    ];
    final p = g.persona;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PixelPanel(
        ramp: Px.gold,
        padding: const EdgeInsets.all(4),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PixelText('Kişiliğin: ${p?.label ?? 'henüz belli değil'}'),
          PixelText(
              p?.hint ?? 'Verdiğin cevaplar ve seçimler seni şekillendirir.',
              color: Px.textSoft),
          SizedBox(height: 2 * u),
          for (final x in Persona.values)
            Semantics(
              label: '${x.label} ${g.traitOf(x)}',
              excludeSemantics: true,
              child: Padding(
                padding: EdgeInsets.only(bottom: u),
                child: Row(children: [
                  Expanded(flex: 3, child: PixelText(x.label, maxLines: 1)),
                  Expanded(
                      flex: 7,
                      child: _Bar(g.traitOf(x) / 60,
                          x == p ? Px.pink[2] : Px.lilac[2])),
                ]),
              ),
            ),
        ]),
      ),
      SizedBox(height: 4 * u),
      if (people.isEmpty)
        const PixelText('Telefon sessiz. Bir hafta geçsin, biri mutlaka yazar.',
            color: Colors.white),
      for (final c in people) ...[
        Semantics(
          button: true,
          child: GestureDetector(
            key: ValueKey('sohbet_${c.name}'),
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() {
              _open = c.name;
              _msg = null;
            }),
            child: PixelPanel(
              ramp: s.chats.any((x) => x.name == c.name && x.reply == -1)
                  ? Px.pink
                  : Px.lilac,
              padding: const EdgeInsets.all(3),
              child: Row(children: [
                _face(u, c, 28 * u),
                SizedBox(width: 4 * u),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PixelText(c.name, maxLines: 1),
                        PixelText(c.text, maxLines: 1, color: Px.textSoft),
                        PixelText(
                            switch (c.reply) {
                              -1 => 'Cevap bekliyor',
                              -2 => 'Cevap vermedin',
                              _ => 'Konuştunuz',
                            },
                            color: c.reply == -1 ? Px.pink[1] : Px.textSoft),
                      ]),
                ),
              ]),
            ),
          ),
        ),
        SizedBox(height: 3 * u),
      ],
    ]);
  }

  List<Widget> _talk(double u, SoloGame g, Post c) {
    final m = messageOf(c.kind);
    if (m == null) return const [];
    return [
      _bubble(u, c.text, false),
      if (c.reply >= 0 && c.reply < m.replies.length) ...[
        _bubble(u, m.replies[c.reply].label, true),
        _bubble(u, c.answer, false),
      ],
      if (c.reply == -2)
        const PixelText('Görüldü. Cevap vermedin.', color: Px.textSoft),
      if (c.reply == -1)
        for (final (i, r) in m.replies.indexed) ...[
          PixelButton(
              key: ValueKey('cevap_${c.kind}_$i'),
              label: r.label +
                  (r.fx.money < 0 ? ' (${fmtMoney(-r.fx.money)}₺)' : ''),
              ramp: Px.blue,
              maxLines: 3,
              onTap: () {
                setState(() => _msg = g.replyChat(c, i));
                widget.onChanged();
              }),
          SizedBox(height: 2 * u),
        ],
      SizedBox(height: 3 * u),
    ];
  }
}

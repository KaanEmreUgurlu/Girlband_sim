part of '../main.dart';

/// Akış: herkesin senin hakkında ne dediği ve senin cevapların.
class _FeedView extends StatefulWidget {
  final SoloGame g;
  final VoidCallback onChanged;
  const _FeedView(this.g, {required this.onChanged});
  @override
  State<_FeedView> createState() => _FeedViewState();
}

class _FeedViewState extends State<_FeedView> {
  Post? _open;
  bool _sharing = false;
  String? _msg;

  static (String, PixelGlyph, List<Color>) _look(String kind) => switch (kind) {
        'hayran' => ('Hayran', PixelGlyph.heart, Px.pink),
        'hater' => ('Eleştiri', PixelGlyph.angry, Px.red),
        'uye' => ('Grup', PixelGlyph.mic, Px.lilac),
        'rakip' => ('Rakip hayranı', PixelGlyph.fire, Px.red),
        'basin' => ('Basın', PixelGlyph.news, Px.blue),
        'unlu' => ('Ünlü', PixelGlyph.crown, Px.gold),
        'anne' => ('Annen', PixelGlyph.home, Px.gold),
        'dost' => ('Eski dost', PixelGlyph.hands, Px.blue),
        _ => ('Sen', PixelGlyph.star, Px.pink),
      };

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final g = widget.g, s = g.s;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PixelPanel(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PixelText('Akış', scale: 2),
          PixelText(
              '${fmtMoney(s.fans)} takipçi · Gündem: ${g.trend.label}\nŞimdi ${g.repliesLeft} cevap hakkın var.',
              color: Px.textSoft),
          SizedBox(height: 3 * u),
          PixelButton(
              label: _sharing ? 'Vazgeç' : 'Bir şey paylaş',
              glyph: PixelGlyph.camera,
              ramp: s.used.contains('paylas') ? Px.grey : Px.pink,
              onTap: () => setState(() => s.used.contains('paylas')
                  ? _msg = 'Bu dönem zaten paylaşım yaptın.'
                  : _sharing = !_sharing)),
          if (_sharing)
            for (final k in g.shares) ...[
              SizedBox(height: 2 * u),
              PixelButton(
                  label: '${k.label}\n${k.hint}',
                  ramp: Px.lilac,
                  maxLines: 3,
                  onTap: () {
                    setState(() {
                      _msg = 'Paylaşıldı: ${g.share(k)}';
                      _sharing = false;
                    });
                    widget.onChanged();
                  }),
            ],
          if (_msg case final m?) ...[
            SizedBox(height: 3 * u),
            Semantics(liveRegion: true, child: PixelText(m, color: Px.pink[1])),
          ],
        ]),
      ),
      SizedBox(height: 4 * u),
      if (s.posts.isEmpty)
        const PixelText(
            'Henüz kimse bir şey yazmadı. Bir hafta geçsin, bir video çek.',
            color: Colors.white),
      for (final p in s.posts) ...[_post(u, g, p), SizedBox(height: 3 * u)],
    ]);
  }

  Widget _post(double u, SoloGame g, Post p) {
    final (tag, glyph, ramp) = _look(p.kind);
    final options = g.repliesFor(p);
    final age = g.s.week - p.turn;
    final canReply = p.reply < 0 && options.isNotEmpty;
    return PixelPanel(
      ramp: ramp,
      padding: const EdgeInsets.all(4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox.square(
            dimension: 28 * u,
            child: p.portrait != null
                ? PixelPortrait(id: p.portrait!, size: 28 * u)
                : ColoredBox(
                    color: ramp[4],
                    child: Center(child: PixelIcon(glyph, color: ramp[2]))),
          ),
          SizedBox(width: 4 * u),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PixelText(p.name, maxLines: 1),
                  PixelText(
                      '$tag · ${age <= 0 ? 'şimdi' : '$age ${g.career ? 'dönem' : 'hafta'} önce'}',
                      color: Px.textSoft),
                ]),
          ),
          PixelIcon(PixelGlyph.heart, color: Px.pink[2]),
          SizedBox(width: 2 * u),
          PixelText(fmtMoney(p.likes)),
        ]),
        SizedBox(height: 3 * u),
        PixelText(p.text),
        if (p.reply >= 0 && p.reply < options.length) ...[
          SizedBox(height: 3 * u),
          Container(
            color: Px.pink[4],
            padding: EdgeInsets.all(3 * u),
            child: PixelText(
                'Sen: ${options[p.reply].label}\n${p.name}: ${p.answer}'),
          ),
        ],
        if (canReply) ...[
          SizedBox(height: 3 * u),
          if (!identical(_open, p))
            PixelButton(
                label: 'Cevap ver',
                ramp: g.repliesLeft > 0 ? Px.blue : Px.grey,
                onTap: () => setState(() {
                      _open = p;
                      _msg = null;
                    }))
          else
            for (final (i, o) in options.indexed) ...[
              PixelButton(
                  label: '${o.label}${o.chance < 1 ? ' [riskli]' : ''}',
                  ramp: Px.lilac,
                  maxLines: 3,
                  onTap: () {
                    setState(() {
                      _msg = g.answer(p, i);
                      _open = null;
                    });
                    widget.onChanged();
                  }),
              SizedBox(height: 2 * u),
            ],
        ],
      ]),
    );
  }
}

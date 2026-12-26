part of '../main.dart';

// Aday modunda oyuncunun kendi hikâyesi: kişiler, geçmiş, günlük.

class _PixelField extends StatelessWidget {
  final TextEditingController controller;
  final int max, lines;
  final String hint;
  final ValueChanged<String>? onChanged;
  const _PixelField(this.controller,
      {super.key,
      this.max = 12,
      this.lines = 1,
      this.hint = '',
      this.onChanged});

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final border = OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: Px.ink, width: u));
    return TextField(
      controller: controller,
      maxLength: max,
      minLines: 1,
      maxLines: lines,
      onChanged: onChanged,
      style: PixelText.style(context),
      cursorColor: Px.pink[2],
      decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          hintText: hint,
          hintMaxLines: 3,
          hintStyle: PixelText.style(context, color: Px.textSoft),
          counterStyle: PixelText.style(context, color: Px.textSoft),
          enabledBorder: border,
          focusedBorder: border.copyWith(
              borderSide: BorderSide(color: Px.pink[2], width: 2 * u))),
    );
  }
}

/// Hikâye defteri. [starting] iken her şey değişir; oyun başlayınca
/// yeni kişi eklenebilir ve günlük tutulur.
class _StoryView extends StatefulWidget {
  final SoloGame g;
  final bool starting;
  final VoidCallback onChanged;
  final VoidCallback? onStart;
  const _StoryView(this.g,
      {this.starting = false, required this.onChanged, this.onStart});
  @override
  State<_StoryView> createState() => _StoryViewState();
}

class _StoryViewState extends State<_StoryView> {
  final _rng = math.Random();
  late final _friend = TextEditingController(text: widget.g.s.friend);
  late final _rival = TextEditingController(text: widget.g.s.rival);
  late final _motto = TextEditingController(text: widget.g.s.motto);
  final _new = TextEditingController(), _line = TextEditingController();
  String? _tie, _msg;
  int _face = 1;
  bool _joins = true;

  SoloGame get g => widget.g;

  @override
  void dispose() {
    for (final c in [_friend, _rival, _motto, _new, _line]) {
      c.dispose();
    }
    super.dispose();
  }

  int _step(int face, int d) =>
      (face - 1 + d + portraitCount) % portraitCount + 1;

  void _open(String tie) => setState(() {
        _tie = tie;
        _msg = null;
        _joins = tieOf(tie).joins;
        _new.text = g.freeName();
        _face = 1 + _rng.nextInt(portraitCount);
      });

  void _add() {
    final why = g.castBlocked(_new.text, _tie!);
    setState(() {
      _msg = why;
      if (why == null) {
        g.addPerson(_tie!, _new.text, _face, joins: _joins);
        _tie = null;
      }
    });
    if (why == null) widget.onChanged();
  }

  // Boş yerleri rastgele kişilerle doldurur.
  void _shuffle() {
    final free = kTies.where((t) => personOf(g.s, t.key) == null).toList()
      ..shuffle(_rng);
    for (final t in free.take(3 - math.min(3, g.s.cast.length))) {
      final used = {
        g.s.portrait,
        g.s.friendPortrait,
        g.s.rivalPortrait,
        for (final p in g.s.cast) p.face
      };
      final faces = [
        for (var f = 1; f <= portraitCount; f++)
          if (!used.contains(f)) f
      ];
      g.addPerson(t.key, g.freeName(), faces[_rng.nextInt(faces.length)],
          joins: _rng.nextBool());
    }
    g.s.origin = kOrigins.keys.elementAt(_rng.nextInt(kOrigins.length));
    setState(() {
      _tie = null;
      _msg = null;
    });
    widget.onChanged();
  }

  void _start() {
    if (!g.rename(friend: _friend.text, rival: _rival.text) ||
        _friend.text.trim() == _rival.text.trim()) {
      setState(() =>
          _msg = 'Dostunun ve rakibinin farklı, boş olmayan adları olsun.');
      return;
    }
    FocusScope.of(context).unfocus();
    widget.onStart!();
  }

  Widget _faceRow(double u, int face, ValueChanged<int> on, Widget child) =>
      Row(children: [
        Column(children: [
          PixelPortrait(id: face, size: 44 * u),
          Row(mainAxisSize: MainAxisSize.min, children: [
            for (final d in [-1, 1])
              Tooltip(
                message: d < 0 ? 'Önceki yüz' : 'Sonraki yüz',
                child: PixelButton(
                    label: d < 0 ? '<' : '>',
                    expand: false,
                    ramp: Px.lilac,
                    onTap: () => on(_step(face, d))),
              ),
          ]),
        ]),
        SizedBox(width: 4 * u),
        Expanded(child: child),
      ]);

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context), s = g.s;
    Widget gap([double n = 3]) => SizedBox(height: n * u);
    Widget panel(String title, List<Widget> kids,
            [List<Color> ramp = Px.lilac]) =>
        Padding(
          padding: EdgeInsets.only(bottom: 3 * u),
          child: PixelPanel(
            ramp: ramp,
            padding: const EdgeInsets.all(4),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [PixelText(title, scale: 2), gap(), ...kids]),
          ),
        );
    final open = kTies.where((t) => personOf(s, t.key) == null).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      panel(
          'Hikâyen senin',
          [
            PixelText(widget.starting
                ? 'Nereden geldiğini ve hayatındaki kişileri sen seç. Olaylar onlara göre gelir, gerisini sen yaşarsın.'
                : kOrigins[s.origin]!),
            gap(),
            if (widget.starting) ...[
              for (final k in kOrigins.keys) ...[
                Semantics(
                  selected: s.origin == k,
                  child: PixelButton(
                      label: kOriginNames[k]!,
                      ramp: s.origin == k ? Px.pink : Px.lilac,
                      onTap: () => setState(() => s.origin = k)),
                ),
                gap(2),
              ],
              PixelText(kOrigins[s.origin]!, color: Px.textSoft),
              gap(),
            ],
            if (widget.starting) ...[
              _Cycler(
                  'Doğduğun ay',
                  {for (final (i, m) in kMonths.indexed) '$i': m},
                  '${s.birth}',
                  (k) => setState(() => s.birth = int.parse(k))),
              gap(),
            ],
            const PixelText('Hikâyenin ilk cümlesi'),
            gap(2),
            _PixelField(_motto,
                key: const ValueKey('ilk_cumle'),
                max: 100,
                lines: 3,
                hint: 'Annem bana inanmadı ama kaseti sakladı...',
                onChanged: (t) {
              s.motto = t.trim();
              widget.onChanged();
            }),
          ],
          Px.gold),
      if (widget.starting)
        panel('Dostun ve rakibin', [
          _faceRow(
              u,
              s.friendPortrait,
              (f) => setState(() => g.rename(friendFace: f)),
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const PixelText('Karşı dairedeki dostun'),
                _PixelField(_friend),
              ])),
          gap(),
          _faceRow(
              u,
              s.rivalPortrait,
              (f) => setState(() => g.rename(rivalFace: f)),
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const PixelText('Ezeli rakibin'),
                _PixelField(_rival),
              ])),
        ]),
      panel('Hayatındaki kişiler ${s.cast.length}/${SoloCast.castMax}', [
        if (s.cast.isEmpty)
          const PixelText('Henüz kimse yok. Geçmişinden birini ekle.',
              color: Px.textSoft),
        for (final p in s.cast) ...[
          Row(children: [
            PixelPortrait(id: p.face, size: 34 * u),
            SizedBox(width: 4 * u),
            Expanded(
                child: PixelText(
                    '${p.name}\n${tieOf(p.tie).label}${p.joins ? ' · yarışmada' : ''}')),
            if (s.phase == SoloPhase.hazirlik)
              Tooltip(
                message: '${p.name} hikâyeden çıksın',
                child: PixelButton(
                    label: 'Çıkar',
                    expand: false,
                    ramp: Px.red,
                    onTap: () {
                      setState(() => g.dropPerson(p.tie));
                      widget.onChanged();
                    }),
              ),
          ]),
          gap(),
        ],
        if (_tie case final t?) ...[
          PixelText(tieOf(t).label, color: Px.pink[1]),
          PixelText(tieOf(t).hint, color: Px.textSoft),
          gap(2),
          _faceRow(
              u,
              _face,
              (f) => setState(() => _face = f),
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const PixelText('Adı'),
                _PixelField(_new, key: const ValueKey('kisi_adi')),
              ])),
          if (tieOf(t).joins && s.phase == SoloPhase.hazirlik)
            PixelSwitchRow(
                glyph: PixelGlyph.mic,
                title: 'Yarışmaya katılsın',
                subtitle: 'Seninle aynı seçmelere girer, belki aynı gruba.',
                value: _joins,
                onChanged: (v) => setState(() => _joins = v)),
          gap(),
          PixelButton(
              key: const ValueKey('kisi_ekle'),
              label: 'Hikâyeme ekle',
              glyph: PixelGlyph.heart,
              onTap: _add),
          gap(2),
          PixelButton(
              label: 'Vazgeç',
              ramp: Px.blue,
              onTap: () => setState(() => _tie = null)),
        ] else if (s.cast.length < SoloCast.castMax)
          for (final t in open) ...[
            PixelButton(
                key: ValueKey('tur_${t.key}'),
                label: '+ ${t.label}\n${t.hint}',
                maxLines: 4,
                ramp: Px.lilac,
                onTap: () => _open(t.key)),
            gap(2),
          ],
        if (widget.starting && _tie == null) ...[
          gap(),
          PixelButton(
              label: 'Rastgele bir geçmiş kur',
              glyph: PixelGlyph.star,
              ramp: Px.blue,
              onTap: _shuffle),
        ],
        if (_msg case final m?) ...[
          gap(),
          Semantics(liveRegion: true, child: PixelText(m, color: Px.red[1])),
        ],
      ]),
      if (widget.starting)
        PixelButton(
            label: 'Yola çık',
            glyph: PixelGlyph.play,
            ramp: Px.gold,
            onTap: _start)
      else
        panel('Günlük', [
          const PixelText(
              'Önemli anlar kendiliğinden yazılır. Kendi satırını da ekleyebilirsin.',
              color: Px.textSoft),
          gap(2),
          _PixelField(_line,
              key: const ValueKey('gunluk'),
              max: 160,
              lines: 4,
              hint: 'Bugün...'),
          PixelButton(
              key: const ValueKey('gunluk_yaz'),
              label: 'Günlüğe yaz',
              glyph: PixelGlyph.note,
              onTap: () {
                if (_line.text.trim().isEmpty) return;
                setState(() {
                  g.note(_line.text.replaceAll('|', ' '));
                  _line.clear();
                });
                widget.onChanged();
              }),
          for (final d in s.diary) ...[
            gap(),
            PixelText(d.split('|').first, color: Px.pink[1]),
            PixelText(d.split('|').last),
          ],
        ]),
    ]);
  }
}

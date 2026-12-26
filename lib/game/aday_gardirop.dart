part of '../main.dart';

// Gardırop: saç, kıyafet, sahne kostümü. Yeni aday ekranında da kullanılır.

/// Boyanmış önizleme; hazır olana dek bir önceki kare kalır.
class _LookPreview extends StatefulWidget {
  final int face;
  final Look look;
  final double size;
  const _LookPreview(this.face, this.look, this.size);
  @override
  State<_LookPreview> createState() => _LookPreviewState();
}

class _LookPreviewState extends State<_LookPreview> {
  LookImages? _img;

  @override
  void initState() {
    super.initState();
    _paint();
  }

  @override
  void didUpdateWidget(_LookPreview old) {
    super.didUpdateWidget(old);
    if (old.look != widget.look || old.face != widget.face) _paint();
  }

  Future<void> _paint() async {
    final look = widget.look, face = widget.face;
    try {
      final img = await LookStore.paint(face, look);
      if (mounted && look == widget.look && face == widget.face) {
        setState(() => _img = img);
      }
    } catch (e) {
      debugPrint('Önizleme boyanamadı: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label:
            '${kHairNames[widget.look.hair]} ${kHairColorNames[widget.look.hairColor]} saç, ${outfitOf(widget.look.outfit).name}',
        child: PixelPortrait(
            id: widget.face,
            size: widget.size,
            mood: Mood.happy,
            image: _img?.portrait),
      );
}

/// Önceki/sonraki ile gezilen seçenek.
class _Cycler extends StatelessWidget {
  final String title;
  final Map<String, String> names;
  final String value;
  final ValueChanged<String> onPick;
  const _Cycler(this.title, this.names, this.value, this.onPick);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final keys = names.keys.toList();
    final i = math.max(0, keys.indexOf(value));
    Widget step(int d) => Tooltip(
          message: '$title: ${d < 0 ? 'önceki' : 'sonraki'}',
          child: PixelButton(
              key: ValueKey('${title}_$d'),
              label: d < 0 ? '<' : '>',
              expand: false,
              ramp: Px.lilac,
              onTap: () => onPick(keys[(i + d + keys.length) % keys.length])),
        );
    return Padding(
      padding: EdgeInsets.only(bottom: 2 * u),
      child: Row(children: [
        step(-1),
        Expanded(
          child: Column(children: [
            PixelText(title, color: Px.textSoft, align: TextAlign.center),
            PixelText(names[value] ?? value, align: TextAlign.center),
          ]),
        ),
        step(1),
      ]),
    );
  }
}

class _WardrobeView extends StatefulWidget {
  final SoloGame g;
  final VoidCallback onChanged;
  const _WardrobeView(this.g, {required this.onChanged});
  @override
  State<_WardrobeView> createState() => _WardrobeViewState();
}

class _WardrobeViewState extends State<_WardrobeView> {
  late Look _try = widget.g.look;
  int _tab = 0;
  String? _msg;

  SoloGame get g => widget.g;

  void _done(String m, bool ok) {
    GameAudio.play(ok ? Sfx.para : Sfx.red);
    setState(() => _msg = m);
    if (ok) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context), s = g.s;
    final o = outfitOf(_try.outfit);
    final own = g.wardrobe.contains(o.key);
    final hairNew =
        _try.hair != g.look.hair || _try.hairColor != g.look.hairColor;
    void set(Look l) => setState(() {
          _try = l;
          _msg = null;
        });
    Widget gap = SizedBox(height: 3 * u);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PixelPanel(
        ramp: Px.gold,
        child: Row(children: [
          _LookPreview(s.portrait, _try, 72 * u),
          SizedBox(width: 5 * u),
          Expanded(
            child: PixelText(
                'Sezonun tarzı: ${g.season.label}\nSenin tarzın: ${g.myTag.label}\n${g.inStyle ? 'Sezona uyuyorsun: şarkı ve reklam kazancın %10 fazla.' : g.stale ? 'Bu kıyafeti çok giydin, kimse şaşırmıyor.' : 'Sezonun tarzını giyersen şarkı ve reklam kazancın artar.'}'),
          ),
        ]),
      ),
      gap,
      _SoloTabs(const ['Kıyafet', 'Saç', 'Sahne'], _tab, (i) {
        setState(() {
          _tab = i;
          _try = i == 2 ? g.stageLook : g.look;
          _msg = null;
        });
      }),
      if (_msg case final m?) ...[
        Semantics(liveRegion: true, child: PixelText(m, color: Colors.white)),
        gap,
      ],
      PixelPanel(
        ramp: Px.lilac,
        padding: const EdgeInsets.all(4),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_tab == 1) ...[
            _Cycler('Saç modeli', kHairNames, _try.hair,
                (k) => set(_try.copy(hair: k))),
            _Cycler('Saç rengi', kHairColorNames, _try.hairColor,
                (k) => set(_try.copy(hairColor: k))),
            PixelButton(
                key: const ValueKey('kuafor'),
                label: 'Kuaföre git (${fmtMoney(g.hairPrice)}₺)',
                ramp: hairNew && s.money >= g.hairPrice ? Px.pink : Px.grey,
                onTap: () {
                  final why = g.hairBlocked(_try.hair, _try.hairColor);
                  _done(why ?? g.cutHair(_try.hair, _try.hairColor)!,
                      why == null);
                }),
            gap,
            _Cycler('Aksesuar', kAccessoryNames, _try.accessory, (k) {
              g.setAccessory(k);
              set(_try.copy(accessory: k));
              widget.onChanged();
            }),
          ] else ...[
            _Cycler(
                _tab == 2 ? 'Kostüm' : 'Kıyafet',
                {
                  for (final x in kOutfits)
                    if (_tab == 0 || g.wardrobe.contains(x.key))
                      x.key:
                          '${x.name}\n${x.tag.label}${g.wardrobe.contains(x.key) ? ' · dolabında' : ' · ${fmtMoney(g.priced(x.price))}₺'}'
                },
                _try.outfit,
                (k) => set(_try.copy(outfit: k))),
            _Cycler('Ana renk', kClothNames, _try.color,
                (k) => set(_try.copy(color: k))),
            _Cycler('İkinci renk', kClothNames, _try.color2,
                (k) => set(_try.copy(color2: k))),
            if (_tab == 0) ...[
              PixelButton(
                  key: const ValueKey('giy'),
                  label:
                      own ? 'Giy' : 'Satın al ve giy (${fmtMoney(g.priced(o.price))}₺)',
                  ramp: g.outfitBlocked(o) == null ? Px.pink : Px.grey,
                  onTap: () {
                    final ok =
                        g.wear(o, color: _try.color, color2: _try.color2);
                    _done(ok ? '${o.name} üstünde.' : g.outfitBlocked(o)!, ok);
                  }),
              if (o.stage) ...[
                gap,
                const PixelText(
                    'Bu bir sahne kostümü. Aldıktan sonra Sahne sekmesinden seç, şarkı geceni güçlendirir.',
                    color: Px.textSoft),
              ],
            ] else ...[
              PixelButton(
                  key: const ValueKey('kostum'),
                  label: g.career && !g.boss
                      ? 'Stiliste öner'
                      : 'Sahne kostümüm olsun',
                  ramp: Px.pink,
                  onTap: () {
                    final r =
                        g.pickStage(o, color: _try.color, color2: _try.color2);
                    if (!r.ok) widget.onChanged();
                    _done(r.text, r.ok);
                  }),
              if (s.stage != null) ...[
                gap,
                PixelButton(
                    label: 'Sahnede de günlük giyin',
                    ramp: Px.blue,
                    onTap: () => _done(g.pickStage(null).text, true)),
              ],
              gap,
              const PixelText(
                  'Dolabındaki her kıyafet sahneye çıkabilir. Asıl sahne kostümlerini Kıyafet sekmesinde bulursun.',
                  color: Px.textSoft),
            ],
          ],
        ]),
      ),
    ]);
  }
}

/// Yeni adayın görünüşü: her şey bedava, yalnızca günlük kıyafetler.
class _LookPicker extends StatelessWidget {
  final int face;
  final Look look;
  final ValueChanged<Look> onChanged;
  const _LookPicker(this.face, this.look, this.onChanged);
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Cycler(
            'Ten', kSkinNames, look.skin, (k) => onChanged(look.copy(skin: k))),
        _Cycler('Saç modeli', kHairNames, look.hair,
            (k) => onChanged(look.copy(hair: k))),
        _Cycler('Saç rengi', kHairColorNames, look.hairColor,
            (k) => onChanged(look.copy(hairColor: k))),
        _Cycler(
            'Kıyafet',
            {
              for (final o in kOutfits)
                if (!o.stage) o.key: o.name
            },
            look.outfit,
            (k) => onChanged(look.copy(outfit: k))),
        _Cycler('Ana renk', kClothNames, look.color,
            (k) => onChanged(look.copy(color: k))),
        _Cycler('İkinci renk', kClothNames, look.color2,
            (k) => onChanged(look.copy(color2: k))),
        _Cycler('Aksesuar', kAccessoryNames, look.accessory,
            (k) => onChanged(look.copy(accessory: k))),
      ]);
}

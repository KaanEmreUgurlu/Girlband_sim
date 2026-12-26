// Piksel araç takımı: bütün ölçüler "sanat pikseli" cinsindendir ve ekranda
// her zaman tam sayı fiziksel piksele denk gelir (bulanıklaşma olmaz).
import 'dart:ui' as ui;
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/widgets.dart' show GameFeedback;
import 'pixel_glyphs.dart';

import 'gorunus.dart';

export 'pixel_glyphs.dart';

/// Ekran ayarları (Ayarlar ekranı ve MyApp güncel tutar).
class PixelSettings {
  PixelSettings._();
  static bool simpleText = false;
  static bool calmLights = false;

  /// Son hesaplanan sanat pikseli (bağlamı olmayan çizimler için).
  static double unit = 1;
}

/// Bir sanat pikselinin mantıksal (dp) boyutu. Dar kenara ~240-300 piksel sığar.
double pixelUnit(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  final dpr = MediaQuery.devicePixelRatioOf(context);
  final n = math.max(1, (size.shortestSide * dpr / 240).floor());
  return n / dpr;
}

class Px {
  Px._();
  static const ink = Color(0xFF2A0F3E);
  static const night = Color(0xFF1C1048);
  static const paper = Color(0xFFFBE6FA);
  static const paperDim = Color(0xFFECC8F2);
  static const paperDark = Color(0xFFC79BE0);
  static const textSoft = Color(0xFF6A2A7C);

  // koyu kontur → açık parıltı
  static const pink = [
    Color(0xFF4F0F45),
    Color(0xFFA81C74),
    Color(0xFFE83A94),
    Color(0xFFFF74B4),
    Color(0xFFFFC2E0)
  ];
  static const blue = [
    Color(0xFF152A66),
    Color(0xFF2450B4),
    Color(0xFF2F78E0),
    Color(0xFF4FA2F8),
    Color(0xFFC8F4FF)
  ];
  static const lilac = [
    Color(0xFF38205E),
    Color(0xFF6A45A4),
    Color(0xFF8A62C8),
    Color(0xFFA47CE0),
    Color(0xFFEFDCFF)
  ];
  static const gold = [
    Color(0xFF6A3410),
    Color(0xFFC07820),
    Color(0xFFF0A830),
    Color(0xFFFFD04C),
    Color(0xFFFFF2A8)
  ];
  static const red = [
    Color(0xFF4A0A24),
    Color(0xFF9C1840),
    Color(0xFFD42C54),
    Color(0xFFF04C6C),
    Color(0xFFFFB8C4)
  ];
  static const grey = [
    Color(0xFF3A2E4E),
    Color(0xFF6A5C80),
    Color(0xFF85789A),
    Color(0xFF9C90B0),
    Color(0xFFD8D0E4)
  ];
}

/// Piksel yazı. [scale] 1 = normal, 2 = başlık. "Sade yazı" açıksa Baloo 2.
class PixelText extends StatelessWidget {
  final String text;
  final int scale;
  final Color color;
  final TextAlign? align;
  final int? maxLines;
  final Color? shadow;
  const PixelText(this.text,
      {super.key,
      this.scale = 1,
      this.color = Px.ink,
      this.align,
      this.maxLines,
      this.shadow});

  static TextStyle style(BuildContext context,
      {int scale = 1, Color color = Px.ink, Color? shadow}) {
    final u = pixelUnit(context);
    if (PixelSettings.simpleText) {
      return TextStyle(
          fontFamily: 'Baloo2',
          fontWeight: FontWeight.w700,
          fontSize: scale == 1 ? 14.5 : 12.0 + 6 * scale,
          height: 1.25,
          color: color);
    }
    return TextStyle(
      fontFamily: 'GirlbandPixel',
      fontSize: 10 * u * scale,
      height: 1.3,
      letterSpacing: 0,
      fontWeight: FontWeight.w400,
      color: color,
      shadows: shadow == null
          ? null
          : [Shadow(color: shadow, offset: Offset(u * scale, u * scale))],
    );
  }

  @override
  Widget build(BuildContext context) => Text(text,
      textAlign: align,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      // Piksel yazı büyütülünce bozulur; büyük yazı isteyen "sade yazı" alır.
      textScaler: PixelSettings.simpleText ? null : TextScaler.noScaling,
      style: style(context, scale: scale, color: color, shadow: shadow));
}

/// Tek renk, 11x11 piksel ikon.
class PixelIcon extends StatelessWidget {
  final PixelGlyph glyph;
  final Color color;
  final int scale;
  const PixelIcon(this.glyph, {super.key, this.color = Px.ink, this.scale = 1});

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context) * scale;
    return ExcludeSemantics(
      child: CustomPaint(
          size: Size.square(11 * u), painter: _GlyphPainter(glyph, color, u)),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  final PixelGlyph glyph;
  final Color color;
  final double u;
  _GlyphPainter(this.glyph, this.color, this.u);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..isAntiAlias = false;
    final rows = glyph.rows;
    for (var y = 0; y < rows.length; y++) {
      var x = 0;
      while (x < rows[y].length) {
        if (rows[y][x] != '#') {
          x++;
          continue;
        }
        final start = x;
        while (x < rows[y].length && rows[y][x] == '#') {
          x++;
        }
        canvas.drawRect(Rect.fromLTWH(start * u, y * u, (x - start) * u, u), p);
      }
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter o) =>
      o.glyph != glyph || o.color != color || o.u != u;
}

/// Parlak çerçeveli lila panel.
class PixelPanel extends StatelessWidget {
  final Widget child;
  final List<Color> ramp;
  final Color fill;
  final EdgeInsets padding; // sanat pikseli
  const PixelPanel(
      {super.key,
      required this.child,
      this.ramp = Px.pink,
      this.fill = Px.paper,
      this.padding = const EdgeInsets.all(8)});

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return CustomPaint(
      painter: _PanelPainter(ramp, fill, u),
      child: Padding(
          padding: (padding + const EdgeInsets.all(5)) * u, child: child),
    );
  }
}

class _PanelPainter extends CustomPainter {
  final List<Color> ramp;
  final Color fill;
  final double u;
  _PanelPainter(this.ramp, this.fill, this.u);

  @override
  void paint(Canvas canvas, Size size) {
    final w = (size.width / u).round(), h = (size.height / u).round();
    final p = Paint()..isAntiAlias = false;
    void r(num x, num y, num rw, num rh, Color c) => canvas.drawRect(
        Rect.fromLTWH(x * u, y * u, rw * u, rh * u), p..color = c);
    r(2, 0, w - 4, h, ramp[0]);
    r(0, 2, w, h - 4, ramp[0]);
    r(1, 1, w - 2, h - 2, ramp[0]);
    r(2, 1, w - 4, h - 2, ramp[2]);
    r(1, 2, w - 2, h - 4, ramp[2]);
    r(2, 1, w - 4, 1, ramp[4]);
    r(2, h - 2, w - 4, 1, ramp[1]);
    for (var i = 5; i < w - 5; i += 6) {
      final c = (i ~/ 6) % 3 == 0 ? Colors.white : ramp[3];
      r(i, 2, 1, 1, c);
      r(i, h - 3, 1, 1, c);
    }
    r(4, 4, w - 8, h - 8, ramp[0]);
    r(5, 5, w - 10, h - 10, fill);
    r(5, 5, w - 10, 1, Colors.white.withAlpha(150));
    // köşe pırıltıları
    for (final c in [(3, 3), (w - 4, h - 4)]) {
      r(c.$1 - 2, c.$2, 5, 1, ramp[4]);
      r(c.$1, c.$2 - 2, 1, 5, ramp[4]);
      r(c.$1, c.$2, 1, 1, Colors.white);
    }
  }

  @override
  bool shouldRepaint(_PanelPainter o) =>
      o.u != u || o.fill != fill || o.ramp != ramp;
}

/// Basınca çöken piksel buton. [onTap] null ise gri görünür.
class PixelButton extends StatefulWidget {
  final String label;
  final PixelGlyph? glyph;
  final IconData? icon; // henüz piksel ikonu olmayan eski ekranlar için
  final VoidCallback? onTap;
  final List<Color> ramp;
  final bool expand;
  final bool stacked; // ikon üstte, yazı altta
  final int maxLines;
  const PixelButton(
      {super.key,
      required this.label,
      required this.onTap,
      this.glyph,
      this.icon,
      this.ramp = Px.pink,
      this.expand = true,
      this.stacked = false,
      this.maxLines = 2});

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final on = widget.onTap != null;
    final ramp = on ? widget.ramp : Px.grey;
    final label = PixelText(widget.label,
        color: Colors.white,
        shadow: ramp[0],
        align: TextAlign.center,
        maxLines: widget.maxLines);
    final icon = widget.glyph != null
        ? PixelIcon(widget.glyph!, color: Colors.white)
        : widget.icon != null
            ? Icon(widget.icon, color: Colors.white, size: 13 * u)
            : null;
    final body = widget.label.isEmpty && icon != null
        ? icon
        : widget.stacked
            ? Column(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[icon, SizedBox(height: 3 * u)],
                label
              ])
            : Row(
                mainAxisSize:
                    widget.expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                    if (icon != null) ...[icon, SizedBox(width: 6 * u)],
                    Flexible(child: label),
                  ]);
    return Semantics(
      button: true,
      enabled: on,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => setState(() => _down = true) : null,
        onTapCancel: on ? () => setState(() => _down = false) : null,
        onTapUp: on ? (_) => setState(() => _down = false) : null,
        onTap: on
            ? () {
                GameFeedback.tap();
                widget.onTap!();
              }
            : null,
        child: ConstrainedBox(
          constraints:
              BoxConstraints(minHeight: math.max(48, 28 * u), minWidth: 48),
          child: CustomPaint(
            painter: _ButtonPainter(ramp, u, _down),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  7 * u, (_down ? 8 : 6) * u, 7 * u, (_down ? 6 : 8) * u),
              child: Center(
                  widthFactor: widget.expand ? null : 1,
                  heightFactor: 1,
                  child: body),
            ),
          ),
        ),
      ),
    );
  }
}

class _ButtonPainter extends CustomPainter {
  final List<Color> ramp;
  final double u;
  final bool down;
  _ButtonPainter(this.ramp, this.u, this.down);

  @override
  void paint(Canvas canvas, Size size) {
    final w = (size.width / u).round(), h = (size.height / u).round();
    final p = Paint()..isAntiAlias = false;
    void r(num x, num y, num rw, num rh, Color c) => canvas.drawRect(
        Rect.fromLTWH(x * u, y * u, rw * u, rh * u), p..color = c);
    final t = down ? 2 : 0;
    r(1, t, w - 2, h - t, ramp[0]);
    r(0, t + 1, w, h - t - 2, ramp[0]);
    r(1, t + 1, w - 2, h - t - 2, ramp[2]);
    r(1, t + 1, w - 2, 1, ramp[4]);
    r(1, t + 2, w - 2, 1, ramp[3]);
    if (!down) r(1, h - 5, w - 2, 4, ramp[1]);
    r(3, t + 4, 5, 1, Colors.white);
    r(3, t + 4, 1, 3, Colors.white);
  }

  @override
  bool shouldRepaint(_ButtonPainter o) =>
      o.down != down || o.u != u || o.ramp != ramp;
}

/// Açma/kapama satırı.
class PixelSwitchRow extends StatelessWidget {
  final PixelGlyph glyph;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const PixelSwitchRow(
      {super.key,
      required this.glyph,
      required this.title,
      required this.subtitle,
      required this.value,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return MergeSemantics(
      child: Semantics(
        toggled: value,
        child: InkWell(
          onTap: () {
            GameFeedback.tap();
            onChanged(!value);
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 4 * u),
              child: Row(children: [
                PixelIcon(glyph, color: Px.pink[2]),
                SizedBox(width: 8 * u),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                      PixelText(title),
                      PixelText(subtitle, color: Px.textSoft),
                    ])),
                SizedBox(width: 6 * u),
                CustomPaint(
                    size: Size(28 * u, 14 * u),
                    painter: _SwitchPainter(value, u)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchPainter extends CustomPainter {
  final bool on;
  final double u;
  _SwitchPainter(this.on, this.u);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    void r(num x, num y, num w, num h, Color c) => canvas.drawRect(
        Rect.fromLTWH(x * u, y * u, w * u, h * u), p..color = c);
    r(1, 0, 26, 14, Px.ink);
    r(0, 1, 28, 12, Px.ink);
    r(1, 1, 26, 12, on ? Px.pink[2] : Px.grey[1]);
    r(1, 1, 26, 2, on ? Px.pink[1] : Px.grey[0]);
    final x = on ? 15 : 2;
    r(x, 2, 11, 10, Px.ink);
    r(x + 1, 3, 9, 8, Colors.white);
    r(x + 1, 9, 9, 2, Px.paperDark);
  }

  @override
  bool shouldRepaint(_SwitchPainter o) => o.on != on || o.u != u;
}

// ── Karakterler ──────────────────────────────────────────────────────────

/// Portre ifadeleri; sıra görseldeki sırayla aynıdır.
enum Mood { normal, happy, tired, angry, sad }

const int portraitCount = 60;

/// Aday modunun ünlüleri ve anne dahil bütün yüzler.
const int faceCount = 75;

/// Üyenin moral ve yorgunluğundan (0..100) yüz ifadesi.
Mood moodOf(int mood, int fatigue) {
  if (fatigue >= 75) return Mood.tired;
  if (mood < 20) return Mood.sad;
  if (mood < 40) return Mood.angry;
  if (mood >= 75) return Mood.happy;
  return Mood.normal;
}

/// Kayıttaki `assets/idols/N.png` değerinden karakter numarası.
/// Tanınmayan değerde null döner (yedek görünüm).
int? portraitId(String? imagePath) {
  final m = RegExp(r'^assets/idols/(\d+)\.png$').firstMatch(imagePath ?? '');
  final n = m == null ? null : int.tryParse(m.group(1)!);
  return n != null && n >= 1 && n <= portraitCount ? n : null;
}

/// Kare alana yüz ortalanmış portre; tam sayı büyütme kullanır.
class PixelPortrait extends StatelessWidget {
  final int id;
  final Mood mood;
  final double size;
  final ui.Image? image; // önizleme: hazır boyanmış görünüş
  const PixelPortrait(
      {super.key,
      this.image,
      required this.id,
      required this.size,
      this.mood = Mood.normal});

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final k = math.max(1, (size * dpr / 50).round()) / dpr;
    // Büyük karede bütün büst alta oturur, küçükte yüz ortalanır.
    final top = 64 * k <= size ? size - 64 * k : size / 2 - 30 * k;
    return SizedBox.square(
      dimension: size,
      child: ClipRect(
        child: Stack(children: [
          Positioned(
            left: size / 2 - (32 + 64 * mood.index) * k,
            top: top,
            width: 320 * k,
            height: 64 * k,
            child: ListenableBuilder(
              listenable: LookStore.I,
              builder: (_, __) =>
                  switch (image ?? LookStore.I.of(id)?.portrait) {
                final img? => RawImage(
                    image: img,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.none),
                _ => Image.asset('assets/portraits/$id.png',
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.none,
                    gaplessPlayback: true,
                    excludeFromSemantics: true),
              },
            ),
          ),
        ]),
      ),
    );
  }
}

/// Tam sayı büyütülen sabit görsel ([w]x[h] sanat pikseli).
class PixelImage extends StatelessWidget {
  final String asset;
  final int w, h;
  final String? label;
  const PixelImage(this.asset, this.w, this.h, {super.key, this.label});
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return Image.asset(asset,
        width: w * u,
        height: h * u,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.none,
        semanticLabel: label,
        excludeFromSemantics: label == null);
  }
}

// ── Zemin ────────────────────────────────────────────────────────────────

/// Gece şehri zemini + yanıp sönen yıldızlar.
class PixelBackdrop extends StatelessWidget {
  final String asset;
  final Widget child;
  const PixelBackdrop(
      {super.key, this.asset = 'assets/pixel/gece.png', required this.child});

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Px.night,
        image: DecorationImage(
            image: AssetImage(asset),
            fit: BoxFit.none, // varsayılan (scaleDown) pikselleri bozar
            scale: 1 / u,
            alignment: Alignment.bottomCenter,
            repeat: ImageRepeat.repeatX,
            filterQuality: FilterQuality.none),
      ),
      child: Stack(fit: StackFit.expand, children: [
        const IgnorePointer(child: RepaintBoundary(child: PixelTwinkles())),
        child,
      ]),
    );
  }
}

class PixelTwinkles extends StatefulWidget {
  const PixelTwinkles({super.key});
  @override
  State<PixelTwinkles> createState() => _PixelTwinklesState();
}

class _PixelTwinklesState extends State<PixelTwinkles> {
  Timer? _timer;
  int _frame = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    if (PixelSettings.calmLights || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _timer = Timer.periodic(
        const Duration(milliseconds: 450), (_) => setState(() => _frame++));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
      painter: _TwinklePainter(_frame, pixelUnit(context)),
      size: Size.infinite);
}

class _TwinklePainter extends CustomPainter {
  final int frame;
  final double u;
  _TwinklePainter(this.frame, this.u);

  static final _stars = () {
    final r = math.Random(11);
    return List.generate(
        34, (_) => (r.nextDouble(), r.nextDouble() * .7, r.nextInt(8)));
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    for (final s in _stars) {
      final x = (size.width * s.$1 / u).floor() * u;
      final y = (size.height * s.$2 / u).floor() * u;
      p.color = const Color(0xFFF0DCFF);
      canvas.drawRect(Rect.fromLTWH(x, y, u, u), p);
      if ((frame + s.$3) % 8 == 0) {
        p.color = const Color(0xFFD8B4FF);
        canvas.drawRect(Rect.fromLTWH(x - u, y, 3 * u, u), p);
        canvas.drawRect(Rect.fromLTWH(x, y - u, u, 3 * u), p);
      }
    }
  }

  @override
  bool shouldRepaint(_TwinklePainter o) => o.frame != frame || o.u != u;
}

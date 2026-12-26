// Material parçalarının piksel karşılıkları. Ekran dosyaları material.dart'ı
// `hide Text, Icon, CircularProgressIndicator` ile alıp bunları kullanır;
// böylece emoji ve düz ikonlar da piksel ikona dönüşür.
import 'dart:async';

import 'package:flutter/material.dart' as m;
import 'package:flutter/material.dart'
    hide Text, Icon, CircularProgressIndicator;

import 'pixel.dart';

typedef _G = PixelGlyph;

const _pink = Color(0xFFFF74B4);
const _gold = Color(0xFFFFD04C);
const _blue = Color(0xFF6CC8FF);
const _red = Color(0xFFFF6480);
const _lilac = Color(0xFFC6A2F4);
const _mint = Color(0xFF6CF0E0);

/// Emoji → (ikon, renk). Kayıtlardaki eski metinler de bundan geçer.
const Map<String, (PixelGlyph, Color)> kEmojiGlyphs = {
  '🔥': (_G.fire, Color(0xFFFF9A3C)), '🌶': (_G.fire, _red), //
  '🎤': (_G.mic, _pink), '💜': (_G.heart, _lilac),
  '🤍': (_G.heart, Colors.white),
  '⚠': (_G.warning, _gold), '🚨': (_G.warning, _red),
  '🏆': (_G.trophy, _gold), '🏅': (_G.medal, _gold), '👑': (_G.crown, _gold),
  '🌟': (_G.star, _gold), '⭐': (_G.star, _gold), '✨': (_G.star, _pink),
  '💫': (_G.star, _blue), '🎉': (_G.star, _pink), '👏': (_G.hands, _gold),
  '📰': (_G.news, _blue), '🎵': (_G.note, _pink), '🎶': (_G.note, _blue),
  '🎧': (_G.disc, _lilac), '💿': (_G.disc, _blue), '⚔': (_G.sword, _red),
  '🔔': (_G.bell, _gold), '💔': (_G.broken, _red),
  '😬': (_G.angry, _gold), '😡': (_G.angry, _red), '🙄': (_G.angry, _gold),
  '😭': (_G.sad, _blue), '😞': (_G.sad, _blue), '😟': (_G.sad, _blue),
  '😕': (_G.sad, _gold), '🥹': (_G.happy, _pink), '😎': (_G.happy, _blue),
  '🙂': (_G.happy, _gold), '😴': (_G.zzz, _blue), '🛌': (_G.bed, _lilac),
  '🎯': (_G.target, _red), '🔒': (_G.lock, _lilac), '🚀': (_G.rocket, _blue),
  '🐦': (_G.chat, _blue), '💬': (_G.chat, _pink), '🤝': (_G.hands, _pink),
  '🙏': (_G.hands, _gold), '🤞': (_G.hands, _pink), '💪': (_G.bolt, _gold),
  '📺': (_G.tv, _lilac), '📣': (_G.megaphone, _pink), '💰': (_G.coin, _gold),
  '⚡': (_G.bolt, _gold), '🔴': (_G.dot, _red), '🟢': (_G.dot, _mint),
  '🟡': (_G.dot, _gold), '🎁': (_G.gift, _pink), '🎀': (_G.gift, _pink),
  '🚌': (_G.bus, _gold), '🚐': (_G.bus, _blue), '✈': (_G.plane, _blue),
  '👯': (_G.dance, _pink), '🏃': (_G.dance, _blue), '💅': (_G.gem, _pink),
  '💄': (_G.gem, _pink), '💎': (_G.gem, _blue), '📈': (_G.up, _mint),
  '📉': (_G.down, _red), '📊': (_G.chart, _blue), '🔂': (_G.loop, _mint),
  '📱': (_G.phone, _blue), '🌸': (_G.flower, _pink), '☀': (_G.sun, _gold),
  '🍂': (_G.leaf, Color(0xFFFF9A3C)), '❄': (_G.snow, _blue),
  '👀': (_G.eye, Colors.white), '🕰': (_G.clock, _lilac), //
  '💡': (_G.light, _gold), '🏖': (_G.palm, _mint), '🗓': (_G.calendar, _pink),
  '📅': (_G.calendar, _pink), '✂': (_G.scissors, _blue),
  '⏭': (_G.forward, _pink), '⏩': (_G.forward, _pink), '📖': (_G.book, _blue),
  '✅': (_G.check, _mint), '✉': (_G.mail, _blue), '🔟': (_G.target, _pink),
  '🏟': (_G.stadium, _pink), '👥': (_G.people, _lilac),
  '🏢': (_G.building, _blue), '📸': (_G.camera, _lilac),
  '🍕': (_G.food, _gold), '🥤': (_G.food, _pink), '🍫': (_G.food, _lilac),
  '👗': (_G.dress, _pink), '🤷': (_G.help, _lilac),
};

final _emoji = RegExp(
    r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B50}\u{23E9}-\u{23FA}]'
    r'\uFE0F?(?:\u200D[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}]\uFE0F?)*',
    unicode: true);

/// Emojileri siler (yalnızca düz yazı gereken yerler için).
String stripEmoji(String s) =>
    s.replaceAll(_emoji, '').replaceAll(RegExp(r'\s+'), ' ').trim();

(PixelGlyph, Color)? glyphForEmoji(String e) =>
    kEmojiGlyphs[String.fromCharCode(e.runes.first)];

/// Flutter'daki Text ile aynı kullanım; piksel yazı ve piksel ikonla çizilir.
class Text extends StatelessWidget {
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  const Text(this.data,
      {super.key,
      this.style,
      this.textAlign,
      this.maxLines,
      this.overflow,
      this.softWrap});

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    final base = DefaultTextStyle.of(context).style.merge(style);
    final simple = PixelSettings.simpleText;
    final size = base.fontSize ?? 14;
    final k = size >= 34 ? 3 : (size >= 19 ? 2 : 1);
    final st = simple
        ? base
        : base.copyWith(
            fontFamily: 'GirlbandPixel',
            fontSize: 10 * u * k,
            height: 1.3,
            letterSpacing: 0,
            fontStyle: FontStyle.normal,
            fontWeight: FontWeight.w400);
    final scaler = simple ? null : TextScaler.noScaling;
    if (!_emoji.hasMatch(data)) {
      return m.Text(data,
          style: st,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
          softWrap: softWrap,
          textScaler: scaler);
    }
    final spans = <InlineSpan>[];
    var at = 0;
    for (final e in _emoji.allMatches(data)) {
      if (e.start > at) spans.add(TextSpan(text: data.substring(at, e.start)));
      final g = glyphForEmoji(e[0]!);
      if (g != null) {
        spans.add(WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: PixelIcon(g.$1, color: g.$2, scale: k)));
      }
      at = e.end;
    }
    if (at < data.length) spans.add(TextSpan(text: data.substring(at)));
    return m.Text.rich(TextSpan(children: spans),
        style: st,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        softWrap: softWrap,
        textScaler: scaler,
        semanticsLabel: stripEmoji(data));
  }
}

final Map<IconData, PixelGlyph> _icons = {
  Icons.favorite: _G.heart, Icons.favorite_border: _G.heart, //
  Icons.volunteer_activism: _G.heart, Icons.check_circle: _G.check,
  Icons.check: _G.check, Icons.verified: _G.check, Icons.bolt: _G.bolt,
  Icons.fitness_center: _G.bolt, Icons.local_fire_department: _G.fire,
  Icons.workspace_premium: _G.medal, Icons.military_tech: _G.medal,
  Icons.music_note: _G.note, Icons.album: _G.disc, Icons.auto_awesome: _G.star,
  Icons.star_rounded: _G.star, Icons.celebration: _G.star,
  Icons.emoji_events: _G.trophy, Icons.mic: _G.mic,
  Icons.mic_external_on: _G.mic, Icons.podcasts: _G.mic,
  Icons.school: _G.cap, Icons.add: _G.plus, Icons.add_circle_outline: _G.plus,
  Icons.lock: _G.lock, Icons.lock_outline: _G.lock, Icons.groups: _G.people,
  Icons.groups_2: _G.people, Icons.people_alt: _G.people,
  Icons.diversity_3: _G.people, Icons.manage_accounts: _G.person,
  Icons.person: _G.person, Icons.beach_access: _G.palm,
  Icons.payments: _G.coin, Icons.savings_outlined: _G.wallet,
  Icons.trending_up: _G.up, Icons.public: _G.chart,
  Icons.directions_bus: _G.bus, Icons.forum: _G.chat,
  Icons.mode_comment_outlined: _G.chat, Icons.tag: _G.chat,
  Icons.chevron_right: _G.play, Icons.publish: _G.up,
  Icons.directions_run: _G.dance, Icons.graphic_eq: _G.note,
  Icons.home: _G.home, Icons.stadium: _G.stadium, Icons.movie: _G.film,
  Icons.gavel: _G.target, Icons.remove_red_eye: _G.eye, Icons.repeat: _G.loop,
  Icons.campaign: _G.megaphone, Icons.campaign_outlined: _G.megaphone,
  Icons.tv: _G.tv, Icons.shield_outlined: _G.shield,
  Icons.science_outlined: _G.flask, Icons.history_edu_outlined: _G.pencil,
  Icons.tag_faces: _G.happy, Icons.handshake: _G.hands,
};

PixelGlyph glyphForIcon(IconData? i) => _icons[i] ?? _G.star;

/// Flutter'daki Icon ile aynı kullanım; en yakın piksel ikonu çizer.
class Icon extends StatelessWidget {
  final IconData? icon;
  final double? size;
  final Color? color;
  const Icon(this.icon, {super.key, this.size, this.color});

  @override
  Widget build(BuildContext context) {
    final s = size ?? 20;
    return PixelIcon(glyphForIcon(icon),
        color: color ?? IconTheme.of(context).color ?? Colors.white,
        scale: s >= 44 ? 3 : (s >= 26 ? 2 : 1));
  }
}

/// Dönen halka yerine zıplayan üç kare.
class CircularProgressIndicator extends StatefulWidget {
  const CircularProgressIndicator({super.key});
  @override
  State<CircularProgressIndicator> createState() => _SpinnerState();
}

class _SpinnerState extends State<CircularProgressIndicator> {
  Timer? _t;
  int _f = 0;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(
        const Duration(milliseconds: 200), (_) => setState(() => _f++));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return Semantics(
      label: 'Yükleniyor',
      child: SizedBox(
        width: 30 * u,
        height: 14 * u,
        child: Stack(children: [
          for (var i = 0; i < 3; i++)
            Positioned(
              left: (2 + i * 10) * u,
              top: (_f % 3 == i ? 0 : 5) * u,
              child: SizedBox.square(
                  dimension: 6 * u,
                  child: ColoredBox(color: [_pink, _lilac, _blue][i])),
            ),
        ]),
      ),
    );
  }
}

/// Köşeleri bir piksel kesik, istenirse kabartmalı çerçeve.
class PixelBorder extends OutlinedBorder {
  final bool bevel;
  const PixelBorder({super.side, this.bevel = false});

  double get _u => PixelSettings.unit;

  Path _path(Rect r) {
    final u = _u;
    return Path()
      ..addPolygon([
        r.topLeft + Offset(2 * u, 0), r.topRight + Offset(-2 * u, 0), //
        r.topRight + Offset(-2 * u, u), r.topRight + Offset(-u, u),
        r.topRight + Offset(-u, 2 * u), r.topRight + Offset(0, 2 * u),
        r.bottomRight + Offset(0, -2 * u), r.bottomRight + Offset(-u, -2 * u),
        r.bottomRight + Offset(-u, -u), r.bottomRight + Offset(-2 * u, -u),
        r.bottomRight + Offset(-2 * u, 0), r.bottomLeft + Offset(2 * u, 0),
        r.bottomLeft + Offset(2 * u, -u), r.bottomLeft + Offset(u, -u),
        r.bottomLeft + Offset(u, -2 * u), r.bottomLeft + Offset(0, -2 * u),
        r.topLeft + Offset(0, 2 * u), r.topLeft + Offset(u, 2 * u),
        r.topLeft + Offset(u, u), r.topLeft + Offset(2 * u, u),
      ], true);
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(_u);
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);
  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(_u));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final u = _u;
    final p = Paint()..isAntiAlias = false;
    void box(double x, double y, double w, double h, Color c) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), p..color = c);
    final r = rect;
    if (bevel) {
      box(r.left + 2 * u, r.top + u, r.width - 4 * u, u,
          Colors.white.withAlpha(150));
      box(r.left + u, r.bottom - 4 * u, r.width - 2 * u, 3 * u,
          const Color(0x552A0F3E));
      box(r.left + 3 * u, r.top + 3 * u, 4 * u, u, Colors.white);
      box(r.left + 3 * u, r.top + 3 * u, u, 3 * u, Colors.white);
    }
    final c = side.style == BorderStyle.none ? null : side.color;
    if (c == null) return;
    box(r.left + 2 * u, r.top, r.width - 4 * u, u, c);
    box(r.left + 2 * u, r.bottom - u, r.width - 4 * u, u, c);
    box(r.left, r.top + 2 * u, u, r.height - 4 * u, c);
    box(r.right - u, r.top + 2 * u, u, r.height - 4 * u, c);
    for (final x in [r.left + u, r.right - 2 * u]) {
      for (final y in [r.top + u, r.bottom - 2 * u]) {
        box(x, y, u, u, c);
      }
    }
  }

  @override
  PixelBorder copyWith({BorderSide? side}) =>
      PixelBorder(side: side ?? this.side, bevel: bevel);
  @override
  ShapeBorder scale(double t) => PixelBorder(side: side.scale(t), bevel: bevel);

  @override
  bool operator ==(Object other) =>
      other is PixelBorder && other.side == side && other.bevel == bevel;
  @override
  int get hashCode => Object.hash(side, bevel);
}

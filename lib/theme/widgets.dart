// Öğrenci No: 202313171033
// Oyunsu tekrar kullanılır bileşenler: gradient halkalı avatar, gradient
// başlıklı panel, basıldığında küçülen gradient butonlar, gradient AppBar ve
// sahne hissi veren zemin.
import '../audio/game_audio.dart';
import 'package:flutter/material.dart'
    hide Text, Icon, CircularProgressIndicator;
import 'package:flutter/services.dart';
import 'package:confetti/confetti.dart';
import '../pixel/pixel.dart';
import '../pixel/ui.dart';
import 'app_theme.dart';

/// Oyunsu dokunsal/işitsel geri bildirim. `soundEnabled` (Ayarlar'daki
/// anahtarla senkron tutulur — bkz. main.dart) kapalıyken tamamen sessiz.
/// Şu an sistemin kendi tık sesini kullanıyor (ekstra ses dosyası/paket
/// gerektirmez); ileride assets/sfx altına gerçek efekt dosyaları eklenirse
/// buradaki SystemSound çağrıları onlarla değiştirilebilir.
class GameFeedback {
  GameFeedback._();

  /// Küçük dokunuşlar — buton/kart tıklamaları.
  static void tap() {
    HapticFeedback.lightImpact();
    GameAudio.play(Sfx.dokun);
  }

  /// Olumlu küçük onaylar — kadroya alma, kaydetme, seçim.
  static void success() {
    HapticFeedback.mediumImpact();
    GameAudio.play(Sfx.onay);
  }

  /// Engellenen/geçersiz aksiyon — hafif "hayır" hissi.
  static void blocked() {
    HapticFeedback.selectionClick();
    GameAudio.play(Sfx.red);
  }

  /// Büyük kutlama anları — başarım, ödül, konfeti. [big] ise çift darbe.
  static void celebrate({bool big = false}) {
    HapticFeedback.heavyImpact();
    if (big) {
      Future.delayed(
          const Duration(milliseconds: 140), HapticFeedback.mediumImpact);
    }
    GameAudio.play(Sfx.kutla);
  }
}

/// Değer değişince eski→yeni arası sayan animasyonlu sayı.
class AnimatedCount extends StatelessWidget {
  final int value;
  final TextStyle? style;
  final String Function(int)? formatter;
  final Duration duration;
  const AnimatedCount(this.value,
      {super.key,
      this.style,
      this.formatter,
      this.duration = const Duration(milliseconds: 650)});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text(
        (formatter ?? (n) => '$n')(v.round()),
        style: style,
      ),
    );
  }
}

/// Ekranın üstünden konfeti patlatır (büyük kutlama anları). Kendini temizler.
void playConfetti(BuildContext context, {bool big = false}) {
  GameFeedback.celebrate(big: big);
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _ConfettiBurst(big: big, onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class _ConfettiBurst extends StatefulWidget {
  final bool big;
  final VoidCallback onDone;
  const _ConfettiBurst({required this.big, required this.onDone});
  @override
  State<_ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<_ConfettiBurst> {
  late final ConfettiController _c;
  bool _removed = false;

  @override
  void initState() {
    super.initState();
    _c = ConfettiController(
        duration: Duration(milliseconds: widget.big ? 2400 : 1500));
    // İlk frame'den sonra patlat (widget mount olduktan sonra)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _c.play();
    });
    Future.delayed(Duration(milliseconds: widget.big ? 3200 : 2400), () {
      if (!_removed) {
        _removed = true;
        widget.onDone();
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _c,
            blastDirectionality: BlastDirectionality.explosive,
            numberOfParticles: widget.big ? 30 : 18,
            maxBlastForce: widget.big ? 26 : 18,
            minBlastForce: 7,
            gravity: 0.25,
            emissionFrequency: 0.05,
            colors: const [
              AppColors.primary,
              AppColors.secondary,
              AppColors.gold,
              AppColors.bordo,
              Color(0xFFFFFFFF),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dokununca hafifçe küçülen sarmalayıcı (oyunsu dokunma geri bildirimi).
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const PressableScale(
      {super.key, required this.child, this.onTap, this.scale = 0.93});

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _down = false;
  void _set(bool v) {
    if (widget.onTap == null) return;
    if (v && !_down) GameFeedback.tap();
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        // Oyunsu, "sıkıştır-bırak" tepkisi — genç kitleye hitap eden abartılı,
        // tatmin edici bir dokunuş hissi.
        scale: _down ? widget.scale : 1.0,
        duration: Duration(milliseconds: _down ? 80 : 220),
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// İçeriği aşağıdan yukarı kayarak + belirerek getiren giriş animasyonu.
class FadeInUp extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final double offset;
  const FadeInUp(
      {super.key,
      required this.child,
      this.duration = const Duration(milliseconds: 450),
      this.offset = 24});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
            offset: Offset(0, (1 - t) * offset), child: child),
      ),
      child: child,
    );
  }
}

/// Bütün eski ekranların arkasındaki piksel gece şehri.
class GameBackground extends StatelessWidget {
  final Widget child;
  const GameBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) => PixelBackdrop(child: child);
}

/// Animasyonlu oyun çubuğu: doluluk gradient'li, 0'dan hedefe yumuşakça dolar.
/// CustomPaint tabanlı — AlertDialog gibi intrinsic-genişlik hesaplayan
/// yerlerde de güvenli (FractionallySizedBox oralarda NaN üretip çökiyordu).
class GameBar extends StatelessWidget {
  final double value; // 0..1
  final Color color;
  final double height;
  const GameBar(
      {super.key, required this.value, required this.color, this.height = 9});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (_, t, __) => CustomPaint(
        size: Size(double.infinity, height),
        painter: _GameBarPainter(t, color),
      ),
    );
  }
}

class _GameBarPainter extends CustomPainter {
  final double t;
  final Color color;
  _GameBarPainter(this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final u = PixelSettings.unit;
    final h = size.height;
    final p = Paint()..isAntiAlias = false;
    canvas.drawRect(Offset.zero & size, p..color = Px.ink);
    final full = size.width - 2 * u;
    final w = (full * t / u).round() * u;
    canvas.drawRect(
        Rect.fromLTWH(u, u, full, h - 2 * u), p..color = AppColors.surfaceHigh);
    if (w <= 0) return;
    canvas.drawRect(Rect.fromLTWH(u, u, w, h - 2 * u), p..color = color);
    canvas.drawRect(
        Rect.fromLTWH(u, u, w, u), p..color = Colors.white.withAlpha(150));
  }

  @override
  bool shouldRepaint(covariant _GameBarPainter old) =>
      old.t != t || old.color != color;
}

/// Gradient zeminli AppBar (bordo → mor). Oyunsu başlık çubuğu.
class GradientAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget title;
  final List<Widget>? actions;
  final Widget? leading;
  final PreferredSizeWidget? bottom;
  final Gradient? gradient;
  const GradientAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.bottom,
    this.gradient,
  });

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: gradient ?? AppColors.headerGradient,
        border: const Border(
            bottom: BorderSide(color: AppColors.secondary, width: 3)),
      ),
      child: AppBar(
        backgroundColor: Colors.transparent,
        title: title,
        actions: actions,
        leading: leading,
        bottom: bottom,
      ),
    );
  }
}

/// Eski ekranların ana butonu; [PixelButton] olarak çizilir.
class GameButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool fullWidth;
  const GameButton({
    super.key,
    required this.label,
    this.icon,
    required this.onTap,
    this.fullWidth = true,
  });

  @override
  Widget build(BuildContext context) =>
      PixelButton(label: label, icon: icon, onTap: onTap, expand: fullWidth);
}

/// Kare piksel portre + düz çerçeve. [imagePath] karakter kimliğidir; [mood]
/// verilirse yüz ifadesi değişir. Tanınmayan kimlikte baş harf gösterilir.
class CharacterAvatar extends StatelessWidget {
  final String? imagePath;
  final String? initial;
  final IconData fallbackIcon;
  final Color? tint;
  final double size;
  final double ringWidth;
  final Gradient? ringGradient;
  final Mood mood;

  const CharacterAvatar({
    super.key,
    this.imagePath,
    this.initial,
    this.fallbackIcon = Icons.person,
    this.tint,
    this.size = 64,
    this.ringWidth = 3,
    this.ringGradient,
    this.mood = Mood.normal,
  });

  @override
  Widget build(BuildContext context) {
    final ring = ringGradient ?? AppColors.headerGradient;
    final id = portraitId(imagePath);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(gradient: ring),
      padding: EdgeInsets.all(ringWidth),
      child: ColoredBox(
        color: AppColors.surfaceHigh,
        child: ColoredBox(
          color: tint ?? Colors.transparent,
          child: id == null
              ? _fallback()
              : PixelPortrait(id: id, size: size - 2 * ringWidth, mood: mood),
        ),
      ),
    );
  }

  Widget _fallback() {
    if (initial != null && initial!.isNotEmpty) {
      return Center(
        child: Text(
          initial!.substring(0, 1).toUpperCase(),
          style: TextStyle(
            fontSize: size * 0.4,
            fontWeight: FontWeight.w900,
            color: Colors.white70,
          ),
        ),
      );
    }
    return Center(
        child: Icon(fallbackIcon, size: size * 0.5, color: Colors.white70));
  }
}

/// Koleksiyon kartı (photocard) rozeti — nadirliğe göre renklenir.
/// Legendary'de gerçek bir holografik ışık kayması animasyonu oynatır.
class RarityBadge extends StatefulWidget {
  final String rarity; // common / rare / epic / legendary
  final double fontSize;
  const RarityBadge({super.key, required this.rarity, this.fontSize = 11});

  @override
  State<RarityBadge> createState() => _RarityBadgeState();
}

class _RarityBadgeState extends State<RarityBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLegendary = widget.rarity == 'legendary';
    final grad = AppTheme.rarityGradient(widget.rarity);
    final solid = AppTheme.rarityColor(widget.rarity);
    final label = AppTheme.rarityLabel(widget.rarity);

    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        gradient: grad,
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: Colors.white.withAlpha(120), width: 1),
        boxShadow: [
          BoxShadow(color: solid.withAlpha(140), blurRadius: 0),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isLegendary ? Icons.auto_awesome : Icons.star_rounded,
              size: widget.fontSize + 3, color: Colors.black87),
          const SizedBox(width: 3),
          Text(label,
              style: TextStyle(
                  fontSize: widget.fontSize,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.3,
                  color: Colors.black87)),
        ],
      ),
    );

    if (!isLegendary) return chip;

    // Legendary: gökkuşağı degradesi kendi üstünde kayar — "holo kart" hissi.
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final x = -1.0 + 2.0 * _c.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment(x - 0.6, -0.3),
            end: Alignment(x + 0.6, 0.3),
            colors: [
              Colors.white.withAlpha(0),
              Colors.white.withAlpha(160),
              Colors.white.withAlpha(0),
            ],
          ).createShader(rect),
          child: child,
        );
      },
      child: chip,
    );
  }
}

class GamePanel extends StatelessWidget {
  final String title;
  final IconData? headerIcon;
  final Gradient? headerGradient;
  final Widget child;
  final EdgeInsets bodyPadding;

  const GamePanel({
    super.key,
    required this.title,
    required this.child,
    this.headerIcon,
    this.headerGradient,
    this.bodyPadding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface.withAlpha(240),
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: AppColors.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(150),
            blurRadius: 0,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
                gradient: headerGradient ?? AppColors.headerGradient),
            child: Row(
              children: [
                if (headerIcon != null) ...[
                  Icon(headerIcon, color: Colors.white, size: 19),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2)),
                ),
              ],
            ),
          ),
          Padding(padding: bodyPadding, child: child),
        ],
      ),
    );
  }
}

/// "Chunky" buton — gradient vurgu + basınca küçülür. (Geriye uyum için korunur.)
class ChunkyButton extends StatelessWidget {
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  final Color accent;
  final IconData? icon;

  const ChunkyButton({
    super.key,
    required this.label,
    this.subtitle,
    required this.onTap,
    this.accent = AppColors.primary,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return Opacity(
      opacity: disabled ? 0.5 : 1,
      child: PressableScale(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh.withAlpha(200),
            borderRadius: BorderRadius.circular(AppColors.radius),
            border: Border.all(color: accent.withAlpha(180), width: 2),
            boxShadow: [
              BoxShadow(
                  color: accent.withAlpha(60),
                  blurRadius: 0,
                  offset: const Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: AppColors.buttonGradient,
                    borderRadius: BorderRadius.circular(AppColors.radius),
                    boxShadow: [
                      BoxShadow(color: accent.withAlpha(90), blurRadius: 0),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!,
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary)),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: accent, size: 26),
            ],
          ),
        ),
      ),
    );
  }
}

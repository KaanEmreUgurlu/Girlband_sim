// Öğrenci No: 202313171033
// Oyunsu tekrar kullanılır bileşenler: gradient halkalı avatar, gradient
// başlıklı panel, basıldığında küçülen gradient butonlar, gradient AppBar ve
// sahne hissi veren zemin.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'app_theme.dart';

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
      {super.key, required this.child, this.onTap, this.scale = 0.95});

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _down = false;
  void _set(bool v) {
    if (widget.onTap == null) return;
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
        scale: _down ? widget.scale : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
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

/// Sahne hissi veren gradient zemin + köşelerde yumuşak ışık halkaları.
class GameBackground extends StatelessWidget {
  final Widget child;
  const GameBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.bgGradient)),
        Positioned(
            top: -70, left: -50, child: _glow(AppColors.primary.withAlpha(40))),
        Positioned(
            bottom: -90,
            right: -60,
            child: _glow(AppColors.secondary.withAlpha(36))),
        Positioned.fill(child: child),
      ],
    );
  }

  Widget _glow(Color c) => Container(
        width: 220,
        height: 220,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [c, c.withAlpha(0)]),
        ),
      );
}

/// Gradient zeminli AppBar (bordo → mor). Oyunsu başlık çubuğu.
class GradientAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget title;
  final List<Widget>? actions;
  final Widget? leading;
  final PreferredSizeWidget? bottom;
  final Gradient gradient;
  const GradientAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.bottom,
    this.gradient = AppColors.headerGradient,
  });

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        boxShadow: [
          BoxShadow(
              color: AppColors.bordo.withAlpha(70),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: title,
        actions: actions,
        leading: leading,
        bottom: bottom,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
    );
  }
}

/// Birincil oyun butonu — gradient dolgu + glow + basınca küçülür.
class GameButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Gradient gradient;
  final bool fullWidth;
  const GameButton({
    super.key,
    required this.label,
    this.icon,
    required this.onTap,
    this.gradient = AppColors.buttonGradient,
    this.fullWidth = true,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return Opacity(
      opacity: disabled ? 0.5 : 1,
      child: PressableScale(
        onTap: onTap,
        child: Container(
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: disabled
                ? null
                : [
                    BoxShadow(
                        color: AppColors.primary.withAlpha(110),
                        blurRadius: 14,
                        offset: const Offset(0, 6)),
                  ],
          ),
          child: Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, color: Colors.white, size: 20),
                const SizedBox(width: 10),
              ],
              Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.3)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Daire karakter avatarı — gradient halka + yumuşak glow.
/// [imagePath] verilirse resim gösterilir; yoksa baş harf/ikon yedeği.
class CharacterAvatar extends StatelessWidget {
  final String? imagePath;
  final String? initial;
  final IconData fallbackIcon;
  final Color tint;
  final double size;
  final double ringWidth;
  final Gradient? ringGradient;

  const CharacterAvatar({
    super.key,
    this.imagePath,
    this.initial,
    this.fallbackIcon = Icons.person,
    this.tint = AppColors.surfaceHigh,
    this.size = 64,
    this.ringWidth = 3,
    this.ringGradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: ringGradient ?? AppColors.headerGradient,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(55),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: EdgeInsets.all(ringWidth),
      child: Container(
        decoration: BoxDecoration(shape: BoxShape.circle, color: tint),
        child: ClipOval(child: _inner()),
      ),
    );
  }

  Widget _inner() {
    final path = imagePath;
    if (path != null && path.isNotEmpty) {
      final img = path.startsWith('assets/')
          ? Image.asset(path, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fallback())
          : Image.file(File(path), fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fallback());
      return SizedBox.expand(child: img);
    }
    return _fallback();
  }

  Widget _fallback() {
    if (initial != null && initial!.isNotEmpty) {
      return Center(
        child: Text(
          initial!.substring(0, 1).toUpperCase(),
          style: TextStyle(
            fontSize: size * 0.4,
            fontWeight: FontWeight.w900,
            color: AppColors.primary,
          ),
        ),
      );
    }
    return Center(
        child: Icon(fallbackIcon, size: size * 0.5, color: AppColors.primary));
  }
}

/// Gradient başlıklı panel (popup/kart) — glow + üst sheen.
class GamePanel extends StatelessWidget {
  final String title;
  final IconData? headerIcon;
  final Gradient headerGradient;
  final Widget child;
  final EdgeInsets bodyPadding;

  const GamePanel({
    super.key,
    required this.title,
    required this.child,
    this.headerIcon,
    this.headerGradient = AppColors.headerGradient,
    this.bodyPadding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(45),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Gradient başlık
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(gradient: headerGradient),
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
                          fontWeight: FontWeight.w900,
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
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accent.withAlpha(120), width: 1.5),
            boxShadow: [
              BoxShadow(
                  color: accent.withAlpha(55),
                  blurRadius: 10,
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
                    borderRadius: BorderRadius.circular(11),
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
                            fontWeight: FontWeight.w900,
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
              Icon(Icons.chevron_right, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

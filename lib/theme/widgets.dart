// Öğrenci No: 202313171033
// Casual stil tekrar kullanılır bileşenler: karakter avatarı (resim-hazır),
// gradient başlıklı panel, "chunky" buton.
import 'dart:io';
import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Daire karakter avatarı — kalın lacivert çerçeve + tonlu zemin.
/// [imagePath] verilirse resim gösterilir (assets/... ya da dosya yolu),
/// yoksa baş harf/ikon yedeği. Karaktere görsel eklendiğinde otomatik çalışır.
class CharacterAvatar extends StatelessWidget {
  final String? imagePath;
  final String? initial;
  final IconData fallbackIcon;
  final Color tint;
  final double size;
  final double ringWidth;

  const CharacterAvatar({
    super.key,
    this.imagePath,
    this.initial,
    this.fallbackIcon = Icons.person,
    this.tint = AppColors.surfaceHigh,
    this.size = 64,
    this.ringWidth = 3.5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tint,
        border: Border.all(color: AppColors.ink, width: ringWidth),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withAlpha(30),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(child: _inner()),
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
      return SizedBox(width: size, height: size, child: img);
    }
    return _fallback();
  }

  Widget _fallback() {
    if (initial != null && initial!.isNotEmpty) {
      return Center(
        child: Text(
          initial!.substring(0, 1).toUpperCase(),
          style: TextStyle(
            fontSize: size * 0.42,
            fontWeight: FontWeight.w900,
            color: AppColors.ink,
          ),
        ),
      );
    }
    return Center(
        child: Icon(fallbackIcon, size: size * 0.5, color: AppColors.ink));
  }
}

/// Gradient başlıklı beyaz panel (popup/kart). Ekran görüntüsündeki stil.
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
        border: Border.all(color: AppColors.ink, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withAlpha(45),
            blurRadius: 12,
            offset: const Offset(0, 6),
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(gradient: headerGradient),
            child: Row(
              children: [
                Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900)),
                ),
                if (headerIcon != null)
                  Icon(headerIcon, color: Colors.white, size: 20),
              ],
            ),
          ),
          Padding(padding: bodyPadding, child: child),
        ],
      ),
    );
  }
}

/// "Chunky" buton — beyaz, yuvarlak, alt kenarda renkli vurgu, kalın metin.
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
    this.accent = AppColors.accentBlue,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return Opacity(
      opacity: disabled ? 0.5 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.ink, width: 2),
            boxShadow: [
              // Alt kenar "lip" efekti
              BoxShadow(color: accent, blurRadius: 0, offset: const Offset(0, 3)),
            ],
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: accent, size: 20),
                const SizedBox(width: 10),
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
            ],
          ),
        ),
      ),
    );
  }
}

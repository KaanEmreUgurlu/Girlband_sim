// Öğrenci No: 202313171033
// Casual/cartoon mobil oyun stili: açık zemin, beyaz yuvarlak kartlar,
// kalın lacivert çerçeveler, gradient başlıklar, "chunky" butonlar.
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();
  // Zemin & yüzeyler
  static const background = Color(0xFFF1EAFB); // yumuşak lila
  static const surface = Color(0xFFFFFFFF); // beyaz kart
  static const surfaceHigh = Color(0xFFEDE6FA); // ikincil açık yüzey
  static const border = Color(0xFFE2D8F4); // ince kart kenarı
  static const ink = Color(0xFF241B45); // kalın çerçeve & koyu metin (lacivert)
  // Vurgular
  static const primary = Color(0xFF7C5CFC); // mor (başlık gradyan başı)
  static const secondary = Color(0xFFFF4F9A); // pembe (gradyan sonu / vurgu)
  static const accentBlue = Color(0xFF3D6EF5); // buton alt kenarı
  static const accentCyan = Color(0xFF22C3D6);
  // Metin
  static const textPrimary = Color(0xFF241B45);
  static const textSecondary = Color(0xFF7A7191);
  // Rarity
  static const rarityCommon = Color(0xFF9AA3AF);
  static const rarityRare = Color(0xFF35A7E0);
  static const rarityEpic = Color(0xFF9B5CFF);
  static const rarityLegendary = Color(0xFFF7A823);
  // Durum
  static const success = Color(0xFF38B36B);
  static const danger = Color(0xFFEF5350);
  static const warning = Color(0xFFF59E0B);

  // Başlık gradyanı (mor → pembe)
  static const headerGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
      ),
      cardColor: AppColors.surface,
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 2,
        shadowColor: AppColors.ink.withAlpha(28),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border, width: 1.5),
        ),
      ),
      textTheme: base.textTheme.copyWith(
        displayLarge: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: AppColors.textPrimary, letterSpacing: 1),
        displayMedium: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
        headlineMedium: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        headlineSmall: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        titleMedium: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        bodyLarge: const TextStyle(fontSize: 16, color: AppColors.textPrimary, height: 1.5, fontWeight: FontWeight.w600),
        bodyMedium: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4, fontWeight: FontWeight.w500),
        labelLarge: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 0.3),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          elevation: 2,
          shadowColor: AppColors.primary.withAlpha(80),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.ink, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.border, width: 1.5),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1.5),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: AppColors.primary),
      tabBarTheme: const TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        indicatorColor: Colors.white,
      ),
    );
  }

  static Color rarityColor(String name) {
    switch (name) {
      case 'rare': return AppColors.rarityRare;
      case 'epic': return AppColors.rarityEpic;
      case 'legendary': return AppColors.rarityLegendary;
      default: return AppColors.rarityCommon;
    }
  }
}

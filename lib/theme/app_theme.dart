import 'package:flutter/material.dart';

import '../pixel/pixel.dart';
import '../pixel/ui.dart' show PixelBorder;

/// Tek görünüm: neon pembe/mor/mavi pop gecesi. Yumuşak gradyan, bulanık gölge
/// ve büyük yuvarlak köşe yok (bkz. docs/superpowers/specs).
class AppColors {
  AppColors._();

  /// Köşe yarıçapı: piksel görünümü için neredeyse köşeli.
  static const radius = 2.0;

  static const background = Color(0xFF1C1048);
  static const surface = Color(0xFF2C1560);
  static const surfaceHigh = Color(0xFF3D2080);
  static const surfaceGlass = surface;
  static const border = Color(0xFF7A48B8);
  static const borderStrong = secondary;
  static const ink = Color(0xFFFFFFFF);
  static const inkAlways = Color(0xFF2A0F3E);

  static const bordo = Color(0xFFA81C74);
  static const primary = Color(0xFFB45CF0);
  static const secondary = Color(0xFFFF4FA8);
  static const accentBlue = Color(0xFF4FA2F8);
  static const accentCyan = Color(0xFF6CF0E0);
  static const gold = Color(0xFFFFD04C);

  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFFE2C8F8);
  static const textTertiary = Color(0xFFB89CDC);
  static const action = Color(0xFFFFB0D8);

  static const rarityCommon = Color(0xFFB0B4DC);
  static const rarityRare = Color(0xFF4FC4FF);
  static const rarityEpic = Color(0xFFC878FF);
  static const rarityLegendary = Color(0xFFFFD04C);
  static const success = Color(0xFF3CDC9C);
  static const danger = Color(0xFFFF6480);
  static const warning = Color(0xFFFFD04C);

  /// Düz renk bant (Gradient bekleyen bileşenler için).
  static LinearGradient flat(Color c) => LinearGradient(colors: [c, c]);

  static const holoGradient = LinearGradient(
    colors: [
      Color(0xFFFF9EE0), Color(0xFFFF9EE0), //
      Color(0xFFFFD34D), Color(0xFFFFD34D),
      Color(0xFF9EF0FF), Color(0xFF9EF0FF),
      Color(0xFFC158FF), Color(0xFFC158FF),
    ],
    stops: [0, .25, .25, .5, .5, .75, .75, 1],
  );
  static const headerGradient =
      LinearGradient(colors: [Color(0xFF8A1C78), Color(0xFF8A1C78)]);
  static const buttonGradient =
      LinearGradient(colors: [Color(0xFFE83A94), Color(0xFFE83A94)]);
  static const goldGradient = LinearGradient(colors: [gold, gold]);

  static const onBgStrong = Colors.white;
  static const onBgSoft = textSecondary;
  static const onBgAccent = gold;
}

class AppTheme {
  AppTheme._();

  static ThemeData light(double unit) {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
      ),
      cardColor: AppColors.surface,
      cardTheme: CardThemeData(
        color: AppColors.surface.withAlpha(225),
        elevation: 0,
        shape: const PixelBorder(
          side: BorderSide(color: AppColors.border, width: 1.5),
        ),
      ),
      // Yuvarlak, oyunsu, samimi bir tip ölçeği — genç/fandom kitlesine hitap eder.
      textTheme: base.textTheme
          .apply(
              fontFamily: 'Baloo2',
              bodyColor: AppColors.textPrimary,
              displayColor: AppColors.textPrimary)
          .copyWith(
            displayLarge: const TextStyle(
                fontFamily: 'Baloo2',
                fontSize: 38,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: 1.2),
            displayMedium: const TextStyle(
                fontFamily: 'Baloo2',
                fontSize: 27,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary),
            headlineMedium: const TextStyle(
                fontFamily: 'Baloo2',
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary),
            headlineSmall: const TextStyle(
                fontFamily: 'Baloo2',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary),
            titleMedium: const TextStyle(
                fontFamily: 'Baloo2',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary),
            bodyLarge: const TextStyle(
                fontFamily: 'Baloo2',
                fontSize: 16,
                color: AppColors.textPrimary,
                height: 1.45,
                fontWeight: FontWeight.w500),
            bodyMedium: const TextStyle(
                fontFamily: 'Baloo2',
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.4,
                fontWeight: FontWeight.w400),
            labelLarge: const TextStyle(
                fontFamily: 'Baloo2',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3),
          ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: const PixelBorder(
              bevel: true, side: BorderSide(color: AppColors.inkAlways)),
          textStyle: const TextStyle(
              fontFamily: 'Baloo2', fontSize: 15, fontWeight: FontWeight.w700),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.action,
          backgroundColor: AppColors.surfaceHigh.withAlpha(150),
          side: const BorderSide(color: AppColors.action, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: const PixelBorder(),
          textStyle: const TextStyle(
              fontFamily: 'Baloo2', fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.action,
          textStyle: const TextStyle(
              fontFamily: 'Baloo2', fontWeight: FontWeight.w600),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
            fontFamily: 'Baloo2',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 0.3),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.inkAlways,
        contentTextStyle: TextStyle(
            fontFamily: 'Baloo2',
            color: Colors.white,
            fontWeight: FontWeight.w500),
        behavior: SnackBarBehavior.floating,
        shape: PixelBorder(),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        titleTextStyle: TextStyle(
            fontFamily: 'Baloo2',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.ink),
        contentTextStyle: TextStyle(
            fontFamily: 'Baloo2',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.ink,
            height: 1.4),
        shape: PixelBorder(
          side: BorderSide(color: AppColors.secondary, width: 2),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: PixelBorder(side: BorderSide(color: AppColors.secondary)),
      ),
      actionIconTheme: ActionIconThemeData(
          backButtonIconBuilder: (_) =>
              const PixelIcon(PixelGlyph.back, color: Colors.white)),
      dividerTheme:
          const DividerThemeData(color: AppColors.border, thickness: 1.5),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: AppColors.primary),
      tabBarTheme: TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withAlpha(160),
        indicatorColor: AppColors.gold,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: const TextStyle(
            fontFamily: 'Baloo2', fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: const TextStyle(
            fontFamily: 'Baloo2', fontWeight: FontWeight.w500, fontSize: 13),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.surfaceHigh,
        selectedColor: AppColors.primary.withAlpha(50),
        side: const BorderSide(color: AppColors.border),
        labelStyle: const TextStyle(
            fontFamily: 'Baloo2',
            fontWeight: FontWeight.w600,
            color: AppColors.ink),
        shape: const PixelBorder(),
      ),
    );
  }

  static Color rarityColor(String name) {
    switch (name) {
      case 'rare':
        return AppColors.rarityRare;
      case 'epic':
        return AppColors.rarityEpic;
      case 'legendary':
        return AppColors.rarityLegendary;
      default:
        return AppColors.rarityCommon;
    }
  }

  /// Photocard hissi veren nadirlik halkası/kenarlığı. Legendary'de gerçek
  /// bir holografik (gökkuşağı) ışık kayması, diğerlerinde nadirlik rengiyle
  /// uyumlu iki tonlu bir gradyan döner.
  static Gradient rarityGradient(String name) {
    switch (name) {
      case 'legendary':
        return AppColors.holoGradient;
      case 'epic':
        return const LinearGradient(
          colors: [AppColors.rarityEpic, AppColors.rarityEpic],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'rare':
        return const LinearGradient(
          colors: [AppColors.rarityRare, AppColors.rarityRare],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      default:
        return const LinearGradient(
          colors: [AppColors.rarityCommon, AppColors.rarityCommon],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }

  static String rarityLabel(String name) {
    switch (name) {
      case 'rare':
        return 'RARE';
      case 'epic':
        return 'EPIC';
      case 'legendary':
        return 'LEGENDARY';
      default:
        return 'COMMON';
    }
  }
}

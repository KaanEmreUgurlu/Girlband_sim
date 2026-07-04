// Öğrenci No: 202313171033
// Girlband oyun teması: bordo + mor + altın tonları, gradient başlıklar,
// derinlik/gölge, oyunsu "chunky" butonlar. Açık kartlar (okunur) + zengin
// vurgular (premium oyun hissi).
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();

  /// Koyu tema aktif mi? Ayarlar'dan değişir (darkThemeProvider ile senkron).
  /// TAM koyu tema: zemin + kartlar + dialog/sheet yüzeyleri + metinler.
  /// MaterialApp key'i tema değişince ağacı yeniden kurar → getterlar tazelenir.
  static bool dark = false;

  // ── Zemin & yüzeyler (temaya göre) ──
  static Color get background =>
      dark ? const Color(0xFF1D0E23) : const Color(0xFFF1E3F0);
  static Color get surface =>
      dark ? const Color(0xFF2D1733) : const Color(0xFFFFFFFF); // kart
  static Color get surfaceHigh =>
      dark ? const Color(0xFF3E2246) : const Color(0xFFF4E7F0);
  static Color get border =>
      dark ? const Color(0xFF503058) : const Color(0xFFEAD3E2);
  // ink = yüzey üstü ana metin/çerçeve rengi (koyuda açığa döner)
  static Color get ink =>
      dark ? const Color(0xFFF4EAF6) : const Color(0xFF2E1226);
  /// HER ZAMAN koyu mürekkep — altın zemin gibi açık vurgular üstündeki
  /// metinler için (tab hapı, Hafta butonu). Temayla DEĞİŞMEZ.
  static const inkAlways = Color(0xFF2E1226);

  // ── Marka vurguları (bordo + mor + altın) — iki temada aynı ──
  static const bordo = Color(0xFF7C1F46); // derin şarap bordosu
  static const primary = Color(0xFF7E2A9C); // zengin orkide-mor
  static const secondary = Color(0xFFE5447F); // gül-magenta vurgu
  static const accentBlue = Color(0xFF6D5BD0); // serin mor-mavi vurgu
  static const accentCyan = Color(0xFF21B5C4);
  static const gold = Color(0xFFF2B544); // altın (premium/legendary)

  // ── Metin (temaya göre) — koyuda BELİRGİN açık ──
  static Color get textPrimary =>
      dark ? const Color(0xFFF8F1FA) : const Color(0xFF2E1226);
  static Color get textSecondary =>
      dark ? const Color(0xFFD6C2DF) : const Color(0xFF8A6E81);

  /// Buton/link metin rengi — koyuda parlak orkide (koyu mor okunmuyor).
  static Color get action =>
      dark ? const Color(0xFFE0A9EF) : primary;

  // ── Rarity ──
  static const rarityCommon = Color(0xFF9AA3AF);
  static const rarityRare = Color(0xFF3DA5E0);
  static const rarityEpic = Color(0xFFA24CE0);
  static const rarityLegendary = Color(0xFFF2B544);

  // ── Durum ──
  static const success = Color(0xFF2FA86A);
  static const danger = Color(0xFFE5484D);
  static const warning = Color(0xFFF2B544);

  // ── Gradyanlar ──
  // Başlık/appbar gradyanı: bordo → mor → orkide (koyuda derin kadife tonlar)
  static const _headerGradientLight = LinearGradient(
    colors: [Color(0xFF6E1838), Color(0xFF8C2470), primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const _headerGradientDark = LinearGradient(
    colors: [Color(0xFF43102A), Color(0xFF521743), Color(0xFF48155C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static LinearGradient get headerGradient =>
      dark ? _headerGradientDark : _headerGradientLight;
  // Birincil buton gradyanı: mor → magenta
  static const buttonGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  // Altın gradyanı (ödül/legendary)
  static const goldGradient = LinearGradient(
    colors: [Color(0xFFF7C95A), Color(0xFFE39B22)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  // Zemin gradyanı — AÇIK mor-blush sahne (beyaz kartlar üstte "yüzer")
  static const _bgGradientLight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFF7EAF5), // açık blush-lavanta
      Color(0xFFF1E3F0), // belirgin mor-lavanta zemin
      Color(0xFFEAD9EC), // hafif daha mor
      Color(0xFFF4E7F0), // yumuşak açık mor
    ],
    stops: [0.0, 0.4, 0.7, 1.0],
  );
  // KOYU tema zemini — gece sahnesi: koyu bordo → şarap moru → zifiri
  static const _bgGradientDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF23040F), // koyu bordo-siyah
      Color(0xFF41103F), // şarap moru
      Color(0xFF2A0A33), // koyu mor
      Color(0xFF10020F), // zifiri
    ],
    stops: [0.0, 0.42, 0.72, 1.0],
  );
  static LinearGradient get bgGradient =>
      dark ? _bgGradientDark : _bgGradientLight;

  // ── Zemin ÜSTÜNDEKİ gevşek metinler (kart dışı) — temaya göre değişir ──
  static Color get onBgStrong => dark ? Colors.white : textPrimary;
  static Color get onBgSoft => dark ? const Color(0xFFDCC9E4) : textSecondary;
  static Color get onBgAccent => dark ? gold : bordo;
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      // Şeffaf: gerçek zemin MaterialApp.builder'daki GameBackground gradyanı
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
      ),
      cardColor: AppColors.surface,
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 3,
        shadowColor: AppColors.primary.withAlpha(40),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.border, width: 1.5),
        ),
      ),
      textTheme: GoogleFonts.baloo2TextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.baloo2(fontSize: 38, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: 1.2),
        displayMedium: GoogleFonts.baloo2(fontSize: 27, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        headlineMedium: GoogleFonts.baloo2(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        headlineSmall: GoogleFonts.baloo2(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        titleMedium: GoogleFonts.baloo2(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        bodyLarge: GoogleFonts.baloo2(fontSize: 16, color: AppColors.textPrimary, height: 1.45, fontWeight: FontWeight.w500),
        bodyMedium: GoogleFonts.baloo2(fontSize: 14, color: AppColors.textSecondary, height: 1.4, fontWeight: FontWeight.w400),
        labelLarge: GoogleFonts.baloo2(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.3),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.baloo2(fontSize: 15, fontWeight: FontWeight.w600),
          elevation: 3,
          shadowColor: AppColors.primary.withAlpha(110),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.action,
          backgroundColor: AppColors.surface,
          side: BorderSide(color: AppColors.action, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.baloo2(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.action,
          textStyle: GoogleFonts.baloo2(fontWeight: FontWeight.w600),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.baloo2(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 0.3),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.inkAlways,
        contentTextStyle: GoogleFonts.baloo2(color: Colors.white, fontWeight: FontWeight.w500),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        elevation: 12,
        shadowColor: AppColors.bordo.withAlpha(80),
        titleTextStyle: GoogleFonts.baloo2(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink),
        contentTextStyle: GoogleFonts.baloo2(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.ink, height: 1.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: AppColors.border, width: 1.5),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme:
          DividerThemeData(color: AppColors.border, thickness: 1.5),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: AppColors.primary),
      tabBarTheme: TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withAlpha(150),
        indicatorColor: AppColors.gold,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: GoogleFonts.baloo2(fontWeight: FontWeight.w700, fontSize: 12),
        unselectedLabelStyle: GoogleFonts.baloo2(fontWeight: FontWeight.w500, fontSize: 12),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.surfaceHigh,
        selectedColor: AppColors.primary.withAlpha(40),
        side: BorderSide(color: AppColors.border),
        labelStyle: GoogleFonts.baloo2(fontWeight: FontWeight.w600, color: AppColors.ink),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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

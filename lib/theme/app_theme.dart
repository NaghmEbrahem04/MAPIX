import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// ✨ MAPIX WORLD-CLASS DESIGN SYSTEM 3.0
/// Inspired by premium logistics & delivery apps
/// Ultra-modern • Luxurious • Sophisticated • Minimal
/// ═══════════════════════════════════════════════════════════════════════════

class AppTheme {
  AppTheme._();
  
  // ═══════════════════════════════════════════════════════════════════════════
  // 🔤 FONT FAMILIES
  // ═══════════════════════════════════════════════════════════════════════════
  
  static const String fontFamily = 'Rubik';  // Hebrew-friendly font
  static const String fontFamilyMono = 'monospace';
  
  // ═══════════════════════════════════════════════════════════════════════════
  // 🎨 SIGNATURE COLOR PALETTE - Ocean Teal & Golden Amber
  // ═══════════════════════════════════════════════════════════════════════════
  
  // Primary - Deep Ocean Teal
  static const Color primary = Color(0xFF0A4D4D);
  static const Color primaryLight = Color(0xFF127575);
  static const Color primaryDark = Color(0xFF053333);
  static const Color primarySoft = Color(0xFFE6F4F4);
  static const Color primaryMuted = Color(0xFF73A8A8);
  
  // Accent - Luxury Gold
  static const Color accent = Color(0xFFD4A853);
  static const Color accentLight = Color(0xFFE8C77B);
  static const Color accentSoft = Color(0xFFFDF6E8);
  static const Color accentDark = Color(0xFFB8923E);
  
  // Secondary - Vibrant Mint
  static const Color secondary = Color(0xFF18B5A4);
  static const Color secondaryLight = Color(0xFF4DD9CA);
  static const Color secondarySoft = Color(0xFFE3F8F6);
  static const Color secondaryDark = Color(0xFF0E9285);
  
  // Backgrounds - Premium White & Cream
  static const Color background = Color(0xFFF9FAFA);
  static const Color backgroundWarm = Color(0xFFFFFEFC);
  static const Color backgroundGreen = Color(0xFFF2F8F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFF3F5F5);
  static const Color surfaceDim = Color(0xFFE9ECEC);
  
  // Borders - Ultra Subtle
  static const Color border = Color(0xFFE2E8E8);
  static const Color borderLight = Color(0xFFF0F4F4);
  static const Color borderDark = Color(0xFFC8D4D4);
  
  // Text - Rich Hierarchy
  static const Color textPrimary = Color(0xFF0D2222);
  static const Color textSecondary = Color(0xFF3A5555);
  static const Color textTertiary = Color(0xFF6B8888);
  static const Color textMuted = Color(0xFF9EB5B5);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnAccent = Color(0xFF1A1A1A);
  
  // Status Colors - Refined & Clear
  static const Color success = Color(0xFF18B5A4);
  static const Color successSoft = Color(0xFFE3F8F6);
  static const Color successDark = Color(0xFF0E9285);
  
  static const Color warning = Color(0xFFE5A83B);
  static const Color warningSoft = Color(0xFFFDF6E8);
  static const Color warningDark = Color(0xFFCC8F28);
  
  static const Color error = Color(0xFFE15A5A);
  static const Color errorSoft = Color(0xFFFDF0F0);
  static const Color errorDark = Color(0xFFCC4040);
  
  static const Color info = Color(0xFF4A8FD4);
  static const Color infoSoft = Color(0xFFEBF4FC);
  static const Color infoDark = Color(0xFF3577BC);
  
  // Special Status (Like Reference Image)
  static const Color online = Color(0xFF18B5A4);
  static const Color offline = Color(0xFF6B8888);
  static const Color pending = Color(0xFFE5A83B);
  static const Color assigned = Color(0xFF4A8FD4);
  static const Color pickup = Color(0xFF0A4D4D);
  
  // Glass Effect Colors
  static const Color glassWhite = Color(0xDDFFFFFF);
  static const Color glassDark = Color(0x22000000);
  
  // ═══════════════════════════════════════════════════════════════════════════
  // 🌈 SIGNATURE GRADIENTS
  // ═══════════════════════════════════════════════════════════════════════════
  
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF0A4D4D), Color(0xFF127575)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFD4A853), Color(0xFFE8C77B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF053333), Color(0xFF0A4D4D), Color(0xFF18B5A4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.5, 1.0],
  );
  
  static const LinearGradient oceanGradient = LinearGradient(
    colors: [Color(0xFF0A4D4D), Color(0xFF18B5A4)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  
  static const LinearGradient sunriseGradient = LinearGradient(
    colors: [Color(0xFFE5A83B), Color(0xFFE15A5A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient mintGradient = LinearGradient(
    colors: [Color(0xFF18B5A4), Color(0xFF4DD9CA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient softGradient = LinearGradient(
    colors: [Color(0xFFF9FAFA), Color(0xFFF2F8F7)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  
  static const LinearGradient glassGradient = LinearGradient(
    colors: [Color(0x90FFFFFF), Color(0x50FFFFFF)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  
  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF021515), Color(0xFF053333)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  
  static const LinearGradient shimmerGradient = LinearGradient(
    colors: [Color(0xFFE2E8E8), Color(0xFFF3F5F5), Color(0xFFE2E8E8)],
    stops: [0.0, 0.5, 1.0],
    begin: Alignment(-1.0, 0.0),
    end: Alignment(1.0, 0.0),
  );
  
  static const LinearGradient surfaceGradient = LinearGradient(
    colors: [Color(0xFFF9FAFA), Color(0xFFE6F4F4)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  
  static const LinearGradient secondaryGradient = LinearGradient(
    colors: [Color(0xFF18B5A4), Color(0xFF4DD9CA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  // ═══════════════════════════════════════════════════════════════════════════
  // ✨ PREMIUM SHADOWS
  // ═══════════════════════════════════════════════════════════════════════════
  
  static List<BoxShadow> get shadowXS => [
    BoxShadow(
      color: const Color(0xFF0A4D4D).withOpacity(0.03),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];
  
  static List<BoxShadow> get shadowSM => [
    BoxShadow(
      color: const Color(0xFF0A4D4D).withOpacity(0.05),
      blurRadius: 12,
      offset: const Offset(0, 3),
    ),
    BoxShadow(
      color: const Color(0xFF0A4D4D).withOpacity(0.02),
      blurRadius: 3,
      offset: const Offset(0, 1),
    ),
  ];
  
  static List<BoxShadow> get shadowMD => [
    BoxShadow(
      color: const Color(0xFF0A4D4D).withOpacity(0.07),
      blurRadius: 20,
      offset: const Offset(0, 6),
    ),
    BoxShadow(
      color: const Color(0xFF0A4D4D).withOpacity(0.03),
      blurRadius: 5,
      offset: const Offset(0, 2),
    ),
  ];
  
  static List<BoxShadow> get shadowLG => [
    BoxShadow(
      color: const Color(0xFF0A4D4D).withOpacity(0.10),
      blurRadius: 36,
      offset: const Offset(0, 12),
    ),
    BoxShadow(
      color: const Color(0xFF0A4D4D).withOpacity(0.04),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];
  
  static List<BoxShadow> get shadowXL => [
    BoxShadow(
      color: const Color(0xFF0A4D4D).withOpacity(0.12),
      blurRadius: 50,
      offset: const Offset(0, 20),
    ),
    BoxShadow(
      color: const Color(0xFF0A4D4D).withOpacity(0.05),
      blurRadius: 14,
      offset: const Offset(0, 6),
    ),
  ];
  
  static List<BoxShadow> get shadowFloat => [
    BoxShadow(
      color: const Color(0xFF0A4D4D).withOpacity(0.15),
      blurRadius: 60,
      offset: const Offset(0, 25),
    ),
    BoxShadow(
      color: const Color(0xFF0A4D4D).withOpacity(0.08),
      blurRadius: 20,
      offset: const Offset(0, 10),
    ),
  ];
  
  static List<BoxShadow> get shadowPrimary => [
    BoxShadow(
      color: primary.withOpacity(0.30),
      blurRadius: 28,
      offset: const Offset(0, 12),
    ),
  ];
  
  static List<BoxShadow> get shadowAccent => [
    BoxShadow(
      color: accent.withOpacity(0.35),
      blurRadius: 28,
      offset: const Offset(0, 12),
    ),
  ];
  
  static List<BoxShadow> get shadowMint => [
    BoxShadow(
      color: secondary.withOpacity(0.28),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];
  
  static List<BoxShadow> coloredShadow(Color color) => [
    BoxShadow(
      color: color.withOpacity(0.22),
      blurRadius: 18,
      offset: const Offset(0, 7),
    ),
  ];
  
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: const Color(0xFF0A4D4D).withOpacity(0.04),
      blurRadius: 14,
      offset: const Offset(0, 5),
    ),
  ];
  
  static List<BoxShadow> get cardHoverShadow => [
    BoxShadow(
      color: const Color(0xFF0A4D4D).withOpacity(0.10),
      blurRadius: 28,
      offset: const Offset(0, 10),
    ),
  ];
  
  // Glow effects
  static List<BoxShadow> glowEffect(Color color, {double intensity = 0.4}) => [
    BoxShadow(
      color: color.withOpacity(intensity),
      blurRadius: 30,
      spreadRadius: 2,
    ),
  ];
  
  // ═══════════════════════════════════════════════════════════════════════════
  // 📐 BORDER RADIUS
  // ═══════════════════════════════════════════════════════════════════════════
  
  static const double radiusXS = 6.0;
  static const double radiusSM = 10.0;
  static const double radiusMD = 14.0;
  static const double radiusLG = 20.0;
  static const double radiusXL = 28.0;
  static const double radiusXXL = 36.0;
  static const double radiusRound = 50.0;
  static const double radiusFull = 999.0;
  
  // ═══════════════════════════════════════════════════════════════════════════
  // 📏 SPACING SYSTEM
  // ═══════════════════════════════════════════════════════════════════════════
  
  static const double space2 = 2.0;
  static const double space4 = 4.0;
  static const double space6 = 6.0;
  static const double space8 = 8.0;
  static const double space10 = 10.0;
  static const double space12 = 12.0;
  static const double space14 = 14.0;
  static const double space16 = 16.0;
  static const double space18 = 18.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space28 = 28.0;
  static const double space32 = 32.0;
  static const double space40 = 40.0;
  static const double space48 = 48.0;
  static const double space56 = 56.0;
  static const double space64 = 64.0;
  static const double space80 = 80.0;
  
  // ═══════════════════════════════════════════════════════════════════════════
  // 🔤 PREMIUM TYPOGRAPHY - Plus Jakarta Sans
  // ═══════════════════════════════════════════════════════════════════════════
  
  static TextStyle get displayHero => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 52,
    fontWeight: FontWeight.w800,
    height: 1.08,
    letterSpacing: -2.0,
    color: textPrimary,
  );
  
  static TextStyle get displayLarge => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 40,
    fontWeight: FontWeight.w700,
    height: 1.12,
    letterSpacing: -1.2,
    color: textPrimary,
  );
  
  static TextStyle get displayMedium => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.18,
    letterSpacing: -0.8,
    color: textPrimary,
  );
  
  static TextStyle get displaySmall => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    height: 1.22,
    letterSpacing: -0.5,
    color: textPrimary,
  );
  
  static TextStyle get headlineLarge => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 1.28,
    letterSpacing: -0.3,
    color: textPrimary,
  );
  
  static TextStyle get headlineMedium => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.32,
    letterSpacing: -0.2,
    color: textPrimary,
  );
  
  static TextStyle get headlineSmall => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.38,
    color: textPrimary,
  );
  
  static TextStyle get bodyLarge => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w400,
    height: 1.55,
    color: textPrimary,
  );
  
  static TextStyle get bodyMedium => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.50,
    color: textSecondary,
  );
  
  static TextStyle get bodySmall => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: textTertiary,
  );
  
  static TextStyle get labelLarge => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: 0.1,
    color: textPrimary,
  );
  
  static TextStyle get labelMedium => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.38,
    letterSpacing: 0.1,
    color: textSecondary,
  );
  
  static TextStyle get labelSmall => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.32,
    letterSpacing: 0.3,
    color: textTertiary,
  );
  
  static TextStyle get caption => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.35,
    letterSpacing: 0.2,
    color: textTertiary,
  );
  
  static TextStyle get badge => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 1.0,
    color: textOnPrimary,
  );
  
  static TextStyle get mono => const TextStyle(
    fontFamily: fontFamilyMono,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.45,
    letterSpacing: 0.5,
    color: textPrimary,
  );
  
  // ═══════════════════════════════════════════════════════════════════════════
  // 🎛️ LIGHT THEME
  // ═══════════════════════════════════════════════════════════════════════════
  
  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: background,
    primaryColor: primary,
    colorScheme: const ColorScheme.light(
      primary: primary,
      secondary: secondary,
      tertiary: accent,
      surface: surface,
      error: error,
      onPrimary: textOnPrimary,
      onSecondary: textOnPrimary,
      onSurface: textPrimary,
      onError: textOnPrimary,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
      ),
      titleTextStyle: headlineMedium,
      iconTheme: const IconThemeData(color: textPrimary),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: textOnPrimary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusFull),
        ),
        textStyle: labelLarge.copyWith(color: textOnPrimary),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusFull),
        ),
        side: const BorderSide(color: border, width: 1.5),
        textStyle: labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        textStyle: labelLarge.copyWith(color: primary),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceElevated,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMD),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMD),
        borderSide: const BorderSide(color: border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMD),
        borderSide: const BorderSide(color: primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMD),
        borderSide: const BorderSide(color: error, width: 1),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      hintStyle: bodyMedium.copyWith(color: textTertiary),
      labelStyle: bodyMedium,
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusLG),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: surface,
      selectedItemColor: primary,
      unselectedItemColor: textTertiary,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: textPrimary,
      contentTextStyle: bodyMedium.copyWith(color: textOnPrimary),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusMD),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: const DividerThemeData(
      color: border,
      thickness: 1,
      space: space16,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surfaceElevated,
      selectedColor: primarySoft,
      disabledColor: border,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      labelStyle: labelMedium,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusFull),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: primary,
      foregroundColor: textOnPrimary,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusLG),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusXL),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXL)),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: primary,
      linearTrackColor: border,
      circularTrackColor: border,
    ),
  );
  
  // ═══════════════════════════════════════════════════════════════════════════
  // 🌙 DARK THEME
  // ═══════════════════════════════════════════════════════════════════════════
  
  static const Color darkBackground = Color(0xFF080F0F);
  static const Color darkSurface = Color(0xFF101919);
  static const Color darkSurfaceElevated = Color(0xFF182222);
  static const Color darkBorder = Color(0xFF253333);
  static const Color darkTextPrimary = Color(0xFFF2F6F6);
  static const Color darkTextSecondary = Color(0xFFA5B8B8);
  static const Color darkTextTertiary = Color(0xFF5A7070);
  
  static ThemeData get darkTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: darkBackground,
    primaryColor: secondaryLight,
    colorScheme: const ColorScheme.dark(
      primary: secondaryLight,
      secondary: accentLight,
      tertiary: accent,
      surface: darkSurface,
      error: error,
      onPrimary: textPrimary,
      onSecondary: textPrimary,
      onSurface: darkTextPrimary,
      onError: textOnPrimary,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
      ),
      titleTextStyle: headlineMedium.copyWith(color: darkTextPrimary),
      iconTheme: const IconThemeData(color: darkTextPrimary),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: secondaryLight,
        foregroundColor: textPrimary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusFull),
        ),
        textStyle: labelLarge.copyWith(color: textPrimary),
      ),
    ),
    cardTheme: CardThemeData(
      color: darkSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusLG),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: darkSurfaceElevated,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMD),
        borderSide: const BorderSide(color: darkBorder, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMD),
        borderSide: const BorderSide(color: darkBorder, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMD),
        borderSide: const BorderSide(color: secondaryLight, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      hintStyle: bodyMedium.copyWith(color: darkTextTertiary),
      labelStyle: bodyMedium.copyWith(color: darkTextSecondary),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: darkSurface,
      selectedItemColor: secondaryLight,
      unselectedItemColor: darkTextTertiary,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: darkSurface,
      contentTextStyle: bodyMedium.copyWith(color: darkTextPrimary),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusMD),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: darkSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusXL),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: darkSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXL)),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: secondaryLight,
      linearTrackColor: darkBorder,
      circularTrackColor: darkBorder,
    ),
  );

  // ═══════════════════════════════════════════════════════════════════════════
  // 🔄 BACKWARD COMPATIBILITY ALIASES
  // ═══════════════════════════════════════════════════════════════════════════

  static const Color light = background;
  static const Color lightCard = surface;
  static const Color lightElevated = surfaceElevated;
  static const Color lightDivider = border;
  static const Color dark = primary;
  static const Color darkCard = primaryLight;
  static const Color textDark = textPrimary;
  static const Color textMedium = textSecondary;
  static const Color textLight = textTertiary;
  static const Color textOnDark = textOnPrimary;
  static const Color primarySoft2 = secondarySoft;
  static const Color neonGreen = success;
  static const Color gold = Color(0xFFD4A853);
  static const Color silver = Color(0xFF6B8888);
  static const Color bronze = Color(0xFFB8923E);
  static const Color info2 = info;
  static const Color coral = Color(0xFFE07A5F);
  static const Color coralSoft = Color(0xFFFDF0ED);
  static const Color amber = Color(0xFFE5A83B);
  static const Color amberSoft = Color(0xFFFDF6E8);
  static const Color teal = Color(0xFF18B5A4);
  static const Color tealSoft = Color(0xFFE3F8F6);
  static const Color violet = Color(0xFF7B68EE);
  static const Color violetSoft = Color(0xFFF0EDFE);
  static const Color rose = Color(0xFFE07A8E);
  static const Color roseSoft = Color(0xFFFDF0F2);
  static const Color white = Color(0xFFFFFFFF);
  
  static const LinearGradient sunsetGradient = heroGradient;
  static const LinearGradient cosmicGradient = heroGradient;
  static const LinearGradient auroraGradient = heroGradient;
  static const LinearGradient neonGradient = primaryGradient;
  static const LinearGradient subtleGradient = softGradient;
  static const LinearGradient coralGradient = heroGradient;
  static const LinearGradient tealGradient = primaryGradient;
  static const LinearGradient violetGradient = heroGradient;
  // Removed duplicate: shadowGreen is defined below as a BoxShadow list
  
  static List<BoxShadow> get softShadow => shadowSM;
  static List<BoxShadow> get mediumShadow => shadowMD;
  static List<BoxShadow> get strongShadow => shadowLG;
  static List<BoxShadow> get glowShadow => shadowAccent;
  static List<BoxShadow> get shadowCoral => shadowSM;
  static List<BoxShadow> get shadowTeal => shadowSM;
  static List<BoxShadow> get shadowGreen => shadowPrimary;
  
  static const double spaceXS = space4;
  static const double spaceSM = space8;
  static const double spaceMD = space16;
  static const double spaceLG = space24;
  static const double spaceXL = space32;
  static const double spaceXXL = space48;
  static const double spaceHuge = space64;
  
  static TextStyle get titleLarge => headlineSmall;
  static TextStyle get titleMedium => labelLarge;
}

// ═══════════════════════════════════════════════════════════════════════════
// 🔧 CONTEXT EXTENSIONS
// ═══════════════════════════════════════════════════════════════════════════

extension ContextExtensions on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  MediaQueryData get mediaQuery => MediaQuery.of(this);
  Size get screenSize => MediaQuery.of(this).size;
  double get screenWidth => MediaQuery.of(this).size.width;
  double get screenHeight => MediaQuery.of(this).size.height;
  EdgeInsets get padding => MediaQuery.of(this).padding;
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}

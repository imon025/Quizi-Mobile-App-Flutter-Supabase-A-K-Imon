import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // CORE BRAND COLORS
  static const Color primary = Color(0xFF1D4ED8); // Blueprint Primary
  static const Color primarySoft = Color(0xFF3B82F6);
  static const Color secondary = Color(0xFF0EA5E9); // Blueprint Highlight
  static const Color accent = Color(0xFF22D3EE);

  // LIGHT THEME — QUIZI
  static const Color lightScaffoldBg = Color(0xFFF8FAFC);
  static const Color lightPageBg = Color(0xFFFFFFFF);
  static const Color lightDashboardSection = Color(0xFFF1F5F9);
  static const Color lightExamRoomBg = Color(0xFFFFFFFF);
  static const Color lightDivider = Color(0xFFE2E8F0);
  
  static const Color lightCardBorder = Color(0xFFCBD5E1); // Slightly darker for better definition
  static const Color lightCardTitle = Color(0xFF000000); // Pure Black
  static const Color lightCardSubtitle = Color(0xFF0F172A);
  static const Color lightCardBody = Color(0xFF1E293B);
  static const Color lightCardMeta = Color(0xFF475569);
  static const Color lightCardBadge = Color(0xFFDBEAFE);
  
  static const Color lightTextPrimary = Color(0xFF020617);
  static const Color lightSectionTitle = Color(0xFF0F172A);
  static const Color lightTextMuted = Color(0xFF64748B);
  static const Color lightTextDisabled = Color(0xFF94A3B8);

  // DARK THEME — QUIZI
  static const Color darkScaffoldBg = Color(0xFF020617);
  static const Color darkPageBg = Color(0xFF020617);
  static const Color darkDashboardSection = Color(0xFF0F172A);
  static const Color darkExamRoomBg = Color(0xFF020617);
  static const Color darkDivider = Color(0xFF334155);

  static const Color darkCardBorder = Color(0xFF334155);
  static const Color darkCardTitle = Color(0xFFFFFFFF);
  static const Color darkCardSubtitle = Color(0xFFE2E8F0);
  static const Color darkCardBody = Color(0xFFCBD5E1);
  static const Color darkCardMeta = Color(0xFF94A3B8);

  static const Color darkCardBg = Color(0xFF0F172A);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkSectionTitle = Color(0xFFF8FAFC);
  static const Color darkTextMuted = Color(0xFF94A3B8);
  static const Color darkTextDisabled = Color(0xFF64748B);

  // CORE COLORS
  static const Color primaryDark = Color(0xFF3B82F6);
  static const Color success = Color(0xFF15803D);
  static const Color successDark = Color(0xFF22C55E);
  static const Color warning = Color(0xFFB45309);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerDark = Color(0xFFEF4444);
  static const Color secondaryDark = Color(0xFF1E293B);

  // PROCTORING ALERTS
  static const Color warningToast = Color(0xFFF59E0B);
  static const Color warningToastDark = Color(0xFFFBBF24);
  static const Color violationCount = Color(0xFFDC2626);
  static const Color violationCountDark = Color(0xFFEF4444);
  static const Color cameraActive = Color(0xFF16A34A);
  static const Color cameraActiveDark = Color(0xFF22C55E);
  static const Color autoSubmit = Color(0xFF7F1D1D);

  // COMPATIBILITY ALIASES
  static const Color error = danger;
  static const Color errorDark = dangerDark;
  static const Color darkAppBg = darkScaffoldBg;
  static const Color lightTextSecondary = lightTextMuted;
  static const Color darkTextSecondary = darkTextMuted;
  static const Color info = Color(0xFF3B82F6);

  static Color getSectionBg(BuildContext context) => 
      Theme.of(context).brightness == Brightness.light ? lightDashboardSection : darkDashboardSection;

  static Color getEditColor(BuildContext context) => 
      Theme.of(context).brightness == Brightness.light ? warning : warningDark;
  
  static Color getDeleteColor(BuildContext context) => 
      Theme.of(context).brightness == Brightness.light ? danger : dangerDark;

  static Color getPrimaryColor(BuildContext context) => 
      Theme.of(context).brightness == Brightness.light ? primary : primaryDark;

  static Color getSecondaryColor(BuildContext context) => 
      Theme.of(context).brightness == Brightness.light ? secondary : secondaryDark;
      
  static Color getSuccessColor(BuildContext context) => 
      Theme.of(context).brightness == Brightness.light ? success : successDark;

  static Color getWarningColor(BuildContext context) => 
      Theme.of(context).brightness == Brightness.light ? warning : warningDark;


  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    primaryColor: primary,
    scaffoldBackgroundColor: lightScaffoldBg,
    colorScheme: ColorScheme.light(
      primary: primary,
      secondary: secondary,
      surface: lightScaffoldBg,
      onPrimary: Colors.white,
      onSecondary: lightTextPrimary,
      onSurface: lightTextPrimary,
      error: danger,
    ),
    dividerTheme: const DividerThemeData(color: lightDivider, thickness: 1),
    textTheme: GoogleFonts.outfitTextTheme(
      const TextTheme(
        headlineLarge: TextStyle(color: lightTextPrimary, fontWeight: FontWeight.bold),
        headlineMedium: TextStyle(color: lightSectionTitle, fontWeight: FontWeight.bold),
        titleLarge: TextStyle(color: lightCardTitle, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: lightCardSubtitle, fontWeight: FontWeight.bold),
        bodyLarge: TextStyle(color: lightCardBody, fontWeight: FontWeight.w500),
        bodyMedium: TextStyle(color: lightCardMeta),
        bodySmall: TextStyle(color: lightTextMuted),
      ),
    ),
    cardTheme: CardThemeData(
      color: lightPageBg,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: lightCardBorder, width: 1),
      ),
      shadowColor: const Color(0x1F020617), // Approx rgba(2,6,23,0.12)
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: lightPageBg,
      foregroundColor: lightTextPrimary,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.outfit(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: lightTextPrimary,
      ),
      shape: const Border(bottom: BorderSide(color: lightDivider, width: 1)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        elevation: 0,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: lightPageBg,
      labelStyle: const TextStyle(color: lightTextMuted),
      hintStyle: const TextStyle(color: lightTextMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: lightTextDisabled),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: lightTextDisabled, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: danger),
      ),
    ),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    primaryColor: primaryDark,
    scaffoldBackgroundColor: darkScaffoldBg,
    colorScheme: ColorScheme.dark(
      primary: primaryDark,
      secondary: secondaryDark,
      surface: darkScaffoldBg,
      onPrimary: Colors.white,
      onSecondary: darkSectionTitle,
      onSurface: darkTextPrimary,
      error: dangerDark,
    ),
    dividerTheme: const DividerThemeData(color: darkDivider, thickness: 1),
    textTheme: GoogleFonts.outfitTextTheme(
      const TextTheme(
        headlineLarge: TextStyle(color: darkTextPrimary, fontWeight: FontWeight.bold),
        headlineMedium: TextStyle(color: darkSectionTitle, fontWeight: FontWeight.bold),
        titleLarge: TextStyle(color: darkCardTitle, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: darkCardSubtitle, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: darkCardBody),
        bodyMedium: TextStyle(color: darkCardMeta),
        bodySmall: TextStyle(color: darkTextMuted),
      ),
    ),
    cardTheme: CardThemeData(
      color: darkCardBg,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: darkCardBorder, width: 1),
      ),
      shadowColor: const Color(0x66000000),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: darkScaffoldBg,
      foregroundColor: darkTextPrimary,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.outfit(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: darkTextPrimary,
      ),
      shape: const Border(bottom: BorderSide(color: darkDivider, width: 1)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryDark,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        elevation: 0,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: darkScaffoldBg,
      labelStyle: const TextStyle(color: darkTextMuted),
      hintStyle: const TextStyle(color: darkTextMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: darkTextDisabled),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: darkTextDisabled, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryDark, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: dangerDark),
      ),
    ),
  );
}

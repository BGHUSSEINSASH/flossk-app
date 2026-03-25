import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // ── Brand ─────────────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryLight = Color(0xFF60A5FA);
  static const Color accent = Color(0xFF10B981);
  static const Color accentPurple = Color(0xFF7C3AED);
  static const Color accentOrange = Color(0xFFF59E0B);

  // ── Semantic ──────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF059669);
  static const Color successLight = Color(0xFF10B981);
  static const Color error = Color(0xFFDC2626);
  static const Color errorLight = Color(0xFFEF4444);
  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFF59E0B);
  static const Color info = Color(0xFF0284C7);

  // ── Background ────────────────────────────────────────────────────────────
  static const Color backgroundLight = Color(0xFFF0F4FF);
  static const Color backgroundDark = Color(0xFF08101F);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF111827);
  static const Color cardDark = Color(0xFF182030);

  // ── Text ──────────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textHint = Color(0xFF94A3B8);
  static const Color textWhite = Color(0xFFFFFFFF);

  // ── Category ─────────────────────────────────────────────────────────────
  static const Color catFood = Color(0xFFEF4444);
  static const Color catTransport = Color(0xFF8B5CF6);
  static const Color catHealth = Color(0xFF14B8A6);
  static const Color catShopping = Color(0xFFF97316);
  static const Color catEntertainment = Color(0xFFEC4899);
  static const Color catHousing = Color(0xFF6366F1);
  static const Color catEducation = Color(0xFF06B6D4);
  static const Color catOther = Color(0xFF78716C);

  // ── Gradients ─────────────────────────────────────────────────────────────
  static const List<Color> balanceGradient = [
    Color(0xFF1E3A8A),
    Color(0xFF2563EB)
  ];
  static const List<Color> incomeGradient = [
    Color(0xFF047857),
    Color(0xFF059669)
  ];
  static const List<Color> expenseGradient = [
    Color(0xFFB91C1C),
    Color(0xFFDC2626)
  ];
  static const List<Color> deductionGradient = [
    Color(0xFFB45309),
    Color(0xFFD97706)
  ];
  static const List<Color> savingsGradient = [
    Color(0xFF6D28D9),
    Color(0xFF7C3AED)
  ];
  static const List<Color> heroGradient = [
    Color(0xFF0F172A),
    Color(0xFF1E3A8A),
    Color(0xFF2563EB)
  ];
  static const List<Color> assistantGradient = [
    Color(0xFF4F46E5),
    Color(0xFF7C3AED)
  ];
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
        primary: AppColors.primary,
        secondary: AppColors.accent,
        error: AppColors.error,
        surface: AppColors.surfaceLight,
      ),
      scaffoldBackgroundColor: AppColors.backgroundLight,
      fontFamily: GoogleFonts.cairo().fontFamily,
      textTheme: _buildTextTheme(Brightness.light),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surfaceLight,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: true,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.cairo(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceLight,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFF),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        hintStyle: const TextStyle(color: AppColors.textHint),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textWhite,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle:
              GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textWhite,
        elevation: 4,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFFF1F5F9),
        selectedColor: AppColors.primary.withValues(alpha: 0.15),
        labelStyle:
            GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide.none,
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE2E8F0),
        thickness: 1,
        space: 1,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.dark,
        primary: AppColors.primaryLight,
        secondary: AppColors.accent,
        error: AppColors.errorLight,
        surface: AppColors.surfaceDark,
      ),
      scaffoldBackgroundColor: AppColors.backgroundDark,
      fontFamily: GoogleFonts.cairo().fontFamily,
      textTheme: _buildTextTheme(Brightness.dark),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surfaceDark,
        foregroundColor: AppColors.textWhite,
        elevation: 0,
        centerTitle: true,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.cairo(
          color: AppColors.textWhite,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardDark,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
              color: Colors.white.withValues(alpha: 0.1), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primaryLight, width: 2),
        ),
        labelStyle: const TextStyle(color: AppColors.textHint),
        hintStyle: TextStyle(color: AppColors.textHint.withValues(alpha: 0.7)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryLight,
          foregroundColor: AppColors.textWhite,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle:
              GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primaryLight,
        foregroundColor: AppColors.textWhite,
        elevation: 4,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.08),
        selectedColor: AppColors.primaryLight.withValues(alpha: 0.2),
        labelStyle: GoogleFonts.cairo(
            fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white70),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide.none,
      ),
      dividerTheme: DividerThemeData(
        color: Colors.white.withValues(alpha: 0.08),
        thickness: 1,
        space: 1,
      ),
    );
  }

  static TextTheme _buildTextTheme(Brightness brightness) {
    final base = brightness == Brightness.light
        ? AppColors.textPrimary
        : AppColors.textWhite;
    final sub = brightness == Brightness.light
        ? AppColors.textSecondary
        : Colors.white60;
    return TextTheme(
      displayLarge: GoogleFonts.cairo(
          fontSize: 40, fontWeight: FontWeight.w900, color: base),
      displayMedium: GoogleFonts.cairo(
          fontSize: 32, fontWeight: FontWeight.w800, color: base),
      displaySmall: GoogleFonts.cairo(
          fontSize: 26, fontWeight: FontWeight.w700, color: base),
      headlineLarge: GoogleFonts.cairo(
          fontSize: 22, fontWeight: FontWeight.w700, color: base),
      headlineMedium: GoogleFonts.cairo(
          fontSize: 18, fontWeight: FontWeight.w700, color: base),
      headlineSmall: GoogleFonts.cairo(
          fontSize: 16, fontWeight: FontWeight.w600, color: base),
      titleLarge: GoogleFonts.cairo(
          fontSize: 16, fontWeight: FontWeight.w700, color: base),
      titleMedium: GoogleFonts.cairo(
          fontSize: 14, fontWeight: FontWeight.w600, color: base),
      titleSmall: GoogleFonts.cairo(
          fontSize: 13, fontWeight: FontWeight.w600, color: sub),
      bodyLarge: GoogleFonts.cairo(
          fontSize: 15, fontWeight: FontWeight.w500, color: base),
      bodyMedium: GoogleFonts.cairo(
          fontSize: 14, fontWeight: FontWeight.w400, color: base),
      bodySmall: GoogleFonts.cairo(
          fontSize: 12, fontWeight: FontWeight.w400, color: sub),
      labelLarge: GoogleFonts.cairo(
          fontSize: 13, fontWeight: FontWeight.w600, color: base),
      labelMedium: GoogleFonts.cairo(
          fontSize: 12, fontWeight: FontWeight.w500, color: sub),
      labelSmall: GoogleFonts.cairo(
          fontSize: 11, fontWeight: FontWeight.w500, color: sub),
    );
  }

  /// Iraqi regional theme presets
  static Map<String, ThemePresetColors> get presets => {
        'default': const ThemePresetColors(
          primary: AppColors.primary,
          accent: AppColors.accent,
          heroGradient: AppColors.heroGradient,
        ),
        'kurdistan': const ThemePresetColors(
          primary: Color(0xFF16A34A), // Kurdistan green
          accent: Color(0xFFEAB308), // Kurdistan gold/yellow
          heroGradient: [
            Color(0xFF14532D),
            Color(0xFF16A34A),
            Color(0xFF22C55E)
          ],
        ),
        'basra': const ThemePresetColors(
          primary: Color(0xFF0D9488), // Teal (marshes)
          accent: Color(0xFFCA8A04), // Gold (palm dates)
          heroGradient: [
            Color(0xFF134E4A),
            Color(0xFF0D9488),
            Color(0xFF14B8A6)
          ],
        ),
        'baghdad': const ThemePresetColors(
          primary: Color(0xFF7C3AED), // Royal purple
          accent: Color(0xFFD97706), // Warm gold
          heroGradient: [
            Color(0xFF3B0764),
            Color(0xFF7C3AED),
            Color(0xFF8B5CF6)
          ],
        ),
        'najaf': const ThemePresetColors(
          primary: Color(0xFF15803D), // Sacred green
          accent: Color(0xFFF59E0B), // Gold dome
          heroGradient: [
            Color(0xFF14532D),
            Color(0xFF15803D),
            Color(0xFF22C55E)
          ],
        ),
        'mosul': const ThemePresetColors(
          primary: Color(0xFF9333EA), // Rich purple
          accent: Color(0xFF0891B2), // Tigris cyan
          heroGradient: [
            Color(0xFF581C87),
            Color(0xFF9333EA),
            Color(0xFFA855F7)
          ],
        ),
      };

  static ThemePresetColors getPreset(String id) {
    return presets[id] ?? presets['default']!;
  }
}

class ThemePresetColors {
  final Color primary;
  final Color accent;
  final List<Color> heroGradient;
  const ThemePresetColors({
    required this.primary,
    required this.accent,
    required this.heroGradient,
  });
}

import 'package:flutter/material.dart';

/// ─── App Color Palette ───────────────────────────────────────────────────────
/// Academic / credential dark-mode palette.
/// No gradient blues. Inspired by digital university vaults.
class AppColors {
  AppColors._();

  // Backgrounds
  static const Color background = Color(0xFF121212);     // Deep Midnight Charcoal
  static const Color surface = Color(0xFF1C1C1E);        // Elevated surface
  static const Color cardBg = Color(0xFF1E1E21);         // Card background
  static const Color cardBorder = Color(0xFF2E2E32);     // Sharp card border

  // Accents
  static const Color emerald = Color(0xFF00C853);        // Elegant Emerald Green
  static const Color gold = Color(0xFFD4AF37);           // Regal Deep Gold
  static const Color crimson = Color(0xFFCF4A40);        // Error / Invalid

  // Typography
  static const Color textPrimary = Color(0xFFF5F0E8);   // Rich Ivory
  static const Color textSecondary = Color(0xFF9E9E9E);  // Muted secondary text
  static const Color textMuted = Color(0xFF616161);      // Very muted / labels

  // Status
  static const Color validGreen = emerald;
  static const Color invalidRed = crimson;
}

/// ─── App Text Styles ─────────────────────────────────────────────────────────
class AppTextStyles {
  AppTextStyles._();

  static const TextStyle displayTitle = TextStyle(
    fontFamily: 'serif',
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: 0.5,
  );

  static const TextStyle cardTitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.gold,
    letterSpacing: 1.5,
  );

  static const TextStyle fieldLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
    letterSpacing: 1.2,
  );

  static const TextStyle fieldValue = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodyText = TextStyle(
    fontSize: 14,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  static const TextStyle buttonText = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.2,
    color: AppColors.background,
  );
}

/// ─── App Theme ───────────────────────────────────────────────────────────────
class AppTheme {
  AppTheme._();

  static ThemeData get dark => ThemeData.dark().copyWith(
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.dark(
          surface: AppColors.surface,
          primary: AppColors.emerald,
          secondary: AppColors.gold,
          error: AppColors.crimson,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.surface,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontFamily: 'serif',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            letterSpacing: 1.0,
          ),
          iconTheme: IconThemeData(color: AppColors.textSecondary),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: AppColors.surface,
          selectedItemColor: AppColors.gold,
          unselectedItemColor: AppColors.textMuted,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          selectedLabelStyle:
              TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          unselectedLabelStyle: TextStyle(fontSize: 11),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.cardBg,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide:
                const BorderSide(color: AppColors.cardBorder, width: 1),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide:
                const BorderSide(color: AppColors.cardBorder, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide:
                const BorderSide(color: AppColors.crimson, width: 1.5),
          ),
          labelStyle: AppTextStyles.fieldLabel,
          hintStyle:
              AppTextStyles.bodyText.copyWith(color: AppColors.textMuted),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.gold,
            foregroundColor: AppColors.background,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            elevation: 0,
            textStyle: AppTextStyles.buttonText,
          ),
        ),
        cardTheme: CardThemeData(
          color: AppColors.cardBg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
            side: const BorderSide(color: AppColors.cardBorder),
          ),
        ),
        dividerColor: AppColors.cardBorder,
        textTheme: ThemeData.dark().textTheme.apply(
              bodyColor: AppColors.textSecondary,
              displayColor: AppColors.textPrimary,
            ),
      );
}

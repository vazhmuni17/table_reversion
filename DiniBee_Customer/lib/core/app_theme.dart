import 'package:flutter/material.dart';

abstract final class AppColors {
  static const gold = Color(0xFFF5B800);
  static const goldDeep = Color(0xFFD69E00);
  static const amber = Color(0xFFFFC61A);
  static const success = Color(0xFF12B76A);
  static const danger = Color(0xFFD92D20);
  static const lightBackground = Color(0xFFFAFAF7);
  static const darkBackground = Color(0xFF090A0B);
  static const darkSurface = Color(0xFF121416);
  static const darkCard = Color(0xFF16181C);
  static const darkBorder = Color(0xFF292C2F);
  static const warmGrayBorder = Color(0xFFEAECF0);
}

abstract final class AppTheme {
  static ThemeData get light => _build(
        brightness: Brightness.light,
        background: AppColors.lightBackground,
        surface: Colors.white,
        text: const Color(0xFF171717),
        muted: const Color(0xFF6F7277),
        outline: const Color(0xFFE9E5DC),
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        background: AppColors.darkBackground,
        surface: AppColors.darkSurface,
        text: const Color(0xFFF5F4F0),
        muted: const Color(0xFFA5A7AB),
        outline: const Color(0xFF292C2F),
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color text,
    required Color muted,
    required Color outline,
  }) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: AppColors.gold,
      onPrimary: const Color(0xFF201700),
      secondary: AppColors.amber,
      onSecondary: const Color(0xFF201700),
      error: AppColors.danger,
      onError: Colors.white,
      surface: surface,
      onSurface: text,
      outline: outline,
      shadow: Colors.black.withValues(alpha: 0.12),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: 'BookEatSans',
      scaffoldBackgroundColor: background,
      canvasColor: surface,
      dividerColor: outline,
      visualDensity: VisualDensity.standard,
    );
    final themedText = base.textTheme.apply(
      fontFamily: 'BookEatSans',
      bodyColor: text,
      displayColor: text,
    );

    return base.copyWith(
      textTheme: themedText.copyWith(
        headlineLarge: themedText.headlineLarge!.copyWith(
          color: text,
          fontSize: 34,
          fontWeight: FontWeight.w800,
          height: 1.08,
          letterSpacing: -0.7,
        ),
        headlineMedium: themedText.headlineMedium!.copyWith(
          color: text,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          height: 1.12,
          letterSpacing: -0.4,
        ),
        titleLarge: themedText.titleLarge!.copyWith(
          color: text,
          fontSize: 21,
          fontWeight: FontWeight.w800,
        ),
        titleMedium: themedText.titleMedium!.copyWith(
          color: text,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: themedText.bodyLarge!.copyWith(
          color: text,
          fontSize: 16.5,
          height: 1.35,
        ),
        bodyMedium: themedText.bodyMedium!.copyWith(
          color: text,
          fontSize: 14.5,
          height: 1.35,
        ),
        bodySmall: themedText.bodySmall!.copyWith(
          color: muted,
          fontSize: 13.5,
          height: 1.35,
        ),
        labelLarge: themedText.labelLarge!.copyWith(
          color: const Color(0xFF201700),
          fontSize: 15.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.1,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: text,
          fontFamily: 'BookEatSans',
          fontSize: 19,
          fontWeight: FontWeight.w800,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: muted, fontSize: 14.5),
        labelStyle: TextStyle(color: muted, fontSize: 14.5),
        prefixIconColor: AppColors.goldDeep,
        suffixIconColor: muted,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: const Color(0xFF201700),
          minimumSize: const Size(64, 48),
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
          textStyle: const TextStyle(
            fontFamily: 'BookEatSans',
            fontWeight: FontWeight.w800,
            fontSize: 15.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          side: BorderSide(color: outline),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          minimumSize: const Size(44, 44),
          textStyle: const TextStyle(
            fontFamily: 'BookEatSans',
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: surface,
        selectedColor: AppColors.gold.withValues(alpha: 0.15),
        side: BorderSide(color: outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: TextStyle(
          color: text,
          fontFamily: 'BookEatSans',
          fontSize: 13.5,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: brightness == Brightness.dark
            ? const Color(0xFF242629)
            : const Color(0xFF262626),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontFamily: 'BookEatSans',
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

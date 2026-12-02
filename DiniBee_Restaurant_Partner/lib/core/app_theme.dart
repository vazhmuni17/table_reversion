import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFFFF3D00);
  static const primaryDark = Color(0xFFE93600);
  static const peach = Color(0xFFFFF1EA);
  static const peachSoft = Color(0xFFFFF8F4);
  static const canvas = Color(0xFFFFFEFD);
  static const surface = Colors.white;
  static const ink = Color(0xFF111522);
  static const body = Color(0xFF4E5566);
  static const muted = Color(0xFF838999);
  static const border = Color(0xFFE8EAF0);
  static const success = Color(0xFF23A33B);
  static const successSoft = Color(0xFFEAF7EB);
  static const warning = Color(0xFFFF8A00);
  static const warningSoft = Color(0xFFFFF2DD);
  static const danger = Color(0xFFFF3038);
  static const dangerSoft = Color(0xFFFFE7E8);
  static const info = Color(0xFF2864FF);
  static const infoSoft = Color(0xFFEAF0FF);
  static const purple = Color(0xFF8A43E6);
  static const purpleSoft = Color(0xFFF1E9FF);

  // Dark mode surfaces and outlines
  static const darkCanvas = Color(0xFF13151A);
  static const darkSurface = Color(0xFF1E2028);
  static const darkBorder = Color(0xFF2C2F38);
  static const darkText = Colors.white;
  static const darkBody = Color(0xFFB0B5C2);
  static const darkMuted = Color(0xFF888E9E);
}

abstract final class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
      primary: AppColors.primary,
      surface: AppColors.surface,
      error: AppColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'RestaurantSans',
      scaffoldBackgroundColor: AppColors.canvas,
      colorScheme: scheme,
      splashFactory: InkRipple.splashFactory,
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: AppColors.ink,
          fontSize: 32,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
        ),
        headlineMedium: TextStyle(
          color: AppColors.ink,
          fontSize: 25,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
        titleLarge: TextStyle(
          color: AppColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: AppColors.ink,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: AppColors.body,
          fontSize: 16.5,
          height: 1.35,
        ),
        bodyMedium: TextStyle(
          color: AppColors.body,
          fontSize: 14.5,
          height: 1.35,
        ),
        bodySmall: TextStyle(
          color: AppColors.muted,
          fontSize: 13.5,
          height: 1.35,
        ),
        labelLarge: TextStyle(
          color: AppColors.ink,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 18.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14.5),
        labelStyle: const TextStyle(color: AppColors.body, fontSize: 14.5),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
      primary: AppColors.primary,
      surface: AppColors.darkSurface,
      error: AppColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'RestaurantSans',
      scaffoldBackgroundColor: AppColors.darkCanvas,
      canvasColor: AppColors.darkSurface,
      cardColor: AppColors.darkSurface,
      colorScheme: scheme,
      splashFactory: InkRipple.splashFactory,
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: AppColors.darkText,
          fontSize: 32,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
        ),
        headlineMedium: TextStyle(
          color: AppColors.darkText,
          fontSize: 25,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
        titleLarge: TextStyle(
          color: AppColors.darkText,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: AppColors.darkText,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: Color(0xFFD0D3DC),
          fontSize: 16.5,
          height: 1.35,
        ),
        bodyMedium: TextStyle(
          color: AppColors.darkBody,
          fontSize: 14.5,
          height: 1.35,
        ),
        bodySmall: TextStyle(
          color: AppColors.darkMuted,
          fontSize: 13.5,
          height: 1.35,
        ),
        labelLarge: TextStyle(
          color: AppColors.darkText,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkSurface,
        foregroundColor: AppColors.darkText,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: AppColors.darkText,
          fontSize: 18.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        hintStyle: const TextStyle(color: AppColors.darkMuted, fontSize: 14.5),
        labelStyle: const TextStyle(color: AppColors.darkBody, fontSize: 14.5),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkBorder,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.darkSurface,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.darkSurface,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF262933),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

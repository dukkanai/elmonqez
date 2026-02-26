import 'package:flutter/material.dart';

import 'elmonqez_tokens.dart';

class AppTheme {
  static ThemeData light() {
    const tokens = ElmonqezTokens.light;
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme(
        brightness: Brightness.light,
        primary: tokens.primary,
        onPrimary: Colors.white,
        secondary: tokens.gradientEnd,
        onSecondary: Colors.white,
        error: const Color(0xFFDC2626),
        onError: Colors.white,
        surface: tokens.surface,
        onSurface: tokens.text,
      ),
      scaffoldBackgroundColor: tokens.bg,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: tokens.surface.withValues(alpha: 0.92),
        foregroundColor: tokens.text,
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.radiusLg),
          side: BorderSide(color: tokens.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radiusMd),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.primaryStrong,
          side: BorderSide(color: tokens.primaryStrong.withValues(alpha: 0.45)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radiusMd),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.primaryStrong,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radiusMd),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: tokens.navHeight,
        backgroundColor: tokens.surface.withValues(alpha: 0.94),
        indicatorColor: tokens.primarySoft,
        elevation: 0,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: Colors.white);
          }
          return IconThemeData(color: tokens.primaryStrong);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(fontSize: 12, fontWeight: FontWeight.w700);
          }
          return TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: tokens.muted,
          );
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: tokens.primaryStrong,
        linearTrackColor: tokens.surface3,
      ),
      fontFamily: 'Cairo',
      extensions: const <ThemeExtension<dynamic>>[tokens],
    );
  }

  static ThemeData dark() {
    const tokens = ElmonqezTokens.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme(
        brightness: Brightness.dark,
        primary: tokens.primary,
        onPrimary: Colors.white,
        secondary: tokens.gradientEnd,
        onSecondary: Colors.white,
        error: const Color(0xFFF87171),
        onError: Colors.black,
        surface: tokens.surface,
        onSurface: tokens.text,
      ),
      scaffoldBackgroundColor: tokens.bg,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: tokens.surface.withValues(alpha: 0.94),
        foregroundColor: tokens.text,
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.radiusLg),
          side: BorderSide(color: tokens.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radiusMd),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.primaryStrong,
          side: BorderSide(color: tokens.primaryStrong.withValues(alpha: 0.55)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radiusMd),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.primaryStrong,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radiusMd),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: tokens.navHeight,
        backgroundColor: tokens.surface.withValues(alpha: 0.96),
        indicatorColor: tokens.primarySoft,
        elevation: 0,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: Colors.white);
          }
          return IconThemeData(color: tokens.primaryStrong);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(fontSize: 12, fontWeight: FontWeight.w700);
          }
          return TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: tokens.muted,
          );
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: tokens.primaryStrong,
        linearTrackColor: tokens.surface3,
      ),
      fontFamily: 'Cairo',
      extensions: const <ThemeExtension<dynamic>>[tokens],
    );
  }
}

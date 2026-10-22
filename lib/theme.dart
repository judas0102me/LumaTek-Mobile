import 'package:flutter/material.dart';

/// Colores de la marca, los mismos de la web (auth.css / app.css).
class LumaColors {
  LumaColors._();

  static const green = Color(0xFF176B37);
  static const greenDark = Color(0xFF12562C);
  static const greenSoft = Color(0xFFEDF8F0);
  static const ink = Color(0xFF17201B);
  static const muted = Color(0xFF647067);
  static const line = Color(0xFFDFE6E1);
  static const page = Color(0xFFF4F7F5);

  static const warning = Color(0xFFB7791F);
  static const warningBg = Color(0xFFFFF7DF);
  static const critical = Color(0xFFC53030);
  static const criticalBg = Color(0xFFFFF0F0);
  static const info = Color(0xFF1887C9);
  static const infoBg = Color(0xFFEFF7FF);
}

ThemeData buildTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;

  final scheme = ColorScheme.fromSeed(
    seedColor: LumaColors.green,
    brightness: brightness,
    primary: isDark ? const Color(0xFF6FCF97) : LumaColors.green,
    surface: isDark ? const Color(0xFF141A16) : Colors.white,
  );

  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: isDark ? const Color(0xFF2E3A33) : LumaColors.line),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: isDark ? const Color(0xFF0E1310) : LumaColors.page,
    appBarTheme: AppBarTheme(
      backgroundColor: isDark ? const Color(0xFF0E1310) : LumaColors.page,
      foregroundColor: isDark ? Colors.white : LumaColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: isDark ? Colors.white : LumaColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? const Color(0xFF243029) : LumaColors.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primary.withValues(alpha: 0.14),
      // Letra más chica para que "Invernaderos" quepa en una línea.
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

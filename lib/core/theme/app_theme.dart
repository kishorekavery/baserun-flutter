import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const Color navy = Color(0xFF101828);
  static const Color lime = Color(0xFFC6F36B);
  static const Color cyan = Color(0xFF58D6E8);
  static const Color background = Color(0xFFF7F8FA);
  static const Color muted = Color(0xFF667085);
  static const Color border = Color(0xFFE2E6EC);

  // Dark surfaces used by the map, run and profile screens.
  static const Color darkBackground = Color(0xFF0C131F);
  static const Color darkSurface = Color(0xFF101828);
  static const Color darkSurfaceAlt = Color(0xFF16253B);
  static const Color darkMuted = Color(0xFF8B9BB4);
  static const Color neonCyan = Color(0xFF00E5FF);
  static const Color neonLime = Color(0xFF76FF03);
  static const Color danger = Color(0xFFFF334B);
  static const Color gold = Color(0xFFFFD700);
  static const Color success = Color(0xFF16794B);
  static const Color onDark = Colors.white;
  static const Color onDarkSoft = Color(0xFFB8C2D1);

  /// `#RRGGBB` (uppercase, alpha dropped), the format the API expects.
  static String toHex(Color color) {
    final rgb = color.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  /// Parses `#RRGGBB` / `RRGGBB` / `#AARRGGBB`, falling back on bad input.
  static Color fromHex(String? hex, {Color fallback = neonCyan}) {
    if (hex == null) return fallback;
    var clean = hex.trim().replaceAll('#', '');
    if (clean.length == 6) clean = 'FF$clean';
    if (clean.length != 8) return fallback;
    final value = int.tryParse(clean, radix: 16);
    return value == null ? fallback : Color(value);
  }

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: lime,
      brightness: Brightness.light,
    ).copyWith(
      primary: navy,
      secondary: lime,
      surface: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: 'Roboto',
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: navy,
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        hintStyle: const TextStyle(color: Color(0xFF98A2B3)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: navy, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: navy.withValues(alpha: 0.35),
          minimumSize: const Size(double.infinity, 54),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }

  /// For form-heavy dark screens, so inputs, dialogs and segmented buttons
  /// pick up the dark palette without per-widget overrides.
  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: lime,
      brightness: Brightness.dark,
    ).copyWith(
      primary: lime,
      onPrimary: navy,
      secondary: neonCyan,
      secondaryContainer: lime,
      onSecondaryContainer: navy,
      surface: darkSurface,
      surfaceContainerHigh: darkSurface,
      onSurface: onDark,
      onSurfaceVariant: darkMuted,
      outline: darkSurfaceAlt,
      outlineVariant: darkSurfaceAlt,
      error: danger,
    );

    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: darkBackground,
      fontFamily: 'Roboto',
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBackground,
        surfaceTintColor: Colors.transparent,
        foregroundColor: onDark,
        elevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurfaceAlt,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        labelStyle: const TextStyle(color: onDarkSoft),
        hintStyle: const TextStyle(color: darkMuted),
        helperStyle: const TextStyle(color: darkMuted),
        errorMaxLines: 3,
        helperMaxLines: 2,
        border: outline(darkSurfaceAlt),
        enabledBorder: outline(darkSurfaceAlt),
        focusedBorder: outline(lime, 1.5),
        errorBorder: outline(danger),
        focusedErrorBorder: outline(danger, 1.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: lime,
          foregroundColor: navy,
          minimumSize: const Size(double.infinity, 54),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }
}

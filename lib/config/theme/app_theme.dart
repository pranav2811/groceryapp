import 'package:flutter/material.dart';

/// Colours that differ between the light and dark themes.
class _Palette {
  const _Palette({
    required this.brightness,
    required this.primary,
    required this.primaryLight,
    required this.primaryDark,
    required this.canvas,
    required this.scaffold,
    required this.card,
    required this.divider,
    required this.heading,
    required this.body,
    required this.icon,
    required this.onPrimary,
  });

  final Brightness brightness;
  final Color primary;
  final Color primaryLight;
  final Color primaryDark;
  final Color canvas;
  final Color scaffold;
  final Color card;
  final Color divider;
  final Color heading;
  final Color body;
  final Color icon;
  final Color onPrimary;

  static const light = _Palette(
    brightness: Brightness.light,
    primary: Color(0xFF23AA49),
    primaryLight: Color(0xFF23AA49),
    primaryDark: Colors.white,
    canvas: Color(0xFFF3F5F7),
    scaffold: Colors.white,
    card: Color(0xFFF3F5F7),
    divider: Color(0xFFF1F1F5),
    heading: Color(0xFF06161C),
    body: Color(0xFF6F7173),
    icon: Color(0xFF6F7173),
    onPrimary: Colors.white,
  );

  static const dark = _Palette(
    brightness: Brightness.dark,
    primary: Color(0xFF40DF9F),
    primaryLight: Color(0xFF0D1F29),
    primaryDark: Color(0xFF1A3848),
    canvas: Color(0xFF172C38),
    scaffold: Color(0xFF0D1F29),
    card: Color(0xFF1A3848),
    divider: Color(0xFF203744),
    heading: Colors.white,
    body: Color(0xFF9DB1BC),
    icon: Color(0xFF9DB1BC),
    onPrimary: Color(0xFF06161C),
  );
}

abstract final class AppTheme {
  static final light = _build(_Palette.light);
  static final dark = _build(_Palette.dark);

  static ThemeData _build(_Palette p) {
    final colors = ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: p.brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      surface: p.scaffold,
      onSurface: p.heading,
      onSurfaceVariant: p.body,
    );
    TextStyle heading(double size) => TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w600,
      color: p.heading,
    );
    TextStyle body(double size, [FontWeight? weight]) =>
        TextStyle(fontSize: size, fontWeight: weight, color: p.body);

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Poppins',
      brightness: p.brightness,
      colorScheme: colors,
      primaryColor: p.primary,
      primaryColorLight: p.primaryLight,
      primaryColorDark: p.primaryDark,
      canvasColor: p.canvas,
      cardColor: p.card,
      dividerColor: p.divider,
      hintColor: p.body,
      scaffoldBackgroundColor: p.scaffold,
      iconTheme: IconThemeData(color: p.icon),
      textTheme: TextTheme(
        headlineMedium: heading(22),
        headlineSmall: heading(20),
        titleLarge: heading(18),
        titleMedium: heading(16),
        titleSmall: heading(14),
        bodyLarge: body(16, FontWeight.w500),
        bodyMedium: body(14),
        bodySmall: body(12),
        labelLarge: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        backgroundColor: p.scaffold,
        foregroundColor: p.heading,
        titleTextStyle: heading(18).copyWith(fontFamily: 'Poppins'),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: const StadiumBorder(),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: p.card,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

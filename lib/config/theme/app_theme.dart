import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    primary: Color(0xFF0B8A4B),
    primaryLight: Color(0xFF0B8A4B),
    primaryDark: Colors.white,
    canvas: Colors.white,
    scaffold: Color(0xFFF4F6F3),
    card: Colors.white,
    divider: Color(0xFFE6EAE4),
    heading: Color(0xFF17211B),
    body: Color(0xFF66736B),
    icon: Color(0xFF4C5951),
    onPrimary: Colors.white,
  );

  static const dark = _Palette(
    brightness: Brightness.dark,
    primary: Color(0xFF3CC47C),
    primaryLight: Color(0xFF10211A),
    primaryDark: Color(0xFF22332A),
    canvas: Color(0xFF1A221D),
    scaffold: Color(0xFF101512),
    card: Color(0xFF1A221D),
    divider: Color(0xFF2B352F),
    heading: Color(0xFFF1F5F2),
    body: Color(0xFFA3B0A8),
    icon: Color(0xFFB9C5BD),
    onPrimary: Color(0xFF06170E),
  );
}

/// Colours with a fixed job, outside the Material colour scheme.
abstract final class AppColors {
  /// The home and profile headers, dark enough for white text in both themes.
  static const header = Color(0xFF07693A);
  static const headerDeep = Color(0xFF054D2B);
  static const accent = Color(0xFFFFC24B);
  static const onAccent = Color(0xFF3B2A00);

  static const logoPanel = Color(0xFFE3F4E6);

  /// Behind product photos. Light in both themes, because the photos have
  /// white backgrounds that blend into it.
  static const photoPanel = Color(0xFFF1F5EF);
  static const onTint = Color(0xFF17211B);

  static const _tints = [
    Color(0xFFD5F2DC),
    Color(0xFFFFE6B3),
    Color(0xFFFFD5CA),
    Color(0xFFD0E6FF),
    Color(0xFFE6D8FB),
    Color(0xFFC9EEE8),
  ];

  /// The background of a category, steady for a given [index].
  static Color tint(int index) => _tints[index % _tints.length];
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
      letterSpacing: -0.2,
      color: p.heading,
    );
    TextStyle body(double size, [FontWeight? weight]) => TextStyle(
      fontSize: size,
      fontWeight: weight,
      letterSpacing: 0,
      color: p.body,
    );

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
      dividerTheme: DividerThemeData(color: p.divider, thickness: 1),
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
        labelLarge: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
        ),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: AppColors.header,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: heading(
          20,
        ).copyWith(fontFamily: 'Poppins', color: Colors.white),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        indicatorColor: AppColors.accent,
        dividerColor: Colors.transparent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: p.card,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: p.divider),
        ),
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
          borderSide: BorderSide(color: p.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.divider),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.primary.withValues(alpha: 0.14),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? p.primary : p.body,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: states.contains(WidgetState.selected) ? p.primary : p.body,
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

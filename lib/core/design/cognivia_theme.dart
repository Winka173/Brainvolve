import 'package:flutter/material.dart';

ThemeData cogniviaTheme(Brightness brightness, {bool highContrast = false}) {
  final isDark = brightness == Brightness.dark;
  final seed = ColorScheme.fromSeed(
    seedColor: const Color(0xff466c59),
    brightness: brightness,
    contrastLevel: highContrast ? 1 : 0,
  );
  final colors = highContrast
      ? seed.copyWith(
          surface: isDark ? const Color(0xff101312) : const Color(0xfffffff9),
          onSurfaceVariant: seed.onSurface,
          outlineVariant: seed.outline,
        )
      : seed.copyWith(
          primary: isDark ? const Color(0xffa9d8c5) : const Color(0xff235844),
          onPrimary: isDark ? const Color(0xff13392b) : Colors.white,
          primaryContainer: isDark
              ? const Color(0xff224a3d)
              : const Color(0xffcee9dd),
          onPrimaryContainer: isDark
              ? const Color(0xffc3ebda)
              : const Color(0xff173e30),
          secondaryContainer: isDark
              ? const Color(0xff3a344e)
              : const Color(0xffe7e0f4),
          onSecondaryContainer: isDark
              ? const Color(0xffece2fc)
              : const Color(0xff39304f),
          surface: isDark ? const Color(0xff1b211e) : const Color(0xfff8f7f2),
          onSurface: isDark ? const Color(0xfff1f2ea) : const Color(0xff272e3c),
          onSurfaceVariant: isDark
              ? const Color(0xffc7cec6)
              : const Color(0xff505947),
        );
  final theme = ThemeData(
    colorScheme: colors,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: colors.surface,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    focusColor: highContrast ? colors.primary.withValues(alpha: .28) : null,
  );
  final typography = theme.textTheme.apply(
    bodyColor: colors.onSurface,
    displayColor: colors.onSurface,
  );
  return theme.copyWith(
    textTheme: typography.copyWith(
      displayLarge: typography.displayLarge?.copyWith(
        fontWeight: FontWeight.w800,
        height: 1.02,
        letterSpacing: -2.1,
      ),
      displaySmall: typography.displaySmall?.copyWith(
        fontWeight: FontWeight.w800,
        height: 1.08,
        letterSpacing: -0.8,
      ),
      headlineMedium: typography.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        height: 1.12,
      ),
      titleLarge: typography.titleLarge?.copyWith(fontWeight: FontWeight.w800),
      labelLarge: typography.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      bodyLarge: typography.bodyLarge?.copyWith(
        height: 1.45,
        color: colors.onSurfaceVariant,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
        textStyle: typography.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      ),
    ),
  );
}

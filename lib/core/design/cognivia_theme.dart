import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

ThemeData cogniviaTheme(
  Brightness brightness, {
  bool highContrast = false,
  bool readable = false,
}) {
  final isDark = brightness == Brightness.dark;
  final seed = ColorScheme.fromSeed(
    seedColor: const Color(0xff4f46e5),
    brightness: brightness,
    contrastLevel: highContrast ? 1 : 0,
  );
  final colors = highContrast
      ? seed.copyWith(
          surface: isDark ? const Color(0xff0b0d12) : const Color(0xffffffff),
          onSurfaceVariant: seed.onSurface,
          outlineVariant: seed.outline,
        )
      : seed.copyWith(
          primary: isDark ? const Color(0xffa5b4fc) : const Color(0xff4338ca),
          onPrimary: isDark ? const Color(0xff1e1b4b) : Colors.white,
          primaryContainer: isDark
              ? const Color(0xff312e81)
              : const Color(0xffe0e7ff),
          onPrimaryContainer: isDark
              ? const Color(0xffe0e7ff)
              : const Color(0xff1e1b4b),
          secondaryContainer: isDark
              ? const Color(0xff3b2a55)
              : const Color(0xfff3e8ff),
          onSecondaryContainer: isDark
              ? const Color(0xfff3e8ff)
              : const Color(0xff3b0764),
          tertiaryContainer: isDark
              ? const Color(0xff4a2a12)
              : const Color(0xffffedd5),
          onTertiaryContainer: isDark
              ? const Color(0xffffedd5)
              : const Color(0xff7c2d12),
          surface: isDark ? const Color(0xff0e1116) : const Color(0xfff7f5f0),
          surfaceContainerLowest: isDark
              ? const Color(0xff151922)
              : Colors.white,
          surfaceContainerLow: isDark
              ? const Color(0xff1a1f29)
              : const Color(0xffefece4),
          onSurface: isDark ? const Color(0xfff1f1ee) : const Color(0xff17181c),
          onSurfaceVariant: isDark
              ? const Color(0xffb4b8c2)
              : const Color(0xff4f5361),
        );
  final theme = ThemeData(
    colorScheme: colors,
    fontFamily: readable ? 'Lexend' : 'Be Vietnam Pro',
    fontFamilyFallback: const ['Roboto'],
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
        minimumSize: const Size(48, 54),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: typography.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 54),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    chipTheme: theme.chipTheme.copyWith(shape: const StadiumBorder()),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}

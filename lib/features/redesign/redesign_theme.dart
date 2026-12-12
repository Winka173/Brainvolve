import 'package:flutter/material.dart';

/// The proposed "Geometric Playground" theme: Be Vietnam Pro, warm neutral
/// surfaces and an indigo brand hue, with skill colours carrying the energy.
ThemeData redesignTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  const brand = Color(0xff4f46e5);
  final scheme = ColorScheme.fromSeed(seedColor: brand, brightness: brightness)
      .copyWith(
        primary: dark ? const Color(0xffa5b4fc) : brand,
        onPrimary: dark ? const Color(0xff1e1b4b) : Colors.white,
        surface: dark ? const Color(0xff0e1116) : const Color(0xfff7f5f0),
        onSurface: dark ? const Color(0xfff1f1ee) : const Color(0xff17181c),
        surfaceContainerLowest: dark ? const Color(0xff151922) : Colors.white,
        surfaceContainerLow: dark
            ? const Color(0xff1a1f29)
            : const Color(0xffefece4),
        onSurfaceVariant: dark
            ? const Color(0xffa8acb6)
            : const Color(0xff5d6170),
      );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Be Vietnam Pro',
    scaffoldBackgroundColor: scheme.surface,
  );
  final text = base.textTheme;
  return base.copyWith(
    textTheme: text.copyWith(
      displaySmall: text.displaySmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -.6,
      ),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(
          fontFamily: 'Be Vietnam Pro',
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      side: BorderSide.none,
    ),
  );
}

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import 'bv_kit.dart';

/// Status bar icons that can be read on a [ground] of this brightness. Bars
/// and pages say nothing about the navigation bar, which keeps its own ground.
SystemUiOverlayStyle bvSystemBars(Brightness ground) => SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  // iOS is told the ground, Android the icons.
  statusBarBrightness: ground,
  statusBarIconBrightness: ground == Brightness.dark
      ? Brightness.light
      : Brightness.dark,
);

/// Labels of buttons: the bold rounded face of the headings, or the reading
/// face where that is on.
TextStyle bvButtonLabel(TextTheme text, {double size = 18}) => TextStyle(
  fontFamily: text.titleLarge?.fontFamily,
  fontFamilyFallback: _fallback,
  fontSize: size,
  fontWeight: FontWeight.w800,
  fontVariations: const [FontVariation('wght', 800)],
  height: 1.2,
  letterSpacing: 0,
);

/// Labels wrap centred, and stop growing before long words have to break.
Widget _label(BuildContext context, Set<WidgetState> states, Widget? child) =>
    MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: DefaultTextStyle.merge(
        textAlign: TextAlign.center,
        child: child ?? const SizedBox(),
      ),
    );

/// Keyboard focus is a ring, never only a faint tint.
WidgetStateProperty<BorderSide?> _ring(
  ColorScheme colors, [
  BorderSide? rest,
]) => WidgetStateProperty.resolveWith(
  (states) => states.contains(WidgetState.focused)
      ? BorderSide(color: colors.primary, width: 3)
      : rest,
);

ButtonStyle bvFilledButton(ColorScheme colors, TextTheme text) =>
    // The colours are left to the widget: tonal buttons share this style.
    FilledButton.styleFrom(
      foregroundBuilder: _label,
      minimumSize: const Size(48, 54),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      textStyle: bvButtonLabel(text),
    ).copyWith(side: _ring(colors));

ButtonStyle bvOutlinedButton(ColorScheme colors, TextTheme text) =>
    OutlinedButton.styleFrom(
      foregroundColor: colors.primary,
      foregroundBuilder: _label,
      minimumSize: const Size(48, 54),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      textStyle: bvButtonLabel(text),
    ).copyWith(
      side: _ring(colors, BorderSide(color: colors.outlineVariant, width: 1.5)),
    );

ButtonStyle bvTextButton(ColorScheme colors, TextTheme text) =>
    TextButton.styleFrom(
      foregroundColor: colors.primary,
      foregroundBuilder: _label,
      minimumSize: const Size(48, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: bvButtonLabel(text, size: 17),
    ).copyWith(side: _ring(colors));

const _fallback = [
  'Nunito',
  'Roboto',
  'Noto Sans Thai',
  'Noto Sans Arabic',
  'Noto Sans Devanagari',
  'Noto Sans Bengali',
  'Noto Sans JP',
  'Noto Sans KR',
  'Noto Sans TC',
];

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
    // Rounded, playful Nunito everywhere (Lexend when the reading-friendly
    // font is on); Baloo 2 for headings and big numbers, below.
    fontFamily: readable ? 'Lexend' : 'Nunito',
    fontFamilyFallback: _fallback,
    // Transparent: every route sits on BvBackdrop (see BvPageTransitions).
    scaffoldBackgroundColor: Colors.transparent,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    focusColor: highContrast ? colors.primary.withValues(alpha: .28) : null,
  );
  final base = theme.textTheme.apply(
    bodyColor: colors.onSurface,
    displayColor: colors.onSurface,
  );
  // Chunky Baloo 2 for display, headline and title styles (Nunito covers
  // Cyrillic and other scripts Baloo 2 lacks via the fallback list).
  TextStyle? display(TextStyle? style) => readable
      ? style
      : style?.copyWith(fontFamily: 'Baloo 2', fontFamilyFallback: _fallback);
  final typography = base.copyWith(
    displayLarge: display(base.displayLarge),
    displayMedium: display(base.displayMedium),
    displaySmall: display(base.displaySmall),
    headlineLarge: display(base.headlineLarge),
    headlineMedium: display(base.headlineMedium),
    headlineSmall: display(base.headlineSmall),
    titleLarge: display(base.titleLarge),
    titleMedium: display(base.titleMedium),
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
    // One set of buttons for the whole app, the games included.
    filledButtonTheme: FilledButtonThemeData(
      style: bvFilledButton(colors, typography),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: bvOutlinedButton(colors, typography),
    ),
    textButtonTheme: TextButtonThemeData(
      style: bvTextButton(colors, typography),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        highlightColor: colors.primary.withValues(alpha: .10),
      ),
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: Colors.transparent,
      // Judged from the transparent colour above, a bar would always ask for
      // white status bar icons.
      systemOverlayStyle: bvSystemBars(brightness),
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 8,
      titleTextStyle: typography.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -.3,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: colors.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: colors.outlineVariant.withValues(
            alpha: highContrast ? 1 : .55,
          ),
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: typography.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      subtitleTextStyle: typography.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
      ),
    ),
    chipTheme: theme.chipTheme.copyWith(
      shape: const StadiumBorder(),
      side: BorderSide(color: colors.outlineVariant),
      backgroundColor: colors.surfaceContainerLowest,
      selectedColor: colors.primaryContainer,
      labelStyle: typography.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: colors.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: colors.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: colors.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbIcon: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? const Icon(Icons.check_rounded)
            : null,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? Colors.transparent : null,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(48, 48),
        side: BorderSide(color: colors.outlineVariant),
        textStyle: typography.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      linearMinHeight: 8,
      borderRadius: BorderRadius.circular(8),
      linearTrackColor: colors.primary.withValues(alpha: .14),
    ),
    sliderTheme: SliderThemeData(
      trackHeight: 10,
      inactiveTrackColor: colors.primary.withValues(alpha: .16),
      thumbSize: const WidgetStatePropertyAll(Size(6, 34)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: colors.outlineVariant,
      constraints: const BoxConstraints(maxWidth: 640),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      titleTextStyle: typography.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      indicatorColor: colors.primaryContainer,
      indicatorShape: const StadiumBorder(),
      height: 72,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => typography.labelMedium?.copyWith(
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? colors.primary
              : colors.onSurfaceVariant,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: Colors.transparent,
      indicatorColor: colors.primaryContainer,
      indicatorShape: const StadiumBorder(),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: BvPageTransitions(
          FadeForwardsPageTransitionsBuilder(),
        ),
        TargetPlatform.windows: BvPageTransitions(
          FadeForwardsPageTransitionsBuilder(),
        ),
        TargetPlatform.linux: BvPageTransitions(
          FadeForwardsPageTransitionsBuilder(),
        ),
        TargetPlatform.iOS: BvPageTransitions(
          CupertinoPageTransitionsBuilder(),
        ),
        TargetPlatform.macOS: BvPageTransitions(
          CupertinoPageTransitionsBuilder(),
        ),
      },
    ),
  );
}

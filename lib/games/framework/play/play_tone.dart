import 'package:flutter/material.dart';

import '../../../core/design/skill_palette.dart';
import '../game_definition.dart';

const _navy = Color(0xff14213d);
const _white = Color(0xffffffff);
const _bone = Color(0xfff5f1e8);
const _gold = Color(0xffffd23f);
const _sky = Color(0xffa9e0ff);
const _cream = Color(0xfffff1c4);
const _aqua = Color(0xffbdeef0);
const _peach = Color(0xffffd9b0);
const _lilac = Color(0xffd9b8ff);
const _mint = Color(0xffa5ece6);
const _apricot = Color(0xffffab5c);

/// The colours of one game's screens: a quiet family for everything round
/// the board and a bright one for the pieces. See docs/GAME_PLAY_UI.md.
@immutable
class PlayTone {
  const PlayTone._({
    required this.dark,
    required this.ground,
    required this.ink,
    required this.well,
    required this.token,
    required this.action,
    required this.onAction,
    required this.focus,
    required this.faces,
    this.outline,
  });

  final bool dark;

  // The frame ----------------------------------------------------------------

  /// Behind everything, and the text and icons on it.
  final Color ground, ink;

  /// One step from the ground: empty places, trays and quiet buttons.
  final Color well;

  /// Finished rounds on the shelf.
  final Color token;

  /// The one main button.
  final Color action, onAction;

  /// Keyboard focus ring.
  final Color focus;

  // The pieces ---------------------------------------------------------------

  /// Board faces. A board uses one of them for all its pieces and moves to
  /// the next with the round, so a colour never points at the answer.
  final List<Color> faces;

  /// Letters and other pieces whose colour says nothing about the answer.
  static const mixed = [
    _gold,
    Color(0xff9ad8ff),
    _apricot,
    _cream,
    _lilac,
    _mint,
  ];

  /// Marks and glyphs on any bright piece.
  static const onFace = _navy;

  /// A piece to remember, or one the player has marked.
  static const lit = Color(0xffff9a2e);

  /// Streaks and the result's blocks.
  static const pop = _gold;

  /// A piece that carries coloured drawings, so its own colour stays out of
  /// the way.
  static const plain = Color(0xfffbf6ea);

  /// Reserved for verdicts.
  static const right = Color(0xff167a3e), wrong = Color(0xffcf342f);
  static const onVerdict = _white;

  /// Drawn round every piece in high contrast.
  final Color? outline;

  Color face(int round) => faces[round % faces.length];
  static Color letter(int i) => mixed[i % mixed.length];

  /// The darker side of a thick piece.
  static Color edge(Color c) => _edges[c] ??= () {
    final h = HSLColor.fromColor(c);
    final light = h.lightness > .6;
    return h
        .withLightness(h.lightness * (light ? .74 : .64))
        .withSaturation(h.saturation * (light ? .72 : 1))
        .toColor();
  }();
  static final _edges = <Color, Color>{};

  factory PlayTone.of(
    SkillAxis skill,
    Brightness brightness, {
    bool highContrast = false,
  }) => _tones[(skill, brightness, highContrast)] ??= _make(
    skill,
    brightness == Brightness.dark,
    highContrast,
  );

  static final _tones = <(SkillAxis, Brightness, bool), PlayTone>{};

  static PlayTone _make(SkillAxis skill, bool dark, bool highContrast) {
    final (night, nightWell, day, dayWell) = _grounds[skill]!;
    final faces = _faces[skill]!;
    if (highContrast) {
      return PlayTone._(
        dark: dark,
        ground: dark ? const Color(0xff000000) : _white,
        ink: dark ? _white : const Color(0xff000000),
        well: dark ? const Color(0xff2b2b2b) : const Color(0xffdedede),
        token: dark ? const Color(0xffe8e8e8) : const Color(0xffbdbdbd),
        action: dark ? _white : const Color(0xff000000),
        onAction: dark ? const Color(0xff000000) : _white,
        focus: dark ? _sky : const Color(0xff0a4fd6),
        faces: faces,
        outline: dark ? _white : const Color(0xff000000),
      );
    }
    return PlayTone._(
      dark: dark,
      ground: dark ? night : day,
      ink: dark ? _bone : _navy,
      well: dark ? nightWell : dayWell,
      token: dark ? const Color(0xfff0e4c6) : const Color(0xffbcc7d8),
      action: dark ? _bone : _navy,
      onAction: dark ? night : _white,
      focus: dark ? _sky : const Color(0xff1f5fd0),
      faces: faces,
    );
  }

  /// Night ground and well, day ground and well: grey with a hint of a hue.
  static const _grounds = <SkillAxis, (Color, Color, Color, Color)>{
    SkillAxis.logic: (
      Color(0xff17223b),
      Color(0xff26334f),
      Color(0xffeef1f6),
      Color(0xffd9dfe9),
    ),
    SkillAxis.memory: (
      Color(0xff132c33),
      Color(0xff213e47),
      Color(0xffebf2f2),
      Color(0xffd2dfe0),
    ),
    SkillAxis.language: (
      Color(0xff2e1c33),
      Color(0xff432d48),
      Color(0xfff5eef2),
      Color(0xffe5d8df),
    ),
    SkillAxis.attention: (
      Color(0xff2d221c),
      Color(0xff43352c),
      Color(0xfff5f1ec),
      Color(0xffe4dbd1),
    ),
    SkillAxis.math: (
      Color(0xff27261a),
      Color(0xff3b3a2a),
      Color(0xfff3f2ea),
      Color(0xffdfddcd),
    ),
    SkillAxis.spatial: (
      Color(0xff172a24),
      Color(0xff263e36),
      Color(0xffecf3f0),
      Color(0xffd3e0da),
    ),
    SkillAxis.speed: (
      Color(0xff301d22),
      Color(0xff472f35),
      Color(0xfff6eff0),
      Color(0xffe7d9db),
    ),
    SkillAxis.problemSolving: (
      Color(0xff1e2a1f),
      Color(0xff303f31),
      Color(0xffeff3ed),
      Color(0xffd9e1d5),
    ),
    SkillAxis.patterns: (
      Color(0xff211f3a),
      Color(0xff343152),
      Color(0xfff0eff7),
      Color(0xffdddbe9),
    ),
    SkillAxis.multitasking: (
      Color(0xff14283a),
      Color(0xff23394e),
      Color(0xffecf2f7),
      Color(0xffd5e0ea),
    ),
  };

  static const _faces = <SkillAxis, List<Color>>{
    SkillAxis.logic: [_gold, _sky, _cream],
    SkillAxis.memory: [_aqua, _cream, _peach],
    SkillAxis.language: [_gold, Color(0xff9ad8ff), _peach],
    SkillAxis.attention: [_peach, _sky, _gold],
    SkillAxis.math: [_cream, _mint, _peach],
    SkillAxis.spatial: [_mint, _gold, _lilac],
    SkillAxis.speed: [_gold, _aqua, _peach],
    SkillAxis.problemSolving: [_sky, _peach, _gold],
    SkillAxis.patterns: [_lilac, _gold, _mint],
    SkillAxis.multitasking: [_aqua, _peach, _lilac],
  };
}

/// Puts a game's [PlayTone] in scope and dresses ordinary Material controls
/// (buttons, chips, switches, notices) in it, so setup and pause code needs
/// no changes of its own.
class PlayTheme extends StatelessWidget {
  const PlayTheme({
    super.key,
    this.skill = SkillAxis.logic,
    required this.child,
  });

  /// Used where no [GameSkillScope] says which skill the game belongs to.
  final SkillAxis skill;
  final Widget child;

  static PlayTone? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ToneScope>()?.tone;

  static PlayTone of(BuildContext context) => maybeOf(context)!;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final tone = PlayTone.of(
      GameSkillScope.maybeOf(context) ?? skill,
      base.brightness,
      highContrast: MediaQuery.highContrastOf(context),
    );
    final colors = base.colorScheme.copyWith(
      surface: tone.ground,
      onSurface: tone.ink,
      onSurfaceVariant: tone.ink,
      surfaceContainerLowest: tone.well,
      surfaceContainerLow: tone.well,
      surfaceContainer: tone.well,
      surfaceContainerHigh: tone.well,
      surfaceContainerHighest: tone.well,
      primary: tone.action,
      onPrimary: tone.onAction,
      primaryContainer: tone.well,
      onPrimaryContainer: tone.ink,
      secondary: tone.action,
      onSecondary: tone.onAction,
      secondaryContainer: tone.well,
      onSecondaryContainer: tone.ink,
      tertiaryContainer: tone.well,
      onTertiaryContainer: tone.ink,
      outline: tone.ink.withValues(alpha: .7),
      outlineVariant: tone.well,
    );
    final text = base.textTheme.apply(
      fontFamilyFallback: _fallback,
      bodyColor: tone.ink,
      displayColor: tone.ink,
    );
    final label = playText(context, 20, display: true);
    BorderSide? ring(Set<WidgetState> states) =>
        states.contains(WidgetState.focused)
        ? BorderSide(
            color: tone.focus,
            width: 3,
            strokeAlign: BorderSide.strokeAlignOutside,
          )
        : tone.outline == null
        ? BorderSide.none
        : BorderSide(color: tone.outline!, width: 2);
    ButtonStyle button(Color face, Color ink, {double height = 58}) =>
        ButtonStyle(
          // Face and label change together; fading one before the other hides
          // the label for a moment.
          animationDuration: Duration.zero,
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? tone.well.withValues(alpha: face == tone.well ? .5 : 1)
                : face,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? tone.ink.withValues(alpha: .62)
                : ink,
          ),
          overlayColor: WidgetStatePropertyAll(ink.withValues(alpha: .1)),
          side: WidgetStateProperty.resolveWith(ring),
          minimumSize: WidgetStatePropertyAll(Size(48, height)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
          textStyle: WidgetStatePropertyAll(label),
          // Long labels wrap; each line stays centred.
          foregroundBuilder: (context, states, child) => DefaultTextStyle.merge(
            textAlign: TextAlign.center,
            child: child ?? const SizedBox(),
          ),
        );
    return _ToneScope(
      tone: tone,
      child: Theme(
        data: base.copyWith(
          colorScheme: colors,
          textTheme: text,
          scaffoldBackgroundColor: tone.ground,
          iconTheme: base.iconTheme.copyWith(color: tone.ink),
          filledButtonTheme: FilledButtonThemeData(
            style: button(tone.action, tone.onAction),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: button(tone.well, tone.ink),
          ),
          textButtonTheme: TextButtonThemeData(
            style: button(Colors.transparent, tone.ink, height: 48).copyWith(
              backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              ),
              textStyle: WidgetStatePropertyAll(playText(context, 16)),
            ),
          ),
          chipTheme: ChipThemeData(
            backgroundColor: tone.well,
            selectedColor: tone.action,
            disabledColor: tone.well,
            checkmarkColor: tone.onAction,
            labelStyle: playText(context, 16).copyWith(
              color: WidgetStateColor.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? tone.onAction
                    : tone.ink,
              ),
            ),
            side: tone.outline == null
                ? BorderSide.none
                : BorderSide(color: tone.outline!, width: 2),
            elevation: 0,
            pressElevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          switchTheme: SwitchThemeData(
            trackColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? tone.action
                  : tone.well,
            ),
            thumbColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? tone.onAction
                  : tone.ink,
            ),
            trackOutlineColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? tone.focus
                  : tone.ink.withValues(alpha: .55),
            ),
          ),
          listTileTheme: ListTileThemeData(
            titleTextStyle: playText(context, 17, color: tone.ink),
            subtitleTextStyle: playText(
              context,
              15,
              color: tone.ink,
              weight: FontWeight.w600,
            ),
          ),
          progressIndicatorTheme: ProgressIndicatorThemeData(
            color: tone.ink,
            linearTrackColor: tone.well,
          ),
        ),
        // Text that reads the ambient style, not the theme, follows too.
        child: DefaultTextStyle.merge(
          style: TextStyle(color: tone.ink),
          child: child,
        ),
      ),
    );
  }
}

class _ToneScope extends InheritedWidget {
  const _ToneScope({required this.tone, required super.child});

  final PlayTone tone;

  @override
  bool updateShouldNotify(_ToneScope old) => old.tone != tone;
}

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

/// Text on the play screens. [display] is the chunky heading face; both
/// follow the app's reading-friendly font setting.
TextStyle playText(
  BuildContext context,
  double size, {
  bool display = false,
  Color? color,
  double height = 1.25,
  FontWeight weight = FontWeight.w800,
}) {
  final theme = Theme.of(context).textTheme;
  final from = display ? theme.titleLarge : theme.bodyLarge;
  return TextStyle(
    fontFamily: from?.fontFamily,
    fontFamilyFallback: _fallback,
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
    color: color ?? PlayTheme.maybeOf(context)?.ink ?? theme.bodyLarge?.color,
    height: height,
    letterSpacing: size > 36 ? -size * .02 : 0,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

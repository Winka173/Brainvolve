import 'package:flutter/widgets.dart';

/// How much decorative motion the player wants. Gameplay timing never
/// depends on it; only transitions, celebrations and flourishes do.
enum EffectsLevel { full, light, off }

final effectsLevel = ValueNotifier<EffectsLevel>(EffectsLevel.full);

/// Motion tokens after Material 3 Expressive's spring system, converted to
/// curves with Material's own table. Spatial motion (position, scale) may
/// overshoot; effects motion (colour, opacity) never does.
enum MotionToken {
  fastSpatial(Cubic(.42, 1.67, .21, .90), 350),
  spatial(Cubic(.38, 1.21, .22, 1.00), 500),
  slowSpatial(Cubic(.39, 1.29, .35, .98), 650),
  fastEffects(Cubic(.31, .94, .34, 1.00), 150),
  effects(Cubic(.34, .80, .34, 1.00), 200),
  slowEffects(Cubic(.34, .88, .34, 1.00), 300);

  const MotionToken(this.curve, this.ms);

  final Curve curve;
  final int ms;
}

abstract final class Motion {
  /// True when decoration should not move: the system's reduce-motion
  /// setting or the player's "off" level.
  static bool still(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      effectsLevel.value == EffectsLevel.off;

  /// The token's duration for this player. "Light" halves it; reduced
  /// motion keeps only short fades for effects and drops spatial motion.
  static Duration of(BuildContext context, MotionToken token) {
    final effects = token.index >= MotionToken.fastEffects.index;
    if (still(context)) {
      return effects ? const Duration(milliseconds: 120) : Duration.zero;
    }
    final ms = effectsLevel.value == EffectsLevel.light
        ? token.ms ~/ 2
        : token.ms;
    return Duration(milliseconds: ms);
  }

  /// A longer travel gets a little more time, so far moves do not snap.
  static Duration forDistance(BuildContext context, double pixels) {
    final base = of(context, MotionToken.fastSpatial);
    if (base == Duration.zero) return base;
    final extra = (pixels / 600).clamp(0.0, 1.0) * 200;
    return base + Duration(milliseconds: extra.round());
  }

  /// Spatial curve, or a plain ease when motion is reduced.
  static Curve curve(BuildContext context, MotionToken token) =>
      still(context) ? Curves.easeOut : token.curve;

  /// Whether celebrations should play at all.
  static bool celebrate(BuildContext context) =>
      !still(context) && effectsLevel.value == EffectsLevel.full;
}

import 'package:flutter/material.dart';

import 'candy_mark.dart';
import '../../core/design/motion.dart';

/// How a graded round went, for the feedback sheet.
enum RoundOutcome { right, wrong, timeUp }

/// Keeps the primary review action visible as the board and explanation
/// scroll. With an [outcome] it becomes a Duolingo-style feedback sheet that
/// slides up from the bottom: fresh green for right, soft coral for wrong,
/// orange for time up, with an icon, a short line and the same button.
/// Right/wrong colours are the same in every game, never the skill colour.
class RoundReviewAction extends StatelessWidget {
  const RoundReviewAction({
    super.key,
    required this.button,
    this.outcome,
    this.title,
    this.detail,
  });

  final Widget button;
  final RoundOutcome? outcome;
  final String? title;
  final String? detail;

  static const right = Color(0xff58cc02);
  static const rightDeep = Color(0xff3f9a00);
  static const wrong = Color(0xffff6b6b);
  static const wrongDeep = Color(0xffd64545);
  static const late = Color(0xffff9f1c);
  static const lateDeep = Color(0xffd97a00);

  /// Sheet background, title colour and button colours for an outcome.
  static ({Color sheet, Color ink, Color face, Color ledge}) palette(
    RoundOutcome outcome,
    Brightness brightness,
  ) {
    final dark = brightness == Brightness.dark;
    final (face, ledge) = switch (outcome) {
      RoundOutcome.right => (right, rightDeep),
      RoundOutcome.wrong => (wrong, wrongDeep),
      RoundOutcome.timeUp => (late, lateDeep),
    };
    return (
      sheet: dark
          ? Color.lerp(ledge, const Color(0xff0e1116), .72)!
          : Color.lerp(face, Colors.white, .82)!,
      ink: dark
          ? Color.lerp(face, Colors.white, .55)!
          : Color.lerp(ledge, Colors.black, .35)!,
      face: face,
      ledge: ledge,
    );
  }

  @override
  Widget build(BuildContext context) {
    final plain = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 540),
      child: SizedBox(width: double.infinity, child: button),
    );
    final kind = outcome;
    if (kind == null) {
      return SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Align(
          alignment: Alignment.center,
          heightFactor: 1,
          child: plain,
        ),
      );
    }
    final theme = Theme.of(context);
    final colours = palette(kind, theme.brightness);
    final icon = switch (kind) {
      RoundOutcome.right => CandyIcons.check,
      RoundOutcome.wrong => CandyIcons.cross,
      RoundOutcome.timeUp => Icons.timer_off_rounded,
    };
    final sheet = Container(
      decoration: BoxDecoration(
        color: colours.sheet,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 12,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title != null)
                  Semantics(
                    liveRegion: true,
                    child: Row(
                      children: [
                        _Badge(icon: icon, colour: colours.face),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title!,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: colours.ink,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              if (detail case final line?)
                                Text(
                                  line,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colours.ink,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButtonTheme(
                  data: FilledButtonThemeData(
                    style: FilledButton.styleFrom(
                      backgroundColor: colours.face,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      textStyle: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: .4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  child: DecoratedBox(
                    // The darker ledge under the button.
                    decoration: BoxDecoration(
                      color: colours.ledge,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: SizedBox(width: double.infinity, child: button),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (Motion.still(context)) return sheet;
    return TweenAnimationBuilder<double>(
      key: ValueKey(kind),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) =>
          FractionalTranslation(translation: Offset(0, 1 - t), child: child),
      child: sheet,
    );
  }
}

/// The round icon badge that pops twice.
class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.colour});

  final IconData icon;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: colour, width: 3),
      ),
      child: Icon(icon, color: colour, size: 26),
    );
    if (Motion.still(context)) return ExcludeSemantics(child: badge);
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 520),
        builder: (context, t, child) => Transform.scale(
          scale: 1 + .18 * (t < .5 ? t * 2 : (1 - t) * 2),
          child: child,
        ),
        child: badge,
      ),
    );
  }
}

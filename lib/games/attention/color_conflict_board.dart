import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'color_conflict_rules.dart';

extension ColorInkPresentation on ColorInk {
  String label(AppLocalizations copy) => switch (this) {
    ColorInk.red => copy.colorRed,
    ColorInk.blue => copy.colorBlue,
    ColorInk.green => copy.colorGreen,
    ColorInk.violet => copy.colorViolet,
  };

  IconData get shape => switch (this) {
    ColorInk.red => Icons.circle,
    ColorInk.blue => Icons.diamond,
    ColorInk.green => Icons.change_history_rounded,
    ColorInk.violet => Icons.square_rounded,
  };

  Color pigment(Brightness brightness) {
    final (light, dark) = switch (this) {
      ColorInk.red => (0xffa32139, 0xffffa8a9),
      ColorInk.blue => (0xff1551a0, 0xff9acbff),
      ColorInk.green => (0xff166646, 0xff84dba0),
      ColorInk.violet => (0xff63389a, 0xffd0aff9),
    };
    return Color(brightness == Brightness.dark ? dark : light);
  }
}

class ColorConflictBoard extends StatelessWidget {
  const ColorConflictBoard({
    super.key,
    required this.prompt,
    required this.palette,
    required this.shapeCue,
    required this.onAnswer,
    this.feedback,
  });

  final ColorPrompt prompt;
  final List<ColorInk> palette;
  final bool shapeCue;
  final ValueChanged<ColorInk>? onAnswer;
  final ColorRoundResult? feedback;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final byInk = prompt.rule == ColorConflictRule.ink;
    final rule = byInk ? copy.colorMatchInk : copy.colorMatchWord;
    final word = prompt.word.label(copy);
    final ink = prompt.ink.label(copy);
    final pigment = prompt.ink.pigment(theme.brightness);
    final status = feedback;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: byInk ? colors.primaryContainer : colors.secondaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    byInk ? Icons.palette_outlined : Icons.text_fields_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(rule, style: theme.textTheme.titleLarge),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          label: copy.colorStimulus(word, ink),
          liveRegion: status == null,
          child: ExcludeSemantics(
            child: Container(
              alignment: Alignment.center,
              constraints: const BoxConstraints(minHeight: 138),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border.all(color: colors.outlineVariant, width: 2),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 14,
                runSpacing: 8,
                children: [
                  if (shapeCue)
                    Icon(
                      prompt.ink.shape,
                      key: const ValueKey('color-ink-shape'),
                      size: 30,
                      color: pigment,
                    ),
                  // The ink blooms behind the word as it appears.
                  TweenAnimationBuilder<double>(
                    key: ValueKey((word, pigment)),
                    tween: Tween(
                      begin: MediaQuery.disableAnimationsOf(context) ? 1 : 0,
                      end: 1,
                    ),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    builder: (context, t, child) => CustomPaint(
                      painter: _InkBloom(color: pigment, t: t),
                      child: child,
                    ),
                    child: Text(
                      word,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium?.copyWith(
                        color: pigment,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (status == null)
          LayoutBuilder(
            builder: (context, constraints) {
              final singleColumn =
                  MediaQuery.textScalerOf(context).scale(16) > 25 ||
                  constraints.maxWidth < 295;
              final width = singleColumn
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final option in palette)
                    SizedBox(
                      width: width,
                      child: OutlinedButton(
                        key: ValueKey('color-answer-${option.name}'),
                        onPressed: onAnswer == null
                            ? null
                            : () => onAnswer!(option),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 11,
                          ),
                          minimumSize: const Size(48, 54),
                          backgroundColor: colors.surfaceContainerLow,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                option.shape,
                                size: 19,
                                color: option.pigment(theme.brightness),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                option.label(copy),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          )
        else
          Semantics(
            liveRegion: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        status.correct
                            ? Icons.check_circle_outline_rounded
                            : Icons.info_outline_rounded,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        status.correct
                            ? copy.colorCorrect
                            : status.timedOut
                            ? copy.colorTimeout(prompt.correct.label(copy))
                            : copy.colorTryOther(prompt.correct.label(copy)),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A soft ink blot that spreads behind the word, with a few droplets.
class _InkBloom extends CustomPainter {
  const _InkBloom({required this.color, required this.t});

  final Color color;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final centre = size.center(Offset.zero);
    final paint = Paint()
      ..color = color.withValues(alpha: .16 * (1.2 - t * .4))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawOval(
      Rect.fromCenter(
        center: centre,
        width: (size.width + 40) * t,
        height: (size.height + 18) * t,
      ),
      paint,
    );
    final drop = Paint()..color = color.withValues(alpha: .28 * (1 - t * .5));
    for (var i = 0; i < 5; i++) {
      final a = i * 1.26 + .3;
      final r = (size.width / 2 + 10) * t;
      canvas.drawCircle(
        centre + Offset(r * .9 * math.cos(a), r * .35 * math.sin(a)),
        2.5 + (i % 2) * 1.5,
        drop,
      );
    }
  }

  @override
  bool shouldRepaint(_InkBloom old) => old.t != t || old.color != color;
}

import 'package:flutter/foundation.dart';
import 'candy_mark.dart';
import 'package:flutter/material.dart';
import '../../core/design/motion.dart';
import '../../core/design/skill_palette.dart';

/// One dot per round: finished rounds fill green or red, the current one is
/// a wider skill-coloured pill, the rest are hollow. Decoration only; the
/// "Round x of y" text stays for screen readers and tests.
class RoundDots extends StatelessWidget {
  const RoundDots({
    required this.round,
    required this.count,
    required this.results,
    super.key,
  });

  final int round;
  final int count;
  final Map<int, bool> results;

  @override
  Widget build(BuildContext context) {
    if (count <= 1 || count > 40) return const SizedBox.shrink();
    final glow =
        GameSkillScope.maybeOf(
          context,
        )?.colors(Theme.of(context).brightness).glow ??
        Theme.of(context).colorScheme.primary;
    final outline = Theme.of(context).colorScheme.outlineVariant;
    final still = Motion.still(context);
    return ExcludeSemantics(
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            // Finished rounds carry a tick or a cross as well as a colour,
            // so they read without colour vision.
            AnimatedContainer(
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              width: i == round ? 22 : (results[i] != null ? 15 : 9),
              height: results[i] != null ? 15 : 9,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: switch (results[i]) {
                  true => const Color(0xff16a34a),
                  false => const Color(0xffdc2626),
                  null => i == round ? glow : Colors.transparent,
                },
                border: Border.all(
                  color: results[i] == null && i != round
                      ? outline
                      : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: switch (results[i]) {
                true => const Icon(
                  CandyIcons.check,
                  size: 11,
                  color: Colors.white,
                ),
                false => const Icon(
                  CandyIcons.cross,
                  size: 11,
                  color: Colors.white,
                ),
                null => null,
              },
            ),
        ],
      ),
    );
  }
}

/// Right answers so far, as a small pill that bumps each time orbs land.
class ScorePill extends StatelessWidget {
  const ScorePill({required this.count, required this.bumps, super.key});

  final int count;
  final ValueListenable<int> bumps;

  @override
  Widget build(BuildContext context) {
    final skill = GameSkillScope.maybeOf(
      context,
    )?.colors(Theme.of(context).brightness);
    final glow = skill?.glow ?? Theme.of(context).colorScheme.primary;
    return ValueListenableBuilder<int>(
      valueListenable: bumps,
      builder: (context, bump, child) => TweenAnimationBuilder<double>(
        key: ValueKey(bump),
        tween: Tween(begin: bump == 0 ? 1 : 1.3, end: 1),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: child,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: glow.withValues(alpha: .16),
          border: Border.all(color: glow.withValues(alpha: .5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CandyIcons.check, size: 16, color: glow),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: skill?.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A slim gradient progress bar with a label (and an optional par on the
/// right) for puzzle boards; it eases to each new value.
class PuzzleProgressBar extends StatelessWidget {
  const PuzzleProgressBar({
    required this.value,
    required this.label,
    this.trailing,
    super.key,
  });

  final double value;
  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final glow =
        GameSkillScope.maybeOf(context)?.colors(theme.brightness).glow ??
        theme.colorScheme.primary;
    return Semantics(
      label: [label, ?trailing].join(', '),
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                height: 8,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: value.clamp(0.0, 1.0)),
                  duration: Motion.still(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => Stack(
                    children: [
                      Positioned.fill(
                        child: ColoredBox(color: glow.withValues(alpha: .15)),
                      ),
                      FractionallySizedBox(
                        widthFactor: v,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                glow,
                                Color.lerp(glow, const Color(0xffffd54a), .5)!,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: theme.textTheme.labelMedium),
          if (trailing case final text?) ...[
            const SizedBox(width: 8),
            Text(
              text,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

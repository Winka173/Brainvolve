import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../core/design/skill_palette.dart';
import '../../l10n/generated/app_localizations.dart';

/// Which colour pair of the theme a game's result card uses.
enum ScoreCardTone { secondary, tertiary }

/// The result card shared by game screens: a label, the score out of its
/// maximum, and the game's own detail lines.
class SessionScoreCard extends StatelessWidget {
  const SessionScoreCard({
    super.key,
    required this.points,
    this.maximum = 100,
    this.label,
    this.details = const [],
    this.tone = ScoreCardTone.secondary,
  });

  final int points;
  final int maximum;

  /// Defaults to the session score label.
  final String? label;
  final List<Widget> details;
  final ScoreCardTone tone;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final skill = GameSkillScope.maybeOf(context)?.colors(theme.brightness);
    final (background, foreground) = switch (tone) {
      _ when skill != null => (skill.tint, skill.ink),
      ScoreCardTone.secondary => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      ScoreCardTone.tertiary => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
    };
    final fraction = maximum == 0 ? 0.0 : (points / maximum).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox.square(
                dimension: 84,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: fraction),
                  duration: Motion.still(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => CircularProgressIndicator(
                    value: value,
                    strokeWidth: 9,
                    strokeCap: StrokeCap.round,
                    color: foreground,
                    backgroundColor: foreground.withValues(alpha: .18),
                    semanticsLabel: copy.scoreCount(points, maximum),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label ?? copy.sessionScore,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: foreground,
                      ),
                    ),
                    Text(
                      copy.scoreCount(points, maximum),
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (details.isNotEmpty) const SizedBox(height: 12),
          ...details,
        ],
      ),
    );
  }
}

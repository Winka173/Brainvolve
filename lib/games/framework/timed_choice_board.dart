import 'dart:math' as math;

import '../../core/design/kids_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design/motion.dart';
import '../../core/design/skill_palette.dart';
import '../../l10n/generated/app_localizations.dart';
import 'buffered_round_input.dart';
import 'choice_training_screen.dart';
import 'timed_choice.dart';
import 'timed_exposure.dart';

/// Labels and art for one timed choice game.
typedef TimedChoiceArt<T extends TimedTrial> = ({
  Widget Function(BuildContext context, T trial) stimulus,
  String Function(BuildContext context, T trial) describe,
  Widget Function(BuildContext context, T trial, int option) option,
  String Function(BuildContext context, T trial, int option) optionLabel,
});

/// Pace picker shown before a scored session starts.
class TimedChoicePace extends StatelessWidget {
  const TimedChoicePace({
    super.key,
    required this.mode,
    required this.locked,
    required this.onChanged,
  });

  final TimedChoiceMode mode;
  final bool locked;
  final ValueChanged<TimedChoiceMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    // Kids mode plays without an answer timer.
    final kids = kidsMode.value;
    if (kids && mode != TimedChoiceMode.untimed && !locked) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => onChanged(TimedChoiceMode.untimed),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.mathSprintPace),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final value in TimedChoiceMode.values)
              ChoiceChip(
                selected: mode == value,
                label: Text(switch (value) {
                  TimedChoiceMode.untimed => copy.historySelfPaced,
                  TimedChoiceMode.timed => copy.historyTimed,
                  TimedChoiceMode.extended => copy.historyTimedExtended,
                }),
                onSelected: locked || kids ? null : (_) => onChanged(value),
              ),
          ],
        ),
      ],
    );
  }
}

List<Widget> timedChoiceBoard<T extends TimedTrial>(
  BuildContext context,
  TimedChoiceRun<T> run,
  ValueChanged<String>? act,
  TimedChoiceArt<T> art, {
  String? subtitle,
  Widget? header,
}) {
  final copy = AppLocalizations.of(context);
  return [
    ChoiceHeading(copy.timedChoiceBlock(run.round + 1, run.roundCount)),
    if (subtitle != null) ...[
      const SizedBox(height: 4),
      Text(subtitle, style: Theme.of(context).textTheme.titleMedium),
    ],
    if (header != null && !run.reviewing) ...[
      const SizedBox(height: 6),
      header,
    ],
    const SizedBox(height: 9),
    if (run.reviewing)
      _BlockReview(run: run)
    else if (run.showing)
      _Trial<T>(
        key: ValueKey((run.round, run.index)),
        run: run,
        act: act,
        art: art,
      )
    else ...[
      Text(
        run.timed
            ? copy.timedChoiceTimedHelp(run.windowMs / 1000)
            : copy.timedChoiceUntimedHelp,
      ),
      const SizedBox(height: 8),
      FilledButton(
        onPressed: act == null ? null : () => act(TimedChoiceRun.showAction),
        child: Text(copy.timedChoiceStart),
      ),
    ],
  ];
}

class _Trial<T extends TimedTrial> extends StatelessWidget {
  const _Trial({
    super.key,
    required this.run,
    required this.act,
    required this.art,
  });

  final TimedChoiceRun<T> run;
  final ValueChanged<String>? act;
  final TimedChoiceArt<T> art;

  @override
  Widget build(BuildContext context) => BufferedRoundInput(
    run: run,
    send: act,
    builder: (context, queue) {
      final copy = AppLocalizations.of(context);
      final trial = run.problem;
      final page = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(copy.timedChoicePosition(run.index + 1, run.block.length)),
          const SizedBox(height: 6),
          Semantics(
            container: true,
            liveRegion: true,
            label: art.describe(context, trial),
            excludeSemantics: true,
            child: Center(child: art.stimulus(context, trial)),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, limits) {
              final count = trial.optionCount;
              final columns = limits.maxWidth >= 140.0 * count
                  ? count
                  : count > 2
                  ? 2
                  : count;
              final width = (limits.maxWidth - 8 * (columns - 1)) / columns;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var option = 0; option < count; option++)
                    SizedBox(
                      width: width,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 64),
                          padding: const EdgeInsets.all(8),
                        ),
                        onPressed: act == null
                            ? null
                            : () => queue(TimedChoiceRun.answerAction(option)),
                        child: Semantics(
                          excludeSemantics: true,
                          label: art.optionLabel(context, trial, option),
                          child: art.option(context, trial, option),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 6),
          Text(copy.timedChoiceKeys(trial.optionCount)),
        ],
      );
      return Focus(
        autofocus: true,
        includeSemantics: false,
        onKeyEvent: (node, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          final label = event.logicalKey.keyLabel;
          final digit = int.tryParse(label);
          if (digit == null || digit < 1 || digit > trial.optionCount) {
            return KeyEventResult.ignored;
          }
          queue(TimedChoiceRun.answerAction(digit - 1));
          return KeyEventResult.handled;
        },
        child: run.timed
            ? TimedExposure(
                duration: Duration(milliseconds: run.remainingMs),
                visible: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DeadlineBar(
                      key: ObjectKey(trial),
                      remaining: Duration(milliseconds: run.remainingMs),
                    ),
                    const SizedBox(height: 8),
                    page,
                  ],
                ),
                concealed: Text(copy.timedChoiceExpired),
                hide: act == null
                    ? null
                    : () => act!(TimedChoiceRun.expireAction),
              )
            : page,
      );
    },
  );
}

class _BlockReview extends StatelessWidget {
  const _BlockReview({required this.run});

  final TimedChoiceRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final items = run.blockResponses;
    final right = items.where((item) => item.answer == item.expected).length;
    final missed = items.where((item) => item.answer == null).length;
    final median = run.medianMs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          copy.timedChoiceReview(right, items.length - right - missed, missed),
        ),
        if (median != null && median > 0) ...[
          const SizedBox(height: 4),
          Text(copy.timedChoiceMedian(median)),
        ],
      ],
    );
  }
}

/// Drains over the time left for this question and turns red in the last
/// three seconds. It only shows time; the deadline itself is scored by the
/// run's own clock.
class DeadlineBar extends StatelessWidget {
  const DeadlineBar({super.key, required this.remaining});

  final Duration remaining;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final glow =
        GameSkillScope.maybeOf(
          context,
        )?.colors(Theme.of(context).brightness).glow ??
        colors.primary;
    final total = remaining.inMilliseconds;
    final still = Motion.still(context);
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 0),
        duration: remaining,
        builder: (context, value, _) {
          final left = value * total;
          final urgent = left < 3000;
          // The last three seconds beat once per second, driven by the
          // same countdown, so no extra clock runs.
          final beat = urgent && !still
              ? (1 - (left % 1000) / 1000).clamp(0.0, 1.0)
              : 0.0;
          final pulse = Curves.easeOut.transform(1 - beat);
          return SizedBox(
            height: 12,
            child: CustomPaint(
              painter: _DeadlinePainter(
                value: value,
                urgent: urgent,
                pulse: urgent ? pulse : 0,
                glow: glow,
                track: colors.surfaceContainerHighest,
                danger: colors.error,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DeadlinePainter extends CustomPainter {
  const _DeadlinePainter({
    required this.value,
    required this.urgent,
    required this.pulse,
    required this.glow,
    required this.track,
    required this.danger,
  });

  final double value;
  final bool urgent;
  final double pulse;
  final Color glow;
  final Color track;
  final Color danger;

  @override
  void paint(Canvas canvas, Size size) {
    final h = 7 + 3 * pulse;
    final top = (size.height - h) / 2;
    final radius = Radius.circular(h / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, top, size.width, h), radius),
      Paint()..color = track,
    );
    final w = size.width * value.clamp(0.0, 1.0);
    if (w <= 0) return;
    final bar = Rect.fromLTWH(0, top, w, h);
    final colors = urgent
        ? [danger, Color.lerp(danger, const Color(0xffffb020), .5)!]
        : [glow, Color.lerp(glow, const Color(0xffffd54a), .55)!];
    if (urgent && pulse > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(bar.inflate(3 * pulse), radius),
        Paint()
          ..color = danger.withValues(alpha: .35 * pulse)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(bar, radius),
      Paint()
        ..shader = LinearGradient(
          colors: colors,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    // Gloss strip on the upper half.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(2, top + 1, math.max(0, w - 4), h * .38),
        radius,
      ),
      Paint()..color = Colors.white.withValues(alpha: .35),
    );
  }

  @override
  bool shouldRepaint(_DeadlinePainter old) =>
      old.value != value || old.pulse != pulse || old.urgent != urgent;
}

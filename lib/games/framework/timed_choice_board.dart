import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
                onSelected: locked ? null : (_) => onChanged(value),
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
    final total = remaining.inMilliseconds;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 0),
        duration: remaining,
        builder: (context, value, _) {
          final urgent = value * total < 3000;
          return ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 6,
              color: urgent ? colors.error : colors.primary,
              backgroundColor: colors.surfaceContainerLow,
            ),
          );
        },
      ),
    );
  }
}

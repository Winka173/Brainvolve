import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'rhythm_pattern_rules.dart';
import 'rhythm_pattern_session.dart';

class RhythmPatternScreen extends StatelessWidget {
  const RhythmPatternScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final RhythmPatternStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      RhythmPatternRun,
      RhythmPatternSession,
      RhythmPatternConflict
    >(
      initialSeed: initialSeed,
      title: copy.rhythmPatternTitle,
      introduction: copy.rhythmPatternIntro,
      resultTitle: copy.rhythmPatternResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = RhythmPatternTier.values[index];
        return copy.rhythmPatternScope(
          tier.rounds,
          tier.measures,
          tier.slots,
          tier.period,
        );
      },
      practice: () => RhythmPatternRun(RhythmPatternDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _RhythmBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeRhythmPattern,
        latest: store.latestRhythmPattern,
        start: (seed, tier) => store.startRhythmPattern(
          seed: seed,
          tier: RhythmPatternTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveRhythmPattern(session, action, activeMs: elapsed),
        saveTime: store.saveRhythmPatternTime,
        discard: store.discardRhythmPattern,
      ),
    );
  }
}

/// Spoken form of a measure: hit or rest on each subdivision.
String measureText(AppLocalizations copy, Measure measure, int slots) => [
  for (var slot = 0; slot < slots; slot++)
    hit(measure, slot) ? copy.rhythmPatternHit : copy.rhythmPatternRest,
].join(' ');

class _RhythmBoard extends StatelessWidget {
  const _RhythmBoard(this.run, this.submit);

  final RhythmPatternRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    final spoken = [
      for (final (index, measure) in puzzle.row.indexed)
        copy.rhythmPatternMeasure(
          index + 1,
          index == puzzle.blank
              ? copy.colorPatternBlank
              : measureText(copy, measure, puzzle.slots),
        ),
    ].join('; ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.rhythmPatternPrompt
              : run.correct
              ? copy.colorPatternCorrect
              : copy.colorPatternIncorrect,
        ),
        const SizedBox(height: 8),
        Semantics(
          container: true,
          label: spoken,
          excludeSemantics: true,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (index, measure) in puzzle.row.indexed)
                _MeasureStrip(
                  measure: measure,
                  slots: puzzle.slots,
                  hidden: index == puzzle.blank && !run.reviewing,
                  highlight: index == puzzle.blank,
                  colors: colors,
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final (index, choice) in puzzle.choices.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Choice(
              run: run,
              index: index,
              measure: choice,
              submit: submit,
            ),
          ),
        if (run.reviewing) ...[
          const SizedBox(height: 4),
          Text(
            copy.rhythmPatternAnswer(
              measureText(copy, puzzle.answer, puzzle.slots),
            ),
          ),
        ],
      ],
    );
  }
}

class _MeasureStrip extends StatelessWidget {
  const _MeasureStrip({
    required this.measure,
    required this.slots,
    required this.hidden,
    required this.highlight,
    required this.colors,
  });

  final Measure measure;
  final int slots;
  final bool hidden;
  final bool highlight;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(
      color: colors.surfaceContainerLow,
      border: Border.all(
        color: highlight ? colors.primary : colors.outlineVariant,
        width: highlight ? 2.5 : 1,
      ),
      borderRadius: BorderRadius.circular(8),
    ),
    child: hidden
        ? SizedBox(
            width: slots * 16.0,
            height: 18,
            child: Center(
              child: Text('?', style: Theme.of(context).textTheme.titleMedium),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var slot = 0; slot < slots; slot++)
                Container(
                  width: 12,
                  height: slot % 2 == 0 || slots == 4 ? 18 : 12,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: hit(measure, slot) ? colors.primary : null,
                    border: Border.all(color: colors.outline),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
            ],
          ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.run,
    required this.index,
    required this.measure,
    required this.submit,
  });

  final RhythmPatternRun run;
  final int index;
  final Measure measure;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final action = RhythmPatternRun.answerAction(index);
    final isAnswer = run.reviewing && index == run.puzzle.answerIndex;
    final isWrong = run.reviewing && index == run.selected && !isAnswer;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 52),
        alignment: AlignmentDirectional.centerStart,
        backgroundColor: isAnswer
            ? colors.primaryContainer
            : isWrong
            ? colors.errorContainer
            : null,
      ),
      onPressed: run.canApply(action) ? () => submit(action) : null,
      child: Semantics(
        excludeSemantics: true,
        label: copy.colorRushOption(
          index + 1,
          measureText(copy, measure, run.puzzle.slots),
        ),
        child: Row(
          children: [
            Text('${index + 1}.'),
            const SizedBox(width: 10),
            _MeasureStrip(
              measure: measure,
              slots: run.puzzle.slots,
              hidden: false,
              highlight: false,
              colors: colors,
            ),
          ],
        ),
      ),
    );
  }
}

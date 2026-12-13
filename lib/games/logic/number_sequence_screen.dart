import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_run.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import 'number_sequence_rules.dart';
import 'number_sequence_session.dart';

class NumberSequenceScreen extends StatelessWidget {
  const NumberSequenceScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NumberSequenceStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      NumberSequenceRun,
      NumberSequenceSession,
      NumberSequenceConflict
    >(
      initialSeed: initialSeed,
      title: copy.numberSequenceTitle,
      introduction: copy.numberSequenceIntro,
      resultTitle: copy.numberSequenceResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = NumberSequenceTier.values[index];
        return copy.numberSequenceScope(tier.rounds, tier.rules.length);
      },
      practice: () => NumberSequenceRun(const NumberSequenceDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeNumberSequence,
        latest: store.latestNumberSequence,
        start: (seed, tier) => store.startNumberSequence(
          seed: seed,
          tier: NumberSequenceTier.values[tier],
        ),
        save: (session, action, activeMs) =>
            store.saveNumberSequence(session, action, activeMs: activeMs),
        saveTime: store.saveNumberSequenceTime,
        discard: store.discardNumberSequence,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  ChoiceRun<NumberPuzzle> run,
  ValueChanged<String>? answer,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  return [
    ChoiceHeading(copy.numberSequencePrompt),
    const SizedBox(height: 8),
    Text(copy.numberSequenceRule(puzzle.rule.name)),
    const SizedBox(height: 16),
    Semantics(
      label: copy.numberSequenceShown(puzzle.terms.join(', ')),
      excludeSemantics: true,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final term in [
            ...puzzle.terms.map((value) => value.toString()),
            '?',
          ])
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Text(
                  term,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
    const SizedBox(height: 20),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (index, value) in puzzle.choices.indexed)
          ChoiceMark(
            reviewing: run.reviewing,
            answer: index == puzzle.answerIndex,
            chosen: index == run.selected,
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(minimumSize: const Size(76, 52)),
              onPressed: answer == null ? null : () => answer(index.toString()),
              child: Text(value.toString()),
            ),
          ),
      ],
    ),
    if (run.reviewing) ...[
      const SizedBox(height: 16),
      Semantics(
        liveRegion: true,
        child: Text(
          run.correct
              ? copy.numberSequenceRight(puzzle.answer)
              : copy.numberSequenceFeedback(
                  puzzle.choices[run.selected!],
                  puzzle.answer,
                ),
        ),
      ),
      const SizedBox(height: 8),
      Text(copy.numberSequenceExplanation(_calculation(puzzle))),
    ],
  ];
}

String _calculation(NumberPuzzle puzzle) => [
  puzzle.base.toString(),
  if (puzzle.multiplier != 1) '× ${puzzle.multiplier}',
  if (puzzle.adjustment > 0) '+ ${puzzle.adjustment}',
  if (puzzle.adjustment < 0) '− ${puzzle.adjustment.abs()}',
  '= ${puzzle.answer}',
].join(' ');

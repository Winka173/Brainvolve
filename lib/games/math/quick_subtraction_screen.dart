import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import 'quick_subtraction_rules.dart';
import 'quick_subtraction_session.dart';

class QuickSubtractionScreen extends StatelessWidget {
  const QuickSubtractionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SubtractionStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SubtractionRun,
      SubtractionSession,
      SubtractionConflict
    >(
      initialSeed: initialSeed,
      title: copy.subtractionTitle,
      introduction: copy.subtractionIntro,
      resultTitle: copy.subtractionResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SubtractionTier.values[index];
        return copy.subtractionScope(
          tier.rounds,
          tier.magnitude,
          tier.negativeQuestions,
        );
      },
      practice: () => SubtractionRun(const SubtractionDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeSubtraction,
        latest: store.latestSubtraction,
        start: (seed, tier) => store.startSubtraction(
          seed: seed,
          tier: SubtractionTier.values[tier],
        ),
        save: (previous, action, elapsed) =>
            store.saveSubtraction(previous, action, activeMs: elapsed),
        saveTime: store.saveSubtractionTime,
        discard: store.discardSubtraction,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  SubtractionRun run,
  ValueChanged<String>? choose,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final colors = Theme.of(context).colorScheme;
  final text = Theme.of(context).textTheme;
  final prompt = copy.subtractionEquation(puzzle.left, puzzle.right);
  final solution = '${puzzle.left} − ${puzzle.right} = ${puzzle.answer}';
  return [
    ChoiceHeading(copy.subtractionPrompt),
    const SizedBox(height: 12),
    Semantics(
      label: prompt,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
          child: Text(
            '${puzzle.left} − ${puzzle.right}',
            textAlign: TextAlign.center,
            style: text.headlineMedium?.copyWith(
              color: colors.onPrimaryContainer,
            ),
          ),
        ),
      ),
    ),
    const SizedBox(height: 16),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (index, answer) in puzzle.choices.indexed)
          ChoiceMark(
            reviewing: run.reviewing,
            answer: index == puzzle.answerIndex,
            chosen: index == run.selected,
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(minimumSize: const Size(80, 52)),
              onPressed: choose == null ? null : () => choose(index.toString()),
              child: Text(answer.toString()),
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
              ? copy.subtractionRight(solution)
              : copy.subtractionReview(puzzle.choices[run.selected!], solution),
        ),
      ),
      if (puzzle.answer < 0) ...[
        const SizedBox(height: 6),
        Text(copy.subtractionNegative),
      ] else if (puzzle.borrows > 0) ...[
        const SizedBox(height: 6),
        Text(copy.subtractionBorrow(puzzle.borrows)),
      ],
    ],
  ];
}

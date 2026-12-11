import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../speed/flash_compare_screen.dart';
import 'pattern_sorting_rules.dart';
import 'pattern_sorting_session.dart';

class PatternSortingScreen extends StatelessWidget {
  const PatternSortingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PatternSortingStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      PatternSortingRun,
      PatternSortingSession,
      PatternSortingConflict
    >(
      initialSeed: initialSeed,
      title: copy.patternSortingTitle,
      introduction: copy.patternSortingIntro,
      resultTitle: copy.patternSortingResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = PatternSortingTier.values[index];
        return copy.patternSortingScope(tier.rounds, tier.cards, tier.groups);
      },
      practice: () => PatternSortingRun(PatternSortingDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _SortingBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activePatternSorting,
        latest: store.latestPatternSorting,
        start: (seed, tier) => store.startPatternSorting(
          seed: seed,
          tier: PatternSortingTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.savePatternSorting(session, action, activeMs: elapsed),
        saveTime: store.savePatternSortingTime,
        discard: store.discardPatternSorting,
      ),
    );
  }
}

String groupName(AppLocalizations copy, int label) =>
    label == 0 ? copy.patternSortingUnsorted : copy.patternSortingGroup(label);

class _SortingBoard extends StatelessWidget {
  const _SortingBoard(this.run, this.submit);

  final PatternSortingRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.patternSortingPrompt(puzzle.groups)
              : run.correct
              ? copy.patternSortingCorrect
              : copy.patternSortingIncorrect,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (final (index, card) in puzzle.cards.indexed)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  side: BorderSide(
                    color: run.labels[index] == 0
                        ? colors.outlineVariant
                        : colors.primary,
                    width: run.labels[index] == 0 ? 1 : 2,
                  ),
                ),
                onPressed: run.reviewing
                    ? null
                    : perform(PatternSortingRun.moveAction(index)),
                child: Semantics(
                  excludeSemantics: true,
                  label: copy.patternSortingCard(
                    index + 1,
                    cardName(copy, card),
                    groupName(copy, run.labels[index]),
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 56,
                        height: 60,
                        child: FittedBox(child: FlashCardView(card)),
                      ),
                      Text(
                        run.labels[index] == 0 ? '–' : '${run.labels[index]}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (run.reviewing && !run.correct)
          Text(
            copy.patternSortingReview(switch (puzzle.attribute) {
              FlashAttribute.shape => copy.patternSortingBySymbol,
              FlashAttribute.colour => copy.patternSortingByColour,
              FlashAttribute.count => copy.patternSortingByCount,
            }),
          )
        else if (!run.reviewing) ...[
          Text(copy.patternSortingHelp(puzzle.groups)),
          if (run.exhausted) Text(copy.spatialGridLimit),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: perform(PatternSortingRun.clearAction),
              child: Text(copy.patternSortingClear),
            ),
          ),
          FilledButton(
            onPressed: perform(PatternSortingRun.checkAction),
            child: Text(copy.patternSortingCheck),
          ),
        ],
      ],
    );
  }
}

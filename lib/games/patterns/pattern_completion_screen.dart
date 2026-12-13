import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import '../speed/color_rush_screen.dart';
import 'pattern_completion_rules.dart';
import 'pattern_completion_session.dart';

class PatternCompletionScreen extends StatelessWidget {
  const PatternCompletionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final PatternCompletionStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      PatternCompletionRun,
      PatternCompletionSession,
      PatternCompletionConflict
    >(
      initialSeed: initialSeed,
      title: copy.patternCompletionTitle,
      introduction: copy.patternCompletionIntro,
      resultTitle: copy.patternCompletionResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = PatternCompletionTier.values[index];
        return copy.patternCompletionScope(tier.rounds, tier.size, tier.period);
      },
      practice: () => PatternCompletionRun(PatternCompletionDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _CompletionBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activePatternCompletion,
        latest: store.latestPatternCompletion,
        start: (seed, tier) => store.startPatternCompletion(
          seed: seed,
          tier: PatternCompletionTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.savePatternCompletion(session, action, activeMs: elapsed),
        saveTime: store.savePatternCompletionTime,
        discard: store.discardPatternCompletion,
      ),
    );
  }
}

String patchText(AppLocalizations copy, Patch patch) =>
    patch.map((token) => categoryName(copy, token)).join(', ');

class _CompletionBoard extends StatelessWidget {
  const _CompletionBoard(this.run, this.submit);

  final PatternCompletionRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    final n = puzzle.size;
    final rows = [
      for (var r = 0; r < n; r++)
        copy.patternCompletionRowText(
          r + 1,
          [
            for (var c = 0; c < n; c++)
              puzzle.inHole(r, c)
                  ? copy.colorPatternBlank
                  : categoryName(copy, puzzle.grid[r * n + c]),
          ].join(', '),
        ),
    ].join('; ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.patternCompletionPrompt
              : run.correct
              ? copy.colorPatternCorrect
              : copy.colorPatternIncorrect,
        ),
        const SizedBox(height: 8),
        Center(
          child: Semantics(
            container: true,
            label: rows,
            excludeSemantics: true,
            child: Column(
              children: [
                for (var r = 0; r < n; r++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var c = 0; c < n; c++)
                        Container(
                          width: 40,
                          height: 40,
                          margin: const EdgeInsets.all(1.5),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerLow,
                            border: Border.all(
                              color: puzzle.inHole(r, c)
                                  ? colors.primary
                                  : colors.outlineVariant,
                              width: puzzle.inHole(r, c) ? 2.5 : 1,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: puzzle.inHole(r, c) && !run.reviewing
                              ? const Text('?')
                              : RushToken(puzzle.grid[r * n + c], size: 26),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final (index, patch) in puzzle.choices.indexed)
              ChoiceMark(
                reviewing: run.reviewing,
                answer: index == puzzle.answerIndex,
                chosen: index == run.selected,
                child: _Choice(
                  run: run,
                  index: index,
                  patch: patch,
                  submit: submit,
                ),
              ),
          ],
        ),
        if (run.reviewing) ...[
          const SizedBox(height: 8),
          Text(copy.shapeTransformationAnswer(puzzle.answerIndex + 1)),
        ],
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.run,
    required this.index,
    required this.patch,
    required this.submit,
  });

  final PatternCompletionRun run;
  final int index;
  final Patch patch;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final action = PatternCompletionRun.answerAction(index);
    final isAnswer = run.reviewing && index == run.puzzle.answerIndex;
    final isWrong = run.reviewing && index == run.selected && !isAnswer;
    final title = copy.shapeTransformationOption(index + 1);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: isAnswer
            ? colors.primaryContainer
            : isWrong
            ? colors.errorContainer
            : null,
      ),
      onPressed: run.canApply(action) ? () => submit(action) : null,
      child: Semantics(
        excludeSemantics: true,
        label: copy.patternCompletionChoice(title, patchText(copy, patch)),
        child: Column(
          children: [
            Text(title),
            const SizedBox(height: 4),
            for (var r = 0; r < 2; r++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var c = 0; c < 2; c++)
                    Padding(
                      padding: const EdgeInsets.all(2),
                      child: RushToken(patch[r * 2 + c], size: 26),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

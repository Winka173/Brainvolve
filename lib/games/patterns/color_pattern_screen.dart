import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import '../speed/color_rush_screen.dart';
import 'color_pattern_rules.dart';
import 'color_pattern_session.dart';

class ColorPatternScreen extends StatelessWidget {
  const ColorPatternScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ColorPatternStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ColorPatternRun,
      ColorPatternSession,
      ColorPatternConflict
    >(
      initialSeed: initialSeed,
      title: copy.colorPatternTitle,
      introduction: copy.colorPatternIntro,
      resultTitle: copy.colorPatternResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ColorPatternTier.values[index];
        return copy.colorPatternScope(tier.rounds, tier.length, tier.maxUnit);
      },
      practice: () => ColorPatternRun(ColorPatternDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _PatternBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeColorPattern,
        latest: store.latestColorPattern,
        start: (seed, tier) => store.startColorPattern(
          seed: seed,
          tier: ColorPatternTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveColorPattern(session, action, activeMs: elapsed),
        saveTime: store.saveColorPatternTime,
        discard: store.discardColorPattern,
      ),
    );
  }
}

class _PatternBoard extends StatelessWidget {
  const _PatternBoard(this.run, this.submit);

  final ColorPatternRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    final names = [
      for (final (index, token) in puzzle.row.indexed)
        index == puzzle.blank
            ? copy.colorPatternBlank
            : categoryName(copy, token),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.colorPatternPrompt
              : run.correct
              ? copy.colorPatternCorrect
              : copy.colorPatternIncorrect,
        ),
        const SizedBox(height: 8),
        Semantics(
          container: true,
          label: copy.colorPatternRow(names.join(', ')),
          excludeSemantics: true,
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              for (final (index, token) in puzzle.row.indexed)
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    border: Border.all(
                      color: index == puzzle.blank
                          ? colors.primary
                          : colors.outlineVariant,
                      width: index == puzzle.blank ? 2.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: index == puzzle.blank && !run.reviewing
                      ? Text('?', style: Theme.of(context).textTheme.titleLarge)
                      : RushToken(token, size: 32),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final (index, choice) in puzzle.choices.indexed)
          ChoiceMark(
            reviewing: run.reviewing,
            answer: index == puzzle.answerIndex,
            chosen: index == run.selected,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _Choice(
                run: run,
                index: index,
                choice: choice,
                submit: submit,
              ),
            ),
          ),
        if (run.reviewing) ...[
          const SizedBox(height: 8),
          Text(copy.colorPatternAnswer(categoryName(copy, puzzle.answer))),
        ],
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.run,
    required this.index,
    required this.choice,
    required this.submit,
  });

  final ColorPatternRun run;
  final int index;
  final RushCategory choice;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final action = ColorPatternRun.answerAction(index);
    final isAnswer = run.reviewing && index == run.puzzle.answerIndex;
    final isWrong = run.reviewing && index == run.selected && !isAnswer;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 56),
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
        label: copy.colorRushOption(index + 1, categoryName(copy, choice)),
        child: Row(
          children: [
            RushToken(choice, size: 30),
            const SizedBox(width: 10),
            Expanded(child: Text(categoryName(copy, choice))),
          ],
        ),
      ),
    );
  }
}

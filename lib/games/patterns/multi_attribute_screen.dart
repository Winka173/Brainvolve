import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import '../speed/flash_compare_screen.dart';
import 'multi_attribute_rules.dart';
import 'multi_attribute_session.dart';

class MultiAttributeScreen extends StatelessWidget {
  const MultiAttributeScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MultiAttributeStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MultiAttributeRun,
      MultiAttributeSession,
      MultiAttributeConflict
    >(
      initialSeed: initialSeed,
      title: copy.multiAttributeTitle,
      introduction: copy.multiAttributeIntro,
      resultTitle: copy.multiAttributeResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = MultiAttributeTier.values[index];
        return copy.multiAttributeScope(tier.rounds, tier.length, tier.varying);
      },
      practice: () => MultiAttributeRun(MultiAttributeDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _AttributeBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeMultiAttribute,
        latest: store.latestMultiAttribute,
        start: (seed, tier) => store.startMultiAttribute(
          seed: seed,
          tier: MultiAttributeTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMultiAttribute(session, action, activeMs: elapsed),
        saveTime: store.saveMultiAttributeTime,
        discard: store.discardMultiAttribute,
      ),
    );
  }
}

class _AttributeBoard extends StatelessWidget {
  const _AttributeBoard(this.run, this.submit);

  final MultiAttributeRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    final spoken = [
      for (final (i, card) in puzzle.row.indexed)
        copy.multiAttributeCard(
          i + 1,
          i == puzzle.gap ? copy.colorPatternBlank : cardName(copy, card),
        ),
    ].join('; ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.multiAttributePrompt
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
            spacing: 4,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: [
              for (final (i, card) in puzzle.row.indexed)
                i == puzzle.gap && !run.reviewing
                    ? Container(
                        width: 50,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border.all(color: colors.primary, width: 2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text('?'),
                      )
                    : SizedBox(
                        width: 50,
                        height: 54,
                        child: FittedBox(child: FlashCardView(card)),
                      ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final (index, card) in puzzle.choices.indexed)
              ChoiceMark(
                reviewing: run.reviewing,
                answer: index == puzzle.answerIndex,
                chosen: index == run.selected,
                child: _Choice(
                  run: run,
                  index: index,
                  card: card,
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
    required this.card,
    required this.submit,
  });

  final MultiAttributeRun run;
  final int index;
  final FlashCard card;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final action = MultiAttributeRun.answerAction(index);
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
        label: '$title. ${cardName(copy, card)}',
        child: Column(
          children: [
            Text(title),
            const SizedBox(height: 4),
            SizedBox(
              width: 56,
              height: 60,
              child: FittedBox(child: FlashCardView(card)),
            ),
          ],
        ),
      ),
    );
  }
}

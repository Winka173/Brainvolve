import 'package:flutter/material.dart';

import '../framework/answer_feedback.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'language_choice.dart';
import 'reading_sprint_rules.dart';
import 'reading_sprint_session.dart';

class ReadingSprintScreen extends StatelessWidget {
  const ReadingSprintScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ReadingSprintStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ReadingSprintRun,
      ReadingSprintSession,
      ReadingSprintConflict
    >(
      initialSeed: initialSeed,
      title: copy.readingSprintTitle,
      introduction: copy.readingSprintIntro,
      resultTitle: copy.readingSprintResult,
      resultSummary: (copy, run) =>
          copy.readingSprintSummary(run.totalCorrect, run.roundCount),
      resultDetail: (copy, run, activeMs) =>
          activeMs == null || run.roundCount == 0
          ? null
          : copy.readingSprintSpeed(activeMs / 1000 / run.roundCount),
      tierDescription: (index) {
        final tier = ReadingSprintTier.values[index];
        return copy.readingSprintScope(tier.rounds, tier.choices);
      },
      practice: ReadingSprintRun.practice,
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey('${run.language}-${run.round}'),
          run: run,
          send: act,
          builder: (context, submit) => run.language == null
              ? ContentLanguagePicker(onPick: (l) => submit(l.action))
              : _ReadingBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeReadingSprint,
        latest: store.latestReadingSprint,
        start: (seed, tier) => store.startReadingSprint(
          seed: seed,
          tier: ReadingSprintTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveReadingSprint(session, action, activeMs: elapsed),
        saveTime: store.saveReadingSprintTime,
        discard: store.discardReadingSprint,
      ),
    );
  }
}

class _ReadingBoard extends StatelessWidget {
  const _ReadingBoard(this.run, this.submit);

  final ReadingSprintRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final question = run.puzzle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.readingSprintPrompt
              : run.correct
              ? copy.languageChoiceCorrect
              : copy.languageChoiceIncorrect,
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: colors.outlineVariant),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            copy.readingSprintPassage(question.item.passage),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        const SizedBox(height: 10),
        Semantics(
          container: true,
          label: copy.languageWord(question.item.question),
          excludeSemantics: true,
          child: Text(
            question.item.question,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 12),
        for (final (i, choice) in question.choices.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ChoiceMark(
              reviewing: run.reviewing,
              answer: i == question.answerIndex,
              chosen: i == run.selected,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  backgroundColor: run.reviewing && i == question.answerIndex
                      ? colors.primaryContainer
                      : run.reviewing && i == run.selected
                      ? colors.errorContainer
                      : null,
                  disabledBackgroundColor:
                      run.reviewing && i == question.answerIndex
                      ? colors.primaryContainer
                      : run.reviewing && i == run.selected
                      ? colors.errorContainer
                      : null,
                ),
                onPressed: run.canApply(LanguageChoiceRun.answerAction(i))
                    ? () => submit(LanguageChoiceRun.answerAction(i))
                    : null,
                child: Text('${i + 1}. $choice', textAlign: TextAlign.center),
              ),
            ),
          ),
        if (run.reviewing) Text(copy.readingSprintAnswer(question.item.answer)),
      ],
    );
  }
}

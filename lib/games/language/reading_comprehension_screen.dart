import 'package:flutter/material.dart';

import '../framework/answer_feedback.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'language_choice.dart';
import 'reading_comprehension_rules.dart';
import 'reading_comprehension_session.dart';

class ReadingComprehensionScreen extends StatelessWidget {
  const ReadingComprehensionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ReadingComprehensionStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ReadingComprehensionRun,
      ReadingComprehensionSession,
      ReadingComprehensionConflict
    >(
      initialSeed: initialSeed,
      title: copy.readingComprehensionTitle,
      introduction: copy.readingComprehensionIntro,
      resultTitle: copy.readingComprehensionResult,
      resultSummary: (copy, run) =>
          copy.readingComprehensionSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ReadingComprehensionTier.values[index];
        return copy.readingComprehensionScope(tier.rounds, tier.choices);
      },
      practice: ReadingComprehensionRun.practice,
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
        active: store.activeReadingComprehension,
        latest: store.latestReadingComprehension,
        start: (seed, tier) => store.startReadingComprehension(
          seed: seed,
          tier: ReadingComprehensionTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveReadingComprehension(session, action, activeMs: elapsed),
        saveTime: store.saveReadingComprehensionTime,
        discard: store.discardReadingComprehension,
      ),
    );
  }
}

class _ReadingBoard extends StatelessWidget {
  const _ReadingBoard(this.run, this.submit);

  final ReadingComprehensionRun run;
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
              ? copy.readingComprehensionPrompt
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
            copy.readingComprehensionPassage(question.item.passage),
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
        if (run.reviewing)
          Text(copy.readingComprehensionAnswer(question.item.evidence)),
      ],
    );
  }
}

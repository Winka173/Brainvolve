import 'package:flutter/material.dart';

import '../framework/answer_feedback.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'language_choice.dart';
import 'word_categories_rules.dart';
import 'word_categories_session.dart';

class WordCategoriesScreen extends StatelessWidget {
  const WordCategoriesScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final WordCategoriesStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      WordCategoriesRun,
      WordCategoriesSession,
      WordCategoriesConflict
    >(
      initialSeed: initialSeed,
      title: copy.wordCategoriesTitle,
      introduction: copy.wordCategoriesIntro,
      resultTitle: copy.wordCategoriesResult,
      resultSummary: (copy, run) =>
          copy.wordCategoriesSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = WordCategoriesTier.values[index];
        return copy.wordCategoriesScope(tier.rounds, tier.choices);
      },
      practice: WordCategoriesRun.practice,
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey('${run.language}-${run.round}'),
          run: run,
          send: act,
          builder: (context, submit) => run.language == null
              ? ContentLanguagePicker(onPick: (l) => submit(l.action))
              : _CategoryBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeWordCategories,
        latest: store.latestWordCategories,
        start: (seed, tier) => store.startWordCategories(
          seed: seed,
          tier: WordCategoriesTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveWordCategories(session, action, activeMs: elapsed),
        saveTime: store.saveWordCategoriesTime,
        discard: store.discardWordCategories,
      ),
    );
  }
}

class _CategoryBoard extends StatelessWidget {
  const _CategoryBoard(this.run, this.submit);

  final WordCategoriesRun run;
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
              ? copy.wordCategoriesPrompt
              : run.correct
              ? copy.languageChoiceCorrect
              : copy.languageChoiceIncorrect,
        ),
        const SizedBox(height: 8),
        Semantics(
          container: true,
          label: copy.languageWord(question.item.sentence),
          excludeSemantics: true,
          child: Text(
            question.item.sentence,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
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
          Text(copy.wordCategoriesAnswer(question.item.answer)),
      ],
    );
  }
}

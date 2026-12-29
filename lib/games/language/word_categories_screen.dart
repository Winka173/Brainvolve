import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'language_pick.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  WordCategoriesRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return languagePick(
    context,
    run,
    act,
    prompt: copy.wordCategoriesPrompt,
    question: () {
      final question = run.puzzle;
      return (
        shown: question.item.sentence,
        solved: null,
        choices: question.choices,
        answer: question.answerIndex,
        why: copy.wordCategoriesAnswer(question.item.answer),
      );
    },
  );
}

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'language_pick.dart';
import 'word_association_rules.dart';
import 'word_association_session.dart';

class WordAssociationScreen extends StatelessWidget {
  const WordAssociationScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final WordAssociationStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      WordAssociationRun,
      WordAssociationSession,
      WordAssociationConflict
    >(
      initialSeed: initialSeed,
      title: copy.wordAssociationTitle,
      introduction: copy.wordAssociationIntro,
      resultTitle: copy.wordAssociationResult,
      resultSummary: (copy, run) =>
          copy.wordAssociationSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = WordAssociationTier.values[index];
        return copy.wordAssociationScope(tier.rounds, tier.choices);
      },
      practice: WordAssociationRun.practice,
      playRound: _play,
      actions: (
        active: store.activeWordAssociation,
        latest: store.latestWordAssociation,
        start: (seed, tier) => store.startWordAssociation(
          seed: seed,
          tier: WordAssociationTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveWordAssociation(session, action, activeMs: elapsed),
        saveTime: store.saveWordAssociationTime,
        discard: store.discardWordAssociation,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  WordAssociationRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return languagePick(
    context,
    run,
    act,
    prompt: copy.wordAssociationPrompt,
    question: () {
      final question = run.puzzle;
      return (
        shown: copy.wordAssociationQuestion(
          question.fact.word,
          question.fact.phrase,
        ),
        solved: null,
        choices: question.choices,
        answer: question.answerIndex,
        why: copy.wordAssociationAnswer(
          question.fact.word,
          question.fact.phrase,
          question.fact.answer,
        ),
      );
    },
  );
}

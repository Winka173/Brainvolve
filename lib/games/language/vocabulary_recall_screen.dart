import 'package:flutter/material.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'vocabulary_recall_rules.dart';
import 'vocabulary_recall_session.dart';
import 'word_answer_round.dart';

class VocabularyRecallScreen extends StatelessWidget {
  const VocabularyRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final VocabularyRecallStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      VocabularyRecallRun,
      VocabularyRecallSession,
      VocabularyRecallConflict
    >(
      initialSeed: initialSeed,
      title: copy.vocabularyRecallTitle,
      introduction: copy.vocabularyRecallIntro,
      resultTitle: copy.vocabularyRecallResult,
      resultSummary: (copy, run) =>
          copy.vocabularyRecallSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = VocabularyRecallTier.values[index];
        return copy.vocabularyRecallScope(tier.rounds, tier.choices);
      },
      practice: VocabularyRecallRun.practice,
      playRound: (context, run, act) => run.language == null
          ? contentLanguageRound(context, act)
          : wordAnswerRound(
              context,
              run,
              act,
              title: copy.vocabularyRecallPrompt,
              sentence: run.puzzle.item.sentence,
              choices: run.puzzle.choices,
              answerIndex: run.puzzle.answerIndex,
              answer: run.puzzle.item.answer,
              reveal: copy.vocabularyRecallAnswer,
            ),
      actions: (
        active: store.activeVocabularyRecall,
        latest: store.latestVocabularyRecall,
        start: (seed, tier) => store.startVocabularyRecall(
          seed: seed,
          tier: VocabularyRecallTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveVocabularyRecall(session, action, activeMs: elapsed),
        saveTime: store.saveVocabularyRecallTime,
        discard: store.discardVocabularyRecall,
      ),
    );
  }
}

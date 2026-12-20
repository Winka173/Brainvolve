import 'package:flutter/material.dart';

import '../framework/answer_feedback.dart';
import '../framework/board_kit.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'language_choice.dart';
import 'vocabulary_recall_rules.dart';
import 'vocabulary_recall_session.dart';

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
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey('${run.language}-${run.round}'),
          run: run,
          send: act,
          builder: (context, submit) => run.language == null
              ? ContentLanguagePicker(onPick: (l) => submit(l.action))
              : _DefinitionBoard(run, submit),
        ),
      ],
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

class _DefinitionBoard extends StatelessWidget {
  const _DefinitionBoard(this.run, this.submit);

  final VocabularyRecallRun run;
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
              ? copy.vocabularyRecallPrompt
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
        if (!run.reviewing)
          TypedAnswerField(
            key: ValueKey(run.round),
            answer: question.item.answer,
            submit: submit,
          ),
        if (run.reviewing)
          Text(copy.vocabularyRecallAnswer(question.item.answer)),
        if (run.reviewing) ...[
          const SizedBox(height: 8),
          LetterTiles(word: question.item.answer, correct: run.correct),
        ],
      ],
    );
  }
}

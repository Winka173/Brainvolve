import 'package:flutter/material.dart';

import '../framework/answer_feedback.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'language_choice.dart';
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
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey('${run.language}-${run.round}'),
          run: run,
          send: act,
          builder: (context, submit) => run.language == null
              ? ContentLanguagePicker(onPick: (l) => submit(l.action))
              : _AssociationBoard(run, submit),
        ),
      ],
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

class _AssociationBoard extends StatelessWidget {
  const _AssociationBoard(this.run, this.submit);

  final WordAssociationRun run;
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
              ? copy.wordAssociationPrompt
              : run.correct
              ? copy.languageChoiceCorrect
              : copy.languageChoiceIncorrect,
        ),
        const SizedBox(height: 8),
        Semantics(
          container: true,
          label: copy.languageWord(question.fact.word),
          excludeSemantics: true,
          child: Text(
            copy.wordAssociationQuestion(
              question.fact.word,
              question.fact.phrase,
            ),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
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
          Text(
            copy.wordAssociationAnswer(
              question.fact.word,
              question.fact.phrase,
              question.fact.answer,
            ),
          ),
      ],
    );
  }
}

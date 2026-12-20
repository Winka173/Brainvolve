import 'package:flutter/material.dart';

import '../framework/answer_feedback.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'language_choice.dart';
import 'context_clues_rules.dart';
import 'context_clues_session.dart';

class ContextCluesScreen extends StatelessWidget {
  const ContextCluesScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ContextCluesStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ContextCluesRun,
      ContextCluesSession,
      ContextCluesConflict
    >(
      initialSeed: initialSeed,
      title: copy.contextCluesTitle,
      introduction: copy.contextCluesIntro,
      resultTitle: copy.contextCluesResult,
      resultSummary: (copy, run) =>
          copy.contextCluesSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ContextCluesTier.values[index];
        return copy.contextCluesScope(tier.rounds, tier.choices);
      },
      practice: ContextCluesRun.practice,
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey('${run.language}-${run.round}'),
          run: run,
          send: act,
          builder: (context, submit) => run.language == null
              ? ContentLanguagePicker(onPick: (l) => submit(l.action))
              : _ClueBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeContextClues,
        latest: store.latestContextClues,
        start: (seed, tier) => store.startContextClues(
          seed: seed,
          tier: ContextCluesTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveContextClues(session, action, activeMs: elapsed),
        saveTime: store.saveContextCluesTime,
        discard: store.discardContextClues,
      ),
    );
  }
}

class _ClueBoard extends StatelessWidget {
  const _ClueBoard(this.run, this.submit);

  final ContextCluesRun run;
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
              ? copy.contextCluesPrompt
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
        if (run.reviewing) Text(copy.contextCluesAnswer(question.item.answer)),
      ],
    );
  }
}

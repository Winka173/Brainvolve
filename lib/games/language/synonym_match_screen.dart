import 'package:flutter/material.dart';

import '../framework/answer_feedback.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'language_choice.dart';
import 'synonym_match_rules.dart';
import 'synonym_match_session.dart';

class SynonymMatchScreen extends StatelessWidget {
  const SynonymMatchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SynonymMatchStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SynonymMatchRun,
      SynonymMatchSession,
      SynonymMatchConflict
    >(
      initialSeed: initialSeed,
      title: copy.synonymMatchTitle,
      introduction: copy.synonymMatchIntro,
      resultTitle: copy.synonymMatchResult,
      resultSummary: (copy, run) =>
          copy.synonymMatchSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SynonymMatchTier.values[index];
        return copy.synonymMatchScope(tier.rounds, tier.choices);
      },
      practice: SynonymMatchRun.practice,
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey('${run.language}-${run.round}'),
          run: run,
          send: act,
          builder: (context, submit) => run.language == null
              ? ContentLanguagePicker(onPick: (l) => submit(l.action))
              : _SynonymBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeSynonymMatch,
        latest: store.latestSynonymMatch,
        start: (seed, tier) => store.startSynonymMatch(
          seed: seed,
          tier: SynonymMatchTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveSynonymMatch(session, action, activeMs: elapsed),
        saveTime: store.saveSynonymMatchTime,
        discard: store.discardSynonymMatch,
      ),
    );
  }
}

class _SynonymBoard extends StatelessWidget {
  const _SynonymBoard(this.run, this.submit);

  final SynonymMatchRun run;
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
              ? copy.synonymMatchPrompt
              : run.correct
              ? copy.languageChoiceCorrect
              : copy.languageChoiceIncorrect,
        ),
        const SizedBox(height: 8),
        Semantics(
          container: true,
          label: copy.languageWord(question.word),
          excludeSemantics: true,
          child: Text(
            question.word,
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
          Text(copy.synonymMatchAnswer(question.word, question.answer)),
      ],
    );
  }
}

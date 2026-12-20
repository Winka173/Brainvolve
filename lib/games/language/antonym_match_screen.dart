import 'package:flutter/material.dart';

import '../framework/answer_feedback.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'language_choice.dart';
import 'antonym_match_rules.dart';
import 'antonym_match_session.dart';

class AntonymMatchScreen extends StatelessWidget {
  const AntonymMatchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final AntonymMatchStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      AntonymMatchRun,
      AntonymMatchSession,
      AntonymMatchConflict
    >(
      initialSeed: initialSeed,
      title: copy.antonymMatchTitle,
      introduction: copy.antonymMatchIntro,
      resultTitle: copy.antonymMatchResult,
      resultSummary: (copy, run) =>
          copy.antonymMatchSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = AntonymMatchTier.values[index];
        return copy.antonymMatchScope(tier.rounds, tier.choices);
      },
      practice: AntonymMatchRun.practice,
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey('${run.language}-${run.round}'),
          run: run,
          send: act,
          builder: (context, submit) => run.language == null
              ? ContentLanguagePicker(onPick: (l) => submit(l.action))
              : _AntonymBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeAntonymMatch,
        latest: store.latestAntonymMatch,
        start: (seed, tier) => store.startAntonymMatch(
          seed: seed,
          tier: AntonymMatchTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveAntonymMatch(session, action, activeMs: elapsed),
        saveTime: store.saveAntonymMatchTime,
        discard: store.discardAntonymMatch,
      ),
    );
  }
}

class _AntonymBoard extends StatelessWidget {
  const _AntonymBoard(this.run, this.submit);

  final AntonymMatchRun run;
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
              ? copy.antonymMatchPrompt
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
          Text(copy.antonymMatchAnswer(question.word, question.answer)),
      ],
    );
  }
}

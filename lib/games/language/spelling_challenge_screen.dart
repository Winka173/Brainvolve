import 'package:flutter/material.dart';

import '../framework/answer_feedback.dart';
import '../framework/board_kit.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'language_choice.dart';
import 'spelling_challenge_rules.dart';
import 'spelling_challenge_session.dart';

class SpellingChallengeScreen extends StatelessWidget {
  const SpellingChallengeScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SpellingChallengeStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SpellingChallengeRun,
      SpellingChallengeSession,
      SpellingChallengeConflict
    >(
      initialSeed: initialSeed,
      title: copy.spellingChallengeTitle,
      introduction: copy.spellingChallengeIntro,
      resultTitle: copy.spellingChallengeResult,
      resultSummary: (copy, run) =>
          copy.spellingChallengeSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SpellingChallengeTier.values[index];
        return copy.spellingChallengeScope(tier.rounds, tier.choices);
      },
      practice: SpellingChallengeRun.practice,
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey('${run.language}-${run.round}'),
          run: run,
          send: act,
          builder: (context, submit) => run.language == null
              ? ContentLanguagePicker(onPick: (l) => submit(l.action))
              : _SpellingBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeSpellingChallenge,
        latest: store.latestSpellingChallenge,
        start: (seed, tier) => store.startSpellingChallenge(
          seed: seed,
          tier: SpellingChallengeTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveSpellingChallenge(session, action, activeMs: elapsed),
        saveTime: store.saveSpellingChallengeTime,
        discard: store.discardSpellingChallenge,
      ),
    );
  }
}

class _SpellingBoard extends StatelessWidget {
  const _SpellingBoard(this.run, this.submit);

  final SpellingChallengeRun run;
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
              ? copy.spellingChallengePrompt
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
          Text(copy.spellingChallengeAnswer(question.item.answer)),
        if (run.reviewing) ...[
          const SizedBox(height: 8),
          LetterTiles(word: question.item.answer, correct: run.correct),
        ],
      ],
    );
  }
}

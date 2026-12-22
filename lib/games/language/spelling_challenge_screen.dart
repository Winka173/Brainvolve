import 'package:flutter/material.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'spelling_challenge_rules.dart';
import 'spelling_challenge_session.dart';
import 'word_answer_round.dart';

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
      playRound: (context, run, act) => run.language == null
          ? contentLanguageRound(context, act)
          : wordAnswerRound(
              context,
              run,
              act,
              title: copy.spellingChallengePrompt,
              sentence: run.puzzle.item.sentence,
              choices: run.puzzle.choices,
              answerIndex: run.puzzle.answerIndex,
              answer: run.puzzle.item.answer,
              reveal: copy.spellingChallengeAnswer,
            ),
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

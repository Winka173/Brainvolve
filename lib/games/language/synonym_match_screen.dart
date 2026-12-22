import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'language_pick.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  SynonymMatchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return languagePick(
    context,
    run,
    act,
    prompt: copy.synonymMatchPrompt,
    question: () {
      final question = run.puzzle;
      return (
        shown: question.word,
        solved: null,
        choices: question.choices,
        answer: question.answerIndex,
        why: copy.synonymMatchAnswer(question.word, question.answer),
      );
    },
  );
}

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'language_pick.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  AntonymMatchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return languagePick(
    context,
    run,
    act,
    prompt: copy.antonymMatchPrompt,
    question: () {
      final question = run.puzzle;
      return (
        shown: question.word,
        solved: null,
        choices: question.choices,
        answer: question.answerIndex,
        why: copy.antonymMatchAnswer(question.word, question.answer),
      );
    },
  );
}

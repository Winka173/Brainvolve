import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'language_pick.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  ContextCluesRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return languagePick(
    context,
    run,
    act,
    prompt: copy.contextCluesPrompt,
    question: () {
      final question = run.puzzle;
      return (
        shown: question.item.sentence,
        solved: null,
        choices: question.choices,
        answer: question.answerIndex,
        why: copy.contextCluesAnswer(question.item.answer),
      );
    },
  );
}

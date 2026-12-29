import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'language_pick.dart';
import 'verbal_analogy_rules.dart';
import 'verbal_analogy_session.dart';

class VerbalAnalogyScreen extends StatelessWidget {
  const VerbalAnalogyScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final VerbalAnalogyStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      VerbalAnalogyRun,
      VerbalAnalogySession,
      VerbalAnalogyConflict
    >(
      initialSeed: initialSeed,
      title: copy.verbalAnalogyTitle,
      introduction: copy.verbalAnalogyIntro,
      resultTitle: copy.verbalAnalogyResult,
      resultSummary: (copy, run) =>
          copy.verbalAnalogySummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = VerbalAnalogyTier.values[index];
        return copy.verbalAnalogyScope(tier.rounds, tier.choices);
      },
      practice: VerbalAnalogyRun.practice,
      playRound: _play,
      actions: (
        active: store.activeVerbalAnalogy,
        latest: store.latestVerbalAnalogy,
        start: (seed, tier) => store.startVerbalAnalogy(
          seed: seed,
          tier: VerbalAnalogyTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveVerbalAnalogy(session, action, activeMs: elapsed),
        saveTime: store.saveVerbalAnalogyTime,
        discard: store.discardVerbalAnalogy,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  VerbalAnalogyRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return languagePick(
    context,
    run,
    act,
    prompt: copy.verbalAnalogyPrompt,
    question: () {
      final question = run.puzzle;
      return (
        shown: question.item.sentence,
        solved: null,
        choices: question.choices,
        answer: question.answerIndex,
        why: copy.verbalAnalogyAnswer(question.item.answer),
      );
    },
  );
}

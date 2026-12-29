import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'language_pick.dart';
import 'grammar_fix_rules.dart';
import 'grammar_fix_session.dart';

class GrammarFixScreen extends StatelessWidget {
  const GrammarFixScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final GrammarFixStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      GrammarFixRun,
      GrammarFixSession,
      GrammarFixConflict
    >(
      initialSeed: initialSeed,
      title: copy.grammarFixTitle,
      introduction: copy.grammarFixIntro,
      resultTitle: copy.grammarFixResult,
      resultSummary: (copy, run) =>
          copy.grammarFixSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = GrammarFixTier.values[index];
        return copy.grammarFixScope(tier.rounds, tier.choices);
      },
      practice: GrammarFixRun.practice,
      playRound: _play,
      actions: (
        active: store.activeGrammarFix,
        latest: store.latestGrammarFix,
        start: (seed, tier) => store.startGrammarFix(
          seed: seed,
          tier: GrammarFixTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveGrammarFix(session, action, activeMs: elapsed),
        saveTime: store.saveGrammarFixTime,
        discard: store.discardGrammarFix,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  GrammarFixRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return languagePick(
    context,
    run,
    act,
    prompt: copy.grammarFixPrompt,
    question: () {
      final question = run.puzzle;
      return (
        shown: question.item.sentence,
        solved: null,
        choices: question.choices,
        answer: question.answerIndex,
        why: copy.grammarFixAnswer(
          isolated(context, run, question.item.answer),
        ),
      );
    },
  );
}

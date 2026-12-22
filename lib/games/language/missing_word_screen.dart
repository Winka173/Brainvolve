import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'language_pick.dart';
import 'missing_word_rules.dart';
import 'missing_word_session.dart';

class MissingWordScreen extends StatelessWidget {
  const MissingWordScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MissingWordStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MissingWordRun,
      MissingWordSession,
      MissingWordConflict
    >(
      initialSeed: initialSeed,
      title: copy.missingWordTitle,
      introduction: copy.missingWordIntro,
      resultTitle: copy.missingWordResult,
      resultSummary: (copy, run) =>
          copy.missingWordSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = MissingWordTier.values[index];
        return copy.missingWordScope(tier.rounds, tier.choices);
      },
      practice: MissingWordRun.practice,
      playRound: _play,
      actions: (
        active: store.activeMissingWord,
        latest: store.latestMissingWord,
        start: (seed, tier) => store.startMissingWord(
          seed: seed,
          tier: MissingWordTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveMissingWord(session, action, activeMs: elapsed),
        saveTime: store.saveMissingWordTime,
        discard: store.discardMissingWord,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  MissingWordRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return languagePick(
    context,
    run,
    act,
    prompt: copy.missingWordPrompt,
    question: () {
      final question = run.puzzle;
      return (
        shown: question.item.sentence,
        solved: question.item.sentence.replaceFirst(
          '___',
          question.item.answer,
        ),
        choices: question.choices,
        answer: question.answerIndex,
        why: copy.missingWordAnswer(
          isolated(
            context,
            run,
            question.item.sentence.replaceFirst('___', question.item.answer),
          ),
        ),
      );
    },
  );
}

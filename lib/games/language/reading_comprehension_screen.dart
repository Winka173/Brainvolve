import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'language_pick.dart';
import 'reading_comprehension_rules.dart';
import 'reading_comprehension_session.dart';

class ReadingComprehensionScreen extends StatelessWidget {
  const ReadingComprehensionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ReadingComprehensionStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ReadingComprehensionRun,
      ReadingComprehensionSession,
      ReadingComprehensionConflict
    >(
      initialSeed: initialSeed,
      title: copy.readingComprehensionTitle,
      introduction: copy.readingComprehensionIntro,
      resultTitle: copy.readingComprehensionResult,
      resultSummary: (copy, run) =>
          copy.readingComprehensionSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = ReadingComprehensionTier.values[index];
        return copy.readingComprehensionScope(tier.rounds, tier.choices);
      },
      practice: ReadingComprehensionRun.practice,
      playRound: _play,
      actions: (
        active: store.activeReadingComprehension,
        latest: store.latestReadingComprehension,
        start: (seed, tier) => store.startReadingComprehension(
          seed: seed,
          tier: ReadingComprehensionTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveReadingComprehension(session, action, activeMs: elapsed),
        saveTime: store.saveReadingComprehensionTime,
        discard: store.discardReadingComprehension,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  ReadingComprehensionRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return languagePick(
    context,
    run,
    act,
    prompt: copy.readingComprehensionPrompt,
    title: () => run.puzzle.item.question,
    reading: true,
    question: () {
      final question = run.puzzle;
      return (
        shown: copy.readingComprehensionPassage(question.item.passage),
        solved: null,
        choices: question.choices,
        answer: question.answerIndex,
        why: copy.readingComprehensionAnswer(
          isolated(context, run, question.item.evidence),
        ),
      );
    },
  );
}

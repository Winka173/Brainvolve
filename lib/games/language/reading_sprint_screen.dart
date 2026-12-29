import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'language_pick.dart';
import 'reading_sprint_rules.dart';
import 'reading_sprint_session.dart';

class ReadingSprintScreen extends StatelessWidget {
  const ReadingSprintScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ReadingSprintStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ReadingSprintRun,
      ReadingSprintSession,
      ReadingSprintConflict
    >(
      initialSeed: initialSeed,
      title: copy.readingSprintTitle,
      introduction: copy.readingSprintIntro,
      resultTitle: copy.readingSprintResult,
      resultSummary: (copy, run) =>
          copy.readingSprintSummary(run.totalCorrect, run.roundCount),
      resultDetail: (copy, run, activeMs) =>
          activeMs == null || run.roundCount == 0
          ? null
          : copy.readingSprintSpeed(activeMs / 1000 / run.roundCount),
      tierDescription: (index) {
        final tier = ReadingSprintTier.values[index];
        return copy.readingSprintScope(tier.rounds, tier.choices);
      },
      practice: ReadingSprintRun.practice,
      playRound: _play,
      actions: (
        active: store.activeReadingSprint,
        latest: store.latestReadingSprint,
        start: (seed, tier) => store.startReadingSprint(
          seed: seed,
          tier: ReadingSprintTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveReadingSprint(session, action, activeMs: elapsed),
        saveTime: store.saveReadingSprintTime,
        discard: store.discardReadingSprint,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  ReadingSprintRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return languagePick(
    context,
    run,
    act,
    prompt: copy.readingSprintPrompt,
    title: () => run.puzzle.item.question,
    reading: true,
    question: () {
      final question = run.puzzle;
      return (
        shown: copy.readingSprintPassage(question.item.passage),
        solved: null,
        choices: question.choices,
        answer: question.answerIndex,
        why: copy.readingSprintAnswer(
          isolated(context, run, question.item.answer),
        ),
      );
    },
  );
}

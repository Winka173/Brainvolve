import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'task_switching_rules.dart';
import 'task_switching_session.dart';

class TaskSwitchingScreen extends StatelessWidget {
  const TaskSwitchingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TaskSwitchingStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SwitchingRun,
      TaskSwitchingSession,
      TaskSwitchingConflict
    >(
      initialSeed: initialSeed,
      title: copy.taskSwitchingTitle,
      introduction: copy.taskSwitchingIntro,
      resultTitle: copy.taskSwitchingResult,
      resultSummary: (copy, run) => copy.taskSwitchingBreakdown(
        run.switchCorrect,
        run.switchTotal,
        run.repeatCorrect,
        run.repeatTotal,
      ),
      tierDescription: (index) {
        final tier = SwitchingTier.values[index];
        return copy.taskSwitchingScope(tier.rounds, tier.switches);
      },
      practice: () => SwitchingRun(const SwitchingDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeTaskSwitching,
        latest: store.latestTaskSwitching,
        start: (seed, tier) => store.startTaskSwitching(
          seed: seed,
          tier: SwitchingTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveTaskSwitching(session, action, activeMs: elapsed),
        saveTime: store.saveTaskSwitchingTime,
        discard: store.discardTaskSwitching,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  SwitchingRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final parity = puzzle.rule == SwitchingRule.parity;
  final title = parity ? copy.taskSwitchingParity : copy.taskSwitchingMagnitude;
  final labels = parity
      ? [copy.taskSwitchingEven, copy.taskSwitchingOdd]
      : [copy.taskSwitchingLower, copy.taskSwitchingHigher];
  return PlayRound(
    ask: PlayAsk(title),
    asks: [
      PlayAsk(copy.taskSwitchingParity),
      PlayAsk(copy.taskSwitchingMagnitude),
    ],
    minBoard: 250,
    hold: 480,
    said: !run.reviewing
        ? null
        : run.correct
        ? copy.taskSwitchingRight(labels[puzzle.answerIndex])
        : copy.taskSwitchingWrong(
            labels[run.selected!],
            labels[puzzle.answerIndex],
          ),
    board: PlayStream(
      item: run.round,
      // The rule is also told by the outline: a circle for even or odd, a
      // square for the comparison.
      cue: CuePiece(
        aspect: 1,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: CueRing(
            round: parity,
            child: PieceText(
              MaterialLocalizations.of(context).formatDecimal(puzzle.number),
              color: PlayTone.onFace,
              size: 96,
            ),
          ),
        ),
      ),
      cueLabel: copy.taskSwitchingCue(title, puzzle.number),
      count: 2,
      // One face for both rules: the word and the outline tell them apart.
      face: PlayTheme.of(context).faces.first,
      option: (i) =>
          (look, ink) => PieceText(labels[i], color: ink),
      optionLabel: (i) => labels[i],
      look: (i) =>
          gradedLook(i, answer: puzzle.answerIndex, chosen: run.selected),
      settles: run.selected,
      busy: act == null,
      onAnswer: run.reviewing ? null : (i) => act?.call('$i'),
    ),
  );
}

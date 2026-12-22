import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'limited_moves_rules.dart';
import 'limited_moves_session.dart';

class LimitedMovesScreen extends StatelessWidget {
  const LimitedMovesScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final LimitedMovesStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      LimitedMovesRun,
      LimitedMovesSession,
      LimitedMovesConflict
    >(
      initialSeed: initialSeed,
      title: copy.limitedMovesTitle,
      introduction: copy.limitedMovesIntro,
      resultTitle: copy.limitedMovesResult,
      resultSummary: (copy, run) =>
          copy.sokobanSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = LimitedMovesTier.values[index];
        return copy.limitedMovesScope(tier.rounds, tier.size, tier.slack);
      },
      practice: () => LimitedMovesRun(LimitedMovesDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeLimitedMoves,
        latest: store.latestLimitedMoves,
        start: (seed, tier) => store.startLimitedMoves(
          seed: seed,
          tier: LimitedMovesTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveLimitedMoves(session, action, activeMs: elapsed),
        saveTime: store.saveLimitedMovesTime,
        discard: store.discardLimitedMoves,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  LimitedMovesRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final n = run.board.size;
  final on = run.lit.where((l) => l).length;
  final status = copy.limitedMovesStatus(on, run.moves, run.left);
  final asks = [
    PlayAsk(copy.limitedMovesPrompt(run.board.budget), note: status),
    PlayAsk(copy.sokobanCorrect(run.moves), note: status),
    PlayAsk(copy.sokobanIncorrect, note: status),
  ];
  VoidCallback? press(String action) =>
      act == null || !run.canApply(action) ? null : () => act(action);
  return PlayRound(
    ask:
        asks[!run.reviewing
            ? 0
            : run.correct
            ? 1
            : 2],
    asks: asks,
    minBoard: 280,
    hold: 1300,
    action: OutlinedButton(
      onPressed: press(LimitedMovesRun.undoAction),
      child: Text(copy.sokobanUndo, textAlign: TextAlign.center),
    ),
    extras: Wrap(
      alignment: WrapAlignment.spaceEvenly,
      children: [
        TextButton(
          onPressed: press(LimitedMovesRun.restartAction),
          child: Text(copy.sokobanRestart),
        ),
        TextButton(
          onPressed: press(LimitedMovesRun.giveUpAction),
          child: Text(copy.sokobanGiveUp),
        ),
      ],
    ),
    board: Column(
      children: [
        Expanded(
          child: BufferedRoundInput(
            key: ValueKey(run.round),
            run: run,
            send: act,
            builder: (context, submit) => PlayCells(
              rows: n,
              columns: n,
              most: 104,
              solved: run.correct,
              boardLabel: copy.gridBoard(n, n),
              label: (i) => copy.limitedMovesLight(
                i ~/ n + 1,
                i % n + 1,
                run.lit[i] ? copy.limitedMovesOn : copy.limitedMovesOff,
              ),
              onTap: run.reviewing
                  ? null
                  : (i) => submit(LimitedMovesRun.pressAction(i)),
              cell: (i) => LampCell(run.lit[i]),
            ),
          ),
        ),
        BoardNote(
          run.reviewing
              ? null
              : run.exhausted
              ? copy.spatialGridLimit
              : run.left <= 0
              ? copy.limitedMovesOut
              : copy.limitedMovesHelp,
        ),
      ],
    ),
  );
}

/// A lamp: bright, raised and with rays when on, dark and flat when off.
class LampCell extends PlayCell {
  LampCell(bool on)
    : super(
        face: on ? PlayTone.pop : const Color(0xff4a5877),
        sunk: !on,
        ink: on ? PlayTone.onFace : const Color(0xffc3cde0),
        value: on,
        content: (ink) => CellIcon(
          on ? Icons.lightbulb_rounded : Icons.lightbulb_outline_rounded,
          ink,
          size: .56,
        ),
      );
}

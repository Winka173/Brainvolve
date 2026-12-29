import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import '../framework/puzzle_levels.dart';
import 'lights_out_rules.dart';
import 'lights_out_session.dart';
import 'limited_moves_screen.dart' show LampCell;

class LightsOutScreen extends StatelessWidget {
  const LightsOutScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.levelStore,
  });

  final int initialSeed;
  final LightsOutStore store;
  final PuzzleLevelStore? levelStore;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      LightsOutRun,
      LightsOutSession,
      LightsOutConflict
    >(
      initialSeed: initialSeed,
      levelStore: levelStore,
      levelGameId: LightsOutDeck.gameId,
      progress: (run) {
        final start = run.board.lights.where((on) => on).length;
        if (start == 0) return null;
        return 1 - run.lights.where((on) => on).length / start;
      },
      par: (run) => run.board.fewest,
      levelDifficulty: (seed, tier) => LightsOutDeck(
        seed: seed,
        tier: LightsOutTier.values[tier],
      ).boards.fold<int>(0, (sum, b) => sum + b.fewest).toDouble(),
      ruleLine: (copy) => copy.ruleLightsOut,
      title: copy.lightsOutTitle,
      introduction: copy.lightsOutIntro,
      resultTitle: copy.lightsOutResult,
      resultSummary: (copy, run) =>
          copy.gridSolvedCount(run.solvedCount, run.roundCount),
      tierDescription: (index) {
        final tier = LightsOutTier.values[index];
        return copy.gridScope(tier.rounds, tier.size, tier.size);
      },
      practice: () => LightsOutRun(LightsOutDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeLightsOut,
        latest: store.latestLightsOut,
        start: (seed, tier) =>
            store.startLightsOut(seed: seed, tier: LightsOutTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveLightsOut(session, action, activeMs: elapsed),
        saveTime: store.saveLightsOutTime,
        discard: store.discardLightsOut,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  LightsOutRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final n = run.board.size;
  final playing = PlayAsk(
    copy.lightsOutLeft(run.lights.where((on) => on).length, run.pressesLeft),
  );
  final solved = PlayAsk(copy.lightsOutSolved(run.used, run.board.fewest));
  final out = PlayAsk(copy.lightsOutOut);
  VoidCallback? press(String action) =>
      act == null || !run.canApply(action) ? null : () => act(action);
  return PlayRound(
    ask: !run.reviewing
        ? playing
        : run.correct
        ? solved
        : out,
    asks: [playing, solved, out],
    minBoard: 260,
    hold: 1300,
    action: OutlinedButton(
      onPressed: press(LightsOutRun.undoAction),
      child: Text(copy.gridUndo, textAlign: TextAlign.center),
    ),
    extras: Center(
      child: TextButton(
        onPressed: press(LightsOutRun.restartAction),
        child: Text(copy.gridRestart),
      ),
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => PlayCells(
        rows: n,
        columns: n,
        most: 104,
        solved: run.correct,
        boardLabel: copy.gridBoard(n, n),
        label: (i) => copy.gridCellLabel(
          i ~/ n + 1,
          i % n + 1,
          run.lights[i] ? copy.lightsOutOn : copy.lightsOutOff,
        ),
        onTap: run.reviewing ? null : (i) => queue(LightsOutRun.pressAction(i)),
        cell: (i) => LampCell(run.lights[i]),
      ),
    ),
  );
}

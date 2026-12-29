import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'block_board.dart';
import 'block_construction_rules.dart';
import 'block_construction_session.dart';

class BlockConstructionScreen extends StatelessWidget {
  const BlockConstructionScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final BlockConstructionStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      BlockConstructionRun,
      BlockConstructionSession,
      BlockConstructionConflict
    >(
      initialSeed: initialSeed,
      title: copy.blockConstructionTitle,
      introduction: copy.blockConstructionIntro,
      resultTitle: copy.blockConstructionResult,
      resultSummary: (copy, run) =>
          copy.blockConstructionSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = BlockConstructionTier.values[index];
        return copy.blockConstructionScope(tier.rounds, tier.side, tier.layers);
      },
      practice: () => BlockConstructionRun(BlockConstructionDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeBlockConstruction,
        latest: store.latestBlockConstruction,
        start: (seed, tier) => store.startBlockConstruction(
          seed: seed,
          tier: BlockConstructionTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveBlockConstruction(session, action, activeMs: elapsed),
        saveTime: store.saveBlockConstructionTime,
        discard: store.discardBlockConstruction,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  BlockConstructionRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final built = run.built;
  final gap = puzzle.target.difference(built);
  final face = PlayTheme.of(context).face(run.round);
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.blockConstructionPrompt,
    solved: copy.blockConstructionMatched,
    failed: copy.blockConstructionMismatch,
    note: run.reviewing && !run.correct
        ? copy.blockConstructionReview(gap.missing, gap.extra)
        : null,
    noteLines: 1,
    help: run.exhausted
        ? copy.blockConstructionLimit
        : copy.blockConstructionOrientation,
    helpLines: 3,
    check: (copy.blockConstructionCheck, BlockConstructionRun.checkAction),
    quiet: [
      (copy.blockConstructionUndo, BlockConstructionRun.undoAction),
      (copy.blockConstructionClear, BlockConstructionRun.clearAction),
    ],
    minBoard: 380,
    board: (send, press) {
      final target = BlockModelWell(
        title: copy.blockConstructionTarget,
        caption: copy.blockConstructionView(run.turn * 90),
        side: puzzle.side,
        heights: puzzle.target.heights,
        layers: puzzle.layers,
        turn: run.turn,
        face: face,
        corner: PadKey(
          icon: Icons.rotate_90_degrees_cw_outlined,
          label: copy.blockConstructionTurn,
          face: PlayTone.plain,
          tapKey: actionKey(BlockConstructionRun.turnAction),
          onTap: press(BlockConstructionRun.turnAction),
        ),
      );
      final mine = BlockModelWell(
        title: copy.blockConstructionBuild,
        caption: copy.blockConstructionCount(built.blocks),
        side: puzzle.side,
        heights: built.heights,
        layers: puzzle.layers,
        face: face,
        verdict: run.reviewing ? run.correct : null,
      );
      final models = Row(
        spacing: 10,
        children: [
          Expanded(child: target),
          Expanded(child: mine),
        ],
      );
      final editor = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 12,
        children: [
          Flexible(
            flex: 7,
            child: LayerGrid(
              side: puzzle.side,
              cell: run.cell,
              face: face,
              send: run.reviewing ? null : send,
            ),
          ),
          Flexible(
            flex: 3,
            child: LayerKeys(
              layers: puzzle.layers,
              layer: run.layer,
              press: press,
              upright: true,
            ),
          ),
        ],
      );
      return PlayFrame.sideways(context)
          ? Row(
              spacing: 12,
              children: [
                Expanded(child: models),
                Expanded(child: editor),
              ],
            )
          : Column(
              spacing: 10,
              children: [
                Expanded(flex: 9, child: models),
                Expanded(flex: 11, child: editor),
              ],
            );
    },
  );
}

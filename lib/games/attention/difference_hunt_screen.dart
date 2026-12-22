import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'difference_hunt_art.dart';
import 'difference_hunt_rules.dart';
import 'difference_hunt_session.dart';

class DifferenceHuntScreen extends StatelessWidget {
  const DifferenceHuntScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DifferenceHuntStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      DifferenceHuntRun,
      DifferenceHuntSession,
      DifferenceHuntConflict
    >(
      initialSeed: initialSeed,
      title: copy.differenceHuntTitle,
      introduction: copy.differenceHuntIntro,
      resultTitle: copy.differenceHuntResult,
      resultSummary: (copy, run) => copy.differenceHuntGrade(
        run.hits,
        run.roundCount * run.puzzle.changes.length,
      ),
      tierDescription: (index) {
        final tier = DifferenceHuntTier.values[index];
        return copy.differenceHuntScope(
          tier.rounds,
          tier.count,
          tier.rows * tier.columns,
        );
      },
      practice: () => DifferenceHuntRun(DifferenceHuntDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeDifferenceHunt,
        latest: store.latestDifferenceHunt,
        start: (seed, tier) => store.startDifferenceHunt(
          seed: seed,
          tier: DifferenceHuntTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveDifferenceHunt(session, action, activeMs: elapsed),
        saveTime: store.saveDifferenceHuntTime,
        discard: store.discardDifferenceHunt,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  DifferenceHuntRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final tier = puzzle.tier;
  final count = puzzle.changes.length;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.differenceHuntCompare,
    solved: copy.differenceHuntGrade(run.matches, count),
    failed: copy.differenceHuntGrade(run.matches, count),
    note: run.reviewing
        ? null
        : copy.differenceHuntSelected(run.picked.length, count),
    check: (copy.differenceHuntCheck, DifferenceHuntRun.gradeAction),
    minBoard: tier.rows * (tier.rows <= 3 ? 106 : 100) + 34,
    hold: 2200,
    board: (send, press) => LayoutBuilder(
      builder: (context, box) {
        Widget scene(bool second) =>
            _Scene(run: run, second: second, send: send);
        // Beside each other where that makes the places larger.
        final beside = math.min(
          (box.maxWidth - 12) / 2 / tier.columns,
          box.maxHeight / tier.rows,
        );
        final stacked = math.min(
          box.maxWidth / tier.columns,
          box.maxHeight / 2 / tier.rows,
        );
        return beside > stacked
            ? Row(
                spacing: 12,
                children: [
                  Expanded(child: scene(false)),
                  Expanded(child: scene(true)),
                ],
              )
            : Column(
                spacing: 8,
                children: [
                  Expanded(child: scene(false)),
                  Expanded(child: scene(true)),
                ],
              );
      },
    ),
  );
}

/// One of the two gardens. A place marked in one is marked in both.
class _Scene extends StatelessWidget {
  const _Scene({required this.run, required this.second, required this.send});

  final DifferenceHuntRun run;
  final bool second;
  final ValueChanged<String> send;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final tier = puzzle.tier;
    final title = second ? copy.differenceHuntSecond : copy.differenceHuntFirst;
    return LayoutBuilder(
      builder: (context, box) => PlayScene(
        aspect:
            box.maxWidth.clamp(
              0,
              box.maxHeight * tier.columns / tier.rows * 1.5,
            ) /
            box.maxHeight,
        most: 720,
        pad: 6,
        label: title,
        layers: (size) {
          final w = size.width / tier.columns;
          final h = size.height / tier.rows;
          return [
            for (var cell = 0; cell < puzzle.slots; cell++)
              Positioned.fromRect(
                rect: Rect.fromLTWH(
                  cell % tier.columns * w,
                  cell ~/ tier.columns * h,
                  w,
                  h,
                ).deflate(2),
                child: _place(context, title, cell),
              ),
          ];
        },
      ),
    );
  }

  Widget _place(BuildContext context, String title, int cell) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final tile = (second ? puzzle.after : puzzle.before)[cell];
    final picked = run.picked.contains(cell);
    final changed = puzzle.changes.containsKey(cell);
    final action = DifferenceHuntRun.pick(cell);
    final label = copy.differenceHuntCell(
      title,
      _coordinate(puzzle, cell),
      _sceneText(copy, tile),
    );
    return PlayPiece(
      quick: true,
      steady: true,
      face: PlayTone.plain,
      look: run.reviewing
          ? changed
                ? picked
                      ? PieceLook.right
                      : PieceLook.answer
                : picked
                ? PieceLook.wrong
                : PieceLook.rest
          : picked
          ? PieceLook.lit
          : PieceLook.idle,
      label: run.reviewing
          ? copy.differenceHuntReviewCell(
              label,
              changed
                  ? picked
                        ? copy.differenceHuntFound
                        : copy.differenceHuntMissed
                  : picked
                  ? copy.differenceHuntExtra
                  : copy.differenceHuntUnchanged,
            )
          : label,
      selected: run.reviewing ? null : picked,
      tapKey: second ? null : actionKey(action),
      onTap: !run.reviewing && run.canApply(action) ? () => send(action) : null,
      // The drawings keep their colours, so a judged one stands on a plate.
      content: (look, ink) => PieceSeal(
        look: look,
        shrink: false,
        child: Center(
          child: AspectRatio(
            aspectRatio: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ink == PlayTone.onVerdict ? PlayTone.plain : null,
              ),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: GardenSceneIcon(tile),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _coordinate(DifferenceHuntPuzzle puzzle, int cell) {
  final columns = puzzle.tier.columns;
  return '${String.fromCharCode(65 + cell % columns)}${cell ~/ columns + 1}';
}

String _sceneText(AppLocalizations copy, SceneTile tile) => switch (tile.item) {
  GardenDetail.empty => copy.differenceHuntEmpty,
  GardenDetail.flowers => copy.differenceHuntFlowers(tile.detail),
  GardenDetail.stones => copy.differenceHuntStones(tile.detail),
  GardenDetail.mushrooms => copy.differenceHuntMushrooms(tile.detail),
  GardenDetail.lantern => copy.differenceHuntLantern(tile.detail),
  GardenDetail.reeds => copy.differenceHuntReeds(tile.detail),
  GardenDetail.pond => copy.differenceHuntPond(tile.detail),
};

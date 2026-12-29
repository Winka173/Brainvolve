import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'landmark_shapes.dart';
import 'spatial_grid_rules.dart';
import 'spatial_grid_session.dart';

class SpatialGridScreen extends StatelessWidget {
  const SpatialGridScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SpatialGridStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SpatialGridRun,
      SpatialGridSession,
      SpatialGridConflict
    >(
      initialSeed: initialSeed,
      title: copy.spatialGridTitle,
      introduction: copy.spatialGridIntro,
      resultTitle: copy.spatialGridResult,
      resultSummary: (copy, run) =>
          copy.spatialGridSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = SpatialGridTier.values[index];
        return copy.spatialGridScope(tier.rounds, tier.objects, tier.size);
      },
      practice: () => SpatialGridRun(SpatialGridDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeSpatialGrid,
        latest: store.latestSpatialGrid,
        start: (seed, tier) => store.startSpatialGrid(
          seed: seed,
          tier: SpatialGridTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveSpatialGrid(session, action, activeMs: elapsed),
        saveTime: store.saveSpatialGridTime,
        discard: store.discardSpatialGrid,
      ),
    );
  }
}

String clueText(
  AppLocalizations copy,
  SpatialGridPuzzle puzzle,
  GridClue clue,
) {
  final a = shapeName(copy, puzzle.shapes[clue.a]);
  final b = clue.b < 0 ? '' : shapeName(copy, puzzle.shapes[clue.b]);
  return switch (clue.kind) {
    GridClueKind.inRow => copy.spatialGridInRow(a, clue.value + 1),
    GridClueKind.inColumn => copy.spatialGridInColumn(a, clue.value + 1),
    GridClueKind.corner => copy.spatialGridCorner(a),
    GridClueKind.directlyLeft => copy.spatialGridDirectlyLeft(a, b),
    GridClueKind.directlyAbove => copy.spatialGridDirectlyAbove(a, b),
    GridClueKind.somewhereLeft => copy.spatialGridSomewhereLeft(a, b),
    GridClueKind.somewhereAbove => copy.spatialGridSomewhereAbove(a, b),
    GridClueKind.sharesSide => copy.spatialGridSharesSide(a, b),
  };
}

PlayRound _play(
  BuildContext context,
  SpatialGridRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final size = puzzle.size;
  final large = MediaQuery.textScalerOf(context).scale(1);
  // On a phone on its side the clues stand with the question.
  final sideways = PlayFrame.sideways(context);
  final clues = [
    for (final (index, clue) in puzzle.clues.indexed)
      '${index + 1}. ${clueText(copy, puzzle, clue)}',
  ];
  final asks = [
    PlayAsk(
      copy.spatialGridPrompt,
      note: sideways ? clues.join('\n') : null,
      brief: sideways,
    ),
    PlayAsk(copy.spatialGridSolved),
    PlayAsk(copy.spatialGridUnsolved),
  ];
  VoidCallback? press(String action) =>
      act == null || !run.canApply(action) ? null : () => act(action);
  final wrong = run.reviewing && !run.correct;
  return PlayRound(
    ask:
        asks[!run.reviewing
            ? 0
            : run.correct
            ? 1
            : 2],
    asks: asks,
    minBoard: sideways
        ? 200
        : 112 + PlayCells.least(size) + puzzle.clues.length * 25 * large,
    hold: 1500,
    action: FilledButton(
      onPressed: press(SpatialGridRun.checkAction),
      child: Text(copy.spatialGridCheck, textAlign: TextAlign.center),
    ),
    extras: Center(
      child: TextButton(
        onPressed: press(SpatialGridRun.clearAction),
        child: Text(copy.spatialGridClear),
      ),
    ),
    board: BufferedRoundInput(
      key: ValueKey(run.round),
      run: run,
      send: act,
      builder: (context, submit) => LayoutBuilder(
        builder: (context, box) {
          final notes = PlayLines([
            if (wrong)
              copy.spatialGridAnswer(
                [
                  for (final (index, cell) in puzzle.solution.indexed)
                    copy.spatialGridPosition(
                      shapeName(copy, puzzle.shapes[index]),
                      cell ~/ size + 1,
                      cell % size + 1,
                    ),
                ].join('; '),
              )
            else
              ...clues,
          ]);
          return Column(
            children: [
              if (!sideways || wrong)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 560,
                    maxHeight: math.max(
                      60,
                      box.maxHeight - 86 - PlayCells.least(size),
                    ),
                  ),
                  child: SingleChildScrollView(child: notes),
                ),
              const SizedBox(height: 12),
              Expanded(
                child: PlayCells(
                  rows: size,
                  columns: size,
                  most: 92,
                  solved: run.correct,
                  hinted: {
                    if (wrong)
                      for (final (object, cell) in puzzle.solution.indexed)
                        if (run.occupant(cell) != object) cell,
                  },
                  verdict: !wrong
                      ? null
                      : (i) => switch (run.occupant(i)) {
                          null => null,
                          final object => puzzle.solution[object] == i,
                        },
                  label: (i) => copy.spatialGridCell(
                    i ~/ size + 1,
                    i % size + 1,
                    switch (run.occupant(i)) {
                      null => copy.spatialGridEmpty,
                      final object => shapeName(copy, puzzle.shapes[object]),
                    },
                  ),
                  onTap: run.reviewing
                      ? null
                      : (i) => submit(SpatialGridRun.cellAction(i)),
                  cell: (i) => switch (run.occupant(i)) {
                    null => const PlayCell(),
                    final object => PlayCell(
                      face: PlayTheme.of(context).face(run.round),
                      value: object,
                      content: (ink) => _Shape(puzzle.shapes[object], ink),
                    ),
                  },
                ),
              ),
              if (run.exhausted && !run.reviewing)
                BoardNote(copy.spatialGridLimit)
              else
                const SizedBox(height: 12),
              // The shapes to place; the raised orange one goes next.
              SizedBox(
                height: 60,
                child: PlayPad(
                  most: 380,
                  rows: [
                    [
                      for (final (index, shape) in puzzle.shapes.indexed)
                        PadKey(
                          child: (ink) => _Shape(shape, ink),
                          label: run.cells[index] < 0
                              ? shapeName(copy, shape)
                              : copy.spatialGridPlaced(shapeName(copy, shape)),
                          selected: run.selected == index,
                          face: run.selected == index && !run.reviewing
                              ? PlayTone.lit
                              : run.cells[index] < 0
                              ? PlayTone.plain
                              : PlayCell.fixed,
                          onTap: run.reviewing
                              ? null
                              : () =>
                                    submit(SpatialGridRun.selectAction(index)),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _Shape extends StatelessWidget {
  const _Shape(this.shape, this.ink);

  final LandmarkShape shape;
  final Color ink;

  @override
  Widget build(BuildContext context) => Center(
    child: FractionallySizedBox(
      widthFactor: .8,
      heightFactor: .8,
      child: FittedBox(child: LandmarkIcon(shape, size: 60, color: ink)),
    ),
  );
}

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _GridBoard(run, submit),
        ),
      ],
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

class _GridBoard extends StatelessWidget {
  const _GridBoard(this.run, this.submit);

  final SpatialGridRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.spatialGridPrompt
              : run.correct
              ? copy.spatialGridSolved
              : copy.spatialGridUnsolved,
        ),
        const SizedBox(height: 6),
        for (final (index, clue) in puzzle.clues.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text('${index + 1}. ${clueText(copy, puzzle, clue)}'),
          ),
        const SizedBox(height: 8),
        if (!run.reviewing)
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final (index, shape) in puzzle.shapes.indexed)
                ChoiceChip(
                  avatar: LandmarkIcon(shape, size: 18),
                  label: Text(
                    run.cells[index] < 0
                        ? shapeName(copy, shape)
                        : copy.spatialGridPlaced(shapeName(copy, shape)),
                  ),
                  selected: run.selected == index,
                  onSelected: run.selected == index
                      ? null
                      : (_) {
                          final action = SpatialGridRun.selectAction(index);
                          if (run.canApply(action)) submit(action);
                        },
                ),
            ],
          ),
        const SizedBox(height: 8),
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 76.0 * puzzle.size),
            child: Column(
              children: [
                for (var row = 0; row < puzzle.size; row++)
                  Row(
                    children: [
                      for (var column = 0; column < puzzle.size; column++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(3),
                            child: _Cell(
                              run: run,
                              cell: row * puzzle.size + column,
                              perform: perform,
                              colors: colors,
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        if (run.reviewing && !run.correct) ...[
          const SizedBox(height: 8),
          Text(
            copy.spatialGridAnswer(
              [
                for (final (index, cell) in puzzle.solution.indexed)
                  copy.spatialGridPosition(
                    shapeName(copy, puzzle.shapes[index]),
                    cell ~/ puzzle.size + 1,
                    cell % puzzle.size + 1,
                  ),
              ].join('; '),
            ),
          ),
        ],
        if (!run.reviewing) ...[
          if (run.exhausted) ...[
            const SizedBox(height: 6),
            Text(copy.spatialGridLimit),
          ],
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: perform(SpatialGridRun.clearAction),
              child: Text(copy.spatialGridClear),
            ),
          ),
          FilledButton(
            onPressed: perform(SpatialGridRun.checkAction),
            child: Text(copy.spatialGridCheck),
          ),
        ],
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.run,
    required this.cell,
    required this.perform,
    required this.colors,
  });

  final SpatialGridRun run;
  final int cell;
  final VoidCallback? Function(String) perform;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final object = run.occupant(cell);
    final expected = puzzle.solution.indexOf(cell);
    final wrong = run.reviewing && object != null && expected != object;
    final missing =
        run.reviewing && !run.correct && expected >= 0 && object != expected;
    final name = object == null
        ? copy.spatialGridEmpty
        : shapeName(copy, puzzle.shapes[object]);
    return AspectRatio(
      aspectRatio: 1,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          backgroundColor: wrong
              ? colors.errorContainer
              : missing
              ? colors.tertiaryContainer
              : null,
        ),
        onPressed: run.reviewing
            ? null
            : perform(SpatialGridRun.cellAction(cell)),
        child: Semantics(
          excludeSemantics: true,
          label: copy.spatialGridCell(
            cell ~/ puzzle.size + 1,
            cell % puzzle.size + 1,
            name,
          ),
          child: object == null
              ? const SizedBox.expand()
              : Center(child: LandmarkIcon(puzzle.shapes[object], size: 30)),
        ),
      ),
    );
  }
}

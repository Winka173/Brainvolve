import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'cube_counting_rules.dart';
import 'cube_counting_session.dart';

class CubeCountingScreen extends StatelessWidget {
  const CubeCountingScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final CubeCountingStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      CubeCountingRun,
      CubeCountingSession,
      CubeCountingConflict
    >(
      initialSeed: initialSeed,
      title: copy.cubeTitle,
      introduction: copy.cubeIntro,
      resultTitle: copy.cubeResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = CubeCountingTier.values[index];
        return copy.cubeScope(tier.rounds, tier.side, tier.maxHeight);
      },
      practice: () => CubeCountingRun(const CubeCountingDeck.practice()),
      buildBoard: (context, run, choose) => [
        _CubeBoard(key: ValueKey(run.round), run: run, choose: choose),
      ],
      actions: (
        active: store.activeCubeCounting,
        latest: store.latestCubeCounting,
        start: (seed, tier) => store.startCubeCounting(
          seed: seed,
          tier: CubeCountingTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveCubeCounting(session, action, activeMs: elapsed),
        saveTime: store.saveCubeCountingTime,
        discard: store.discardCubeCounting,
      ),
    );
  }
}

class _CubeBoard extends StatefulWidget {
  const _CubeBoard({super.key, required this.run, required this.choose});

  final CubeCountingRun run;
  final ValueChanged<String>? choose;

  @override
  State<_CubeBoard> createState() => _CubeBoardState();
}

class _CubeBoardState extends State<_CubeBoard> {
  int _turn = 0;
  int _layer = 0;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final run = widget.run;
    final puzzle = run.puzzle;
    final choose = widget.choose;
    final layer = puzzle.layer(_layer);
    final cells = [
      for (var row = 0; row < puzzle.side; row++)
        for (var col = 0; col < puzzle.side; col++)
          if (layer.contains(puzzle.rotatedIndex(row, col, _turn)))
            copy.cubeCell(row + 1, col + 1),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(copy.cubePrompt),
        const SizedBox(height: 8),
        Text(copy.cubeLayersHelp),
        const SizedBox(height: 14),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            border: Border.all(color: colors.outlineVariant),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Semantics(
            label: _layer == 0
                ? copy.cubeWholeDescription(puzzle.side, puzzle.height)
                : copy.cubeLayerDescription(_layer, cells.join('; ')),
            liveRegion: true,
            excludeSemantics: true,
            child: SizedBox(
              height: 235,
              child: _layer == 0
                  ? CustomPaint(
                      painter: _StructurePainter(puzzle, _turn, colors),
                      size: Size.infinite,
                    )
                  : Center(
                      child: _LayerView(
                        puzzle: puzzle,
                        layer: layer,
                        turn: _turn,
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (var layer = 0; layer <= puzzle.height; layer++)
              ChoiceChip(
                label: Text(
                  layer == 0 ? copy.cubeWhole : copy.cubeLayer(layer),
                ),
                selected: _layer == layer,
                onSelected: (_) => setState(() => _layer = layer),
              ),
            IconButton(
              tooltip: copy.cubeRotate,
              onPressed: () => setState(() => _turn = (_turn + 1) % 4),
              icon: const Icon(Icons.rotate_right),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (index, value) in puzzle.choices.indexed)
              FilledButton.tonal(
                style: FilledButton.styleFrom(minimumSize: const Size(76, 52)),
                onPressed: choose == null
                    ? null
                    : () => choose(index.toString()),
                child: Text(value.toString()),
              ),
          ],
        ),
        if (run.reviewing) ...[
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(
              run.correct
                  ? copy.cubeRight(puzzle.answer)
                  : copy.cubeReview(
                      puzzle.choices[run.selected!],
                      puzzle.answer,
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            copy.cubeExplanation(
              [
                for (var layer = 1; layer <= puzzle.height; layer++)
                  puzzle.layer(layer).length,
              ].join(' + '),
              puzzle.answer,
            ),
          ),
        ],
      ],
    );
  }
}

class _LayerView extends StatelessWidget {
  const _LayerView({
    required this.puzzle,
    required this.layer,
    required this.turn,
  });

  final CubeCountingPuzzle puzzle;
  final Set<int> layer;
  final int turn;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var row = 0; row < puzzle.side; row++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var column = 0; column < puzzle.side; column++)
                Container(
                  width: 40,
                  height: 40,
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color:
                        layer.contains(puzzle.rotatedIndex(row, column, turn))
                        ? colors.primary
                        : colors.surfaceContainerHighest,
                    border: Border.all(color: colors.outline),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: layer.contains(puzzle.rotatedIndex(row, column, turn))
                      ? Icon(
                          Icons.view_in_ar,
                          color: colors.onPrimary,
                          size: 23,
                        )
                      : null,
                ),
            ],
          ),
      ],
    );
  }
}

class _StructurePainter extends CustomPainter {
  const _StructurePainter(this.puzzle, this.turn, this.colors);

  final CubeCountingPuzzle puzzle;
  final int turn;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final side = puzzle.side;
    final unit = math.min(
      size.width / (side * 2 + 1),
      (size.height - 22) / (puzzle.height + side * 0.9),
    );
    final origin = Offset(
      size.width / 2,
      (size.height - (puzzle.height + side * 0.9) * unit) / 2 +
          puzzle.height * unit,
    );
    Offset project(int x, int y, int z) =>
        origin + Offset((x - y) * unit, ((x + y) * 0.45 - z) * unit);
    final outline = Paint()
      ..color = colors.outline
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.1;

    void face(List<Offset> corners, Color color) {
      final path = Path()..addPolygon(corners, true);
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(path, outline);
    }

    for (var row = 0; row < side; row++) {
      for (var col = 0; col < side; col++) {
        face([
          project(col, row, 0),
          project(col + 1, row, 0),
          project(col + 1, row + 1, 0),
          project(col, row + 1, 0),
        ], colors.surfaceContainerHighest);
      }
    }
    for (var depth = 0; depth <= 2 * (side - 1); depth++) {
      for (var row = 0; row < side; row++) {
        final col = depth - row;
        if (col < 0 || col >= side) continue;
        final h = puzzle.heights[puzzle.rotatedIndex(row, col, turn)];
        for (var z = 1; z <= h; z++) {
          final a = project(col, row, z);
          final b = project(col + 1, row, z);
          final c = project(col + 1, row + 1, z);
          final d = project(col, row + 1, z);
          final e = project(col + 1, row, z - 1);
          final f = project(col + 1, row + 1, z - 1);
          final g = project(col, row + 1, z - 1);
          face([d, c, f, g], colors.secondaryContainer);
          face([b, c, f, e], colors.tertiaryContainer);
          face([a, b, c, d], colors.primaryContainer);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_StructurePainter oldDelegate) =>
      oldDelegate.puzzle != puzzle ||
      oldDelegate.turn != turn ||
      oldDelegate.colors != colors;
}

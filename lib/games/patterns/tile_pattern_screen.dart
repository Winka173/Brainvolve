import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/answer_feedback.dart';
import '../framework/choice_training_screen.dart';
import '../speed/color_rush_screen.dart';
import 'tile_pattern_rules.dart';
import 'tile_pattern_session.dart';

class TilePatternScreen extends StatelessWidget {
  const TilePatternScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TilePatternStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      TilePatternRun,
      TilePatternSession,
      TilePatternConflict
    >(
      initialSeed: initialSeed,
      title: copy.tilePatternTitle,
      introduction: copy.tilePatternIntro,
      resultTitle: copy.tilePatternResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = TilePatternTier.values[index];
        return copy.tilePatternScope(tier.rounds, tier.size, tier.colours);
      },
      practice: () => TilePatternRun(TilePatternDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _TileBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeTilePattern,
        latest: store.latestTilePattern,
        start: (seed, tier) => store.startTilePattern(
          seed: seed,
          tier: TilePatternTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveTilePattern(session, action, activeMs: elapsed),
        saveTime: store.saveTilePatternTime,
        discard: store.discardTilePattern,
      ),
    );
  }
}

String tileText(AppLocalizations copy, EdgeTile tile) => copy.tilePatternTile(
  categoryName(copy, tile.top),
  categoryName(copy, tile.right),
  categoryName(copy, tile.bottom),
  categoryName(copy, tile.left),
);

class _TileBoard extends StatelessWidget {
  const _TileBoard(this.run, this.submit);

  final TilePatternRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final puzzle = run.puzzle;
    final n = puzzle.size;
    final needs = puzzle.needs;
    String need(int side) => needs[side] == null
        ? copy.tilePatternBorder
        : categoryName(copy, needs[side]!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.tilePatternPrompt
              : run.correct
              ? copy.colorPatternCorrect
              : copy.colorPatternIncorrect,
        ),
        const SizedBox(height: 8),
        Center(
          child: Semantics(
            container: true,
            label: copy.tilePatternGap(
              puzzle.gap ~/ n + 1,
              puzzle.gap % n + 1,
              need(0),
              need(1),
              need(2),
              need(3),
            ),
            excludeSemantics: true,
            child: Column(
              children: [
                for (var r = 0; r < n; r++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var c = 0; c < n; c++)
                        Padding(
                          padding: const EdgeInsets.all(1),
                          child: r * n + c == puzzle.gap && !run.reviewing
                              ? Container(
                                  width: 62,
                                  height: 62,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: colors.primary,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: const Text('?'),
                                )
                              : EdgeTileView(puzzle.tiles[r * n + c], 62),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final (index, tile) in puzzle.choices.indexed)
              ChoiceMark(
                reviewing: run.reviewing,
                answer: index == puzzle.answerIndex,
                chosen: index == run.selected,
                child: _Choice(
                  run: run,
                  index: index,
                  tile: tile,
                  submit: submit,
                ),
              ),
          ],
        ),
        if (run.reviewing) ...[
          const SizedBox(height: 8),
          Text(copy.shapeTransformationAnswer(puzzle.answerIndex + 1)),
        ],
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.run,
    required this.index,
    required this.tile,
    required this.submit,
  });

  final TilePatternRun run;
  final int index;
  final EdgeTile tile;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final action = TilePatternRun.answerAction(index);
    final isAnswer = run.reviewing && index == run.puzzle.answerIndex;
    final isWrong = run.reviewing && index == run.selected && !isAnswer;
    final title = copy.shapeTransformationOption(index + 1);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: isAnswer
            ? colors.primaryContainer
            : isWrong
            ? colors.errorContainer
            : null,
      ),
      onPressed: run.canApply(action) ? () => submit(action) : null,
      child: Semantics(
        excludeSemantics: true,
        label: '$title. ${tileText(copy, tile)}',
        child: Column(
          children: [
            Text(title),
            const SizedBox(height: 4),
            EdgeTileView(tile, 72),
          ],
        ),
      ),
    );
  }
}

/// A square split into four triangles, one per edge, each with its colour and
/// symbol so the edge reads without colour.
class EdgeTileView extends StatelessWidget {
  const EdgeTileView(this.tile, this.dimension, {super.key});

  final EdgeTile tile;
  final double dimension;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final mark = dimension * .2;
    return SizedBox.square(
      dimension: dimension,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _TilePainter(tile, colors.outline)),
          ),
          for (final (side, offset) in const [
            (0, Alignment(0, -.66)),
            (1, Alignment(.66, 0)),
            (2, Alignment(0, .66)),
            (3, Alignment(-.66, 0)),
          ])
            Align(
              alignment: offset,
              child: RushToken(
                tile.edges[side],
                size: mark,
                color: colors.surface,
              ),
            ),
        ],
      ),
    );
  }
}

class _TilePainter extends CustomPainter {
  _TilePainter(this.tile, this.outline);

  final EdgeTile tile;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final centre = Offset(w / 2, h / 2);
    final corners = [Offset.zero, Offset(w, 0), Offset(w, h), Offset(0, h)];
    for (var side = 0; side < 4; side++) {
      final path = Path()
        ..addPolygon([corners[side], corners[(side + 1) % 4], centre], true);
      canvas.drawPath(path, Paint()..color = rushColors[tile.edges[side]]!);
      canvas.drawPath(
        path,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = .8,
      );
    }
  }

  @override
  bool shouldRepaint(_TilePainter oldDelegate) =>
      oldDelegate.tile.key != tile.key || oldDelegate.outline != outline;
}

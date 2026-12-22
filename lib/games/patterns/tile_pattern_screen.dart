import 'package:flutter/material.dart';

import '../framework/pick_round.dart';
import '../framework/play/play.dart';
import '../../l10n/generated/app_localizations.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  TilePatternRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;

  final n = puzzle.size;
  final needs = puzzle.needs;
  String need(int side) => needs[side] == null
      ? copy.tilePatternBorder
      : categoryName(copy, needs[side]!);
  Widget tile(EdgeTile tile) => FittedBox(child: EdgeTileView(tile, 120));
  return pickRound(
    context,
    ask: PlayAsk(copy.tilePatternPrompt),
    right: PlayAsk(copy.colorPatternCorrect),
    wrong: PlayAsk(copy.colorPatternIncorrect),
    said: copy.shapeTransformationAnswer(puzzle.answerIndex + 1),
    board: PlayPick(
      run: run,
      send: act,
      count: puzzle.choices.length,
      answer: puzzle.answerIndex,
      selected: run.selected,
      action: TilePatternRun.answerAction,
      painted: true,
      label: (index) =>
          '${copy.shapeTransformationOption(index + 1)}. '
          '${tileText(copy, puzzle.choices[index])}',
      content: (index, ink) => tile(puzzle.choices[index]),
      share: .44,
      stimulus: PlayStimulus(
        aspect: 1.3,
        least: 190,
        label: copy.tilePatternGap(
          puzzle.gap ~/ n + 1,
          puzzle.gap % n + 1,
          need(0),
          need(1),
          need(2),
          need(3),
        ),
        child: PlayCells(
          count: n * n,
          columns: n,
          spacing: 2,
          maxCell: 110,
          pad: 0,
          gap: puzzle.gap,
          known: run.reviewing,
          builder: (index) => tile(puzzle.tiles[index]),
        ),
      ),
    ),
  );
}

/// A square split into four triangles, one per edge, each with its colour and
/// symbol so the edge reads without colour.
class EdgeTileView extends StatelessWidget {
  const EdgeTileView(this.tile, this.dimension, {super.key});

  final EdgeTile tile;
  final double dimension;

  @override
  Widget build(BuildContext context) {
    final mark = dimension * .2;
    return SizedBox.square(
      dimension: dimension,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _TilePainter(tile, PlayTone.onFace)),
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
                color: PlayTone.onVerdict,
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

import 'dart:math' as math;

import '../framework/candy_mark.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'shape_assembly_rules.dart';
import 'shape_assembly_session.dart';

class ShapeAssemblyScreen extends StatelessWidget {
  const ShapeAssemblyScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ShapeAssemblyStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ShapeAssemblyRun,
      ShapeAssemblySession,
      ShapeAssemblyConflict
    >(
      initialSeed: initialSeed,
      title: copy.shapeAssemblyTitle,
      introduction: copy.shapeAssemblyIntro,
      resultTitle: copy.shapeAssemblyResult,
      resultSummary: (copy, run) =>
          copy.shapeAssemblySummary(run.covered, run.total),
      tierDescription: (index) {
        final tier = ShapeAssemblyTier.values[index];
        return copy.shapeAssemblyScope(tier.rounds, tier.size, tier.pieces);
      },
      practice: () => ShapeAssemblyRun(ShapeAssemblyDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeShapeAssembly,
        latest: store.latestShapeAssembly,
        start: (seed, tier) => store.startShapeAssembly(
          seed: seed,
          tier: ShapeAssemblyTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveShapeAssembly(session, action, activeMs: elapsed),
        saveTime: store.saveShapeAssemblyTime,
        discard: store.discardShapeAssembly,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  ShapeAssemblyRun run,
  ValueChanged<String>? act,
) => run.reviewing
    ? _panel(context, run, null)
    : [
        BufferedRoundInput(
          run: run,
          send: act,
          builder: (context, queue) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _panel(context, run, queue),
          ),
        ),
      ];

List<Widget> _panel(
  BuildContext context,
  ShapeAssemblyRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  final panel = run.panel;
  final size = panel.tier.size;
  final pieces = run.placed;
  final reconstructed = run.reconstructed;
  VoidCallback? press(String action) =>
      act != null && run.canApply(action) ? () => act(action) : null;
  return [
    ChoiceHeading(
      run.reviewing
          ? (run.correct
                ? copy.shapeAssemblyComplete
                : copy.shapeAssemblyIncomplete)
          : copy.shapeAssemblyPrompt,
    ),
    const SizedBox(height: 7),
    LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 530;
        final grid = _AssemblyGrid(run: run, choose: act, cells: reconstructed);
        final reference = _Reference(size: size, target: panel.target);
        final scale = wide
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center;
        return Flex(
          direction: wide ? Axis.horizontal : Axis.vertical,
          crossAxisAlignment: scale,
          children: [
            if (wide) SizedBox(width: 168, child: reference) else reference,
            if (wide) const SizedBox(width: 10) else const SizedBox(height: 9),
            if (wide) Expanded(child: grid) else grid,
          ],
        );
      },
    ),
    const SizedBox(height: 8),
    if (!run.reviewing) ...[
      Text(copy.shapeAssemblyProgress(pieces.length, panel.pieces.length)),
      const SizedBox(height: 6),
      Wrap(
        spacing: 5,
        runSpacing: 5,
        children: [
          for (final (index, piece) in panel.pieces.indexed)
            OutlinedButton(
              onPressed: press(ShapeAssemblyRun.selectAction(index)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(7),
                backgroundColor: index == run.active
                    ? colors.secondaryContainer
                    : null,
                disabledBackgroundColor: index == run.active
                    ? colors.secondaryContainer
                    : null,
                disabledForegroundColor: colors.onSecondaryContainer,
              ),
              child: Semantics(
                label: copy.shapeAssemblyPiece(
                  index + 1,
                  pieces.containsKey(index)
                      ? copy.shapeAssemblyPlaced
                      : copy.shapeAssemblyAvailable,
                  _description(
                    copy,
                    piece.rotate(index == run.active ? run.turns : 0).cells,
                  ),
                ),
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: 59,
                      child: _AssemblyDiagram(
                        piece.rotate(index == run.active ? run.turns : 0).cells,
                        math.max(piece.width, piece.height),
                        grid: false,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Text('${index + 1}'),
                    if (pieces.containsKey(index))
                      const Icon(CandyIcons.check, size: 14),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Text(copy.shapeAssemblyActive(run.active + 1, run.turns * 90)),
      Semantics(
        liveRegion: true,
        child: Text(
          run.rejected
              ? copy.shapeAssemblyTryPlacement
              : copy.shapeAssemblyAnchor,
        ),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          OutlinedButton(
            onPressed: press(ShapeAssemblyRun.rotateAction),
            child: Text(copy.shapeAssemblyRotate),
          ),
          OutlinedButton(
            onPressed: press(ShapeAssemblyRun.removeAction),
            child: Text(copy.shapeAssemblyRemove),
          ),
        ],
      ),
      const SizedBox(height: 7),
      FilledButton(
        onPressed: press(ShapeAssemblyRun.checkAction),
        child: Text(copy.shapeAssemblyCheck),
      ),
    ],
  ];
}

String _mark(AppLocalizations copy, AssemblyMark mark) {
  final kind = switch (mark.glyph) {
    AssemblyGlyph.circle => copy.shapeAssemblyCircle,
    AssemblyGlyph.square => copy.shapeAssemblySquare,
    AssemblyGlyph.diamond => copy.shapeAssemblyDiamond,
    AssemblyGlyph.triangle => [
      copy.shapeAssemblyUp,
      copy.shapeAssemblyRight,
      copy.shapeAssemblyDown,
      copy.shapeAssemblyLeft,
    ][mark.direction],
  };
  return copy.shapeAssemblyMark(kind, mark.color + 1);
}

String _description(
  AppLocalizations copy,
  Map<AssemblyCell, AssemblyMark> cells,
) => [
  for (final MapEntry(key: (row, col), value: mark) in cells.entries)
    copy.shapeAssemblyCell(row + 1, col + 1, _mark(copy, mark)),
].join(' · ');

class _Reference extends StatelessWidget {
  const _Reference({required this.size, required this.target});
  final int size;
  final Map<AssemblyCell, AssemblyMark> target;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Column(
      children: [
        Text(
          copy.shapeAssemblyTarget,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Semantics(
          container: true,
          image: true,
          excludeSemantics: true,
          label: copy.shapeAssemblyReference(_description(copy, target)),
          child: SizedBox.square(
            dimension: 155,
            child: _AssemblyDiagram(target, size),
          ),
        ),
      ],
    );
  }
}

class _AssemblyGrid extends StatelessWidget {
  const _AssemblyGrid({
    required this.run,
    required this.cells,
    required this.choose,
  });
  final ShapeAssemblyRun run;
  final Map<AssemblyCell, AssemblyMark> cells;
  final ValueChanged<String>? choose;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final size = run.panel.tier.size;
    return LayoutBuilder(
      builder: (context, constraints) {
        final edge = math.max(
          44.0 * size,
          math.min(constraints.maxWidth, 350.0),
        );
        final side = edge / size;
        final board = SizedBox.square(
          dimension: edge,
          child: Stack(
            children: [
              Positioned.fill(child: _AssemblyDiagram(cells, size)),
              if (choose != null)
                for (var row = 0; row < size; row++)
                  for (var column = 0; column < size; column++)
                    Positioned(
                      left: side * column,
                      top: side * row,
                      width: side,
                      height: side,
                      child: TextButton(
                        onPressed: () => choose!(
                          ShapeAssemblyRun.placeAction(row, column, size),
                        ),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          shape: const RoundedRectangleBorder(),
                        ),
                        child: Semantics(
                          label: copy.shapeAssemblyAnchorCell(
                            row + 1,
                            column + 1,
                            _mark(copy, run.panel.target[(row, column)]!),
                            cells.containsKey((row, column))
                                ? copy.shapeAssemblyFilled
                                : copy.shapeAssemblyBlank,
                          ),
                          excludeSemantics: true,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
            ],
          ),
        );
        return Column(
          children: [
            Text(
              copy.shapeAssemblyBoard,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            if (edge <= constraints.maxWidth)
              board
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: board,
              ),
          ],
        );
      },
    );
  }
}

class _AssemblyDiagram extends StatelessWidget {
  const _AssemblyDiagram(this.cells, this.size, {this.grid = true});
  final Map<AssemblyCell, AssemblyMark> cells;
  final int size;
  final bool grid;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _AssemblyPainter(
        cells,
        size,
        grid,
        Theme.of(context).colorScheme,
      ),
    ),
  );
}

class _AssemblyPainter extends CustomPainter {
  const _AssemblyPainter(this.cells, this.gridSize, this.grid, this.colors);
  final Map<AssemblyCell, AssemblyMark> cells;
  final int gridSize;
  final bool grid;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height) / gridSize;
    if (grid) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = colors.surfaceContainerLowest,
      );
    }
    final fill = Paint();
    for (final MapEntry(key: (r, c), value: mark) in cells.entries) {
      final region = Rect.fromLTWH(
        c * unit,
        r * unit,
        unit,
        unit,
      ).deflate(math.min(1, unit * .08));
      final (background, ink) = switch (mark.color) {
        0 => (colors.primaryContainer, colors.onPrimaryContainer),
        1 => (colors.secondaryContainer, colors.onSecondaryContainer),
        _ => (colors.tertiaryContainer, colors.onTertiaryContainer),
      };
      fill.color = background;
      canvas.drawRRect(
        RRect.fromRectAndRadius(region, Radius.circular(unit * .06)),
        fill,
      );
      fill.color = ink;
      final center = region.center.translate(0, -unit * .067);
      final radius = unit * .23;
      switch (mark.glyph) {
        case AssemblyGlyph.circle:
          canvas.drawCircle(center, radius, fill);
        case AssemblyGlyph.square:
          canvas.drawRect(
            Rect.fromCenter(
              center: center,
              width: radius * 1.65,
              height: radius * 1.65,
            ),
            fill,
          );
        case AssemblyGlyph.diamond:
          canvas.drawPath(
            Path()..addPolygon([
              center + Offset(0, -radius),
              center + Offset(radius, 0),
              center + Offset(0, radius),
              center + Offset(-radius, 0),
            ], true),
            fill,
          );
        case AssemblyGlyph.triangle:
          canvas.save();
          canvas.translate(center.dx, center.dy);
          canvas.rotate(mark.direction * math.pi / 2);
          canvas.drawPath(
            Path()..addPolygon([
              Offset(0, -radius),
              Offset(radius, radius),
              Offset(-radius, radius),
            ], true),
            fill,
          );
          canvas.restore();
      }
      for (var dot = 0; dot <= mark.color; dot++) {
        canvas.drawCircle(
          Offset(
            region.center.dx + (dot - mark.color / 2) * unit * .105,
            region.bottom - unit * .15,
          ),
          unit * .03,
          fill,
        );
      }
    }
    if (!grid) return;
    final lines = Paint()
      ..color = colors.outlineVariant
      ..strokeWidth = .85;
    for (var index = 0; index <= gridSize; index++) {
      final line = index * unit;
      canvas.drawLine(Offset(line, 0), Offset(line, size.height), lines);
      canvas.drawLine(Offset(0, line), Offset(size.width, line), lines);
    }
  }

  @override
  bool shouldRepaint(_AssemblyPainter oldDelegate) =>
      oldDelegate.cells != cells ||
      oldDelegate.gridSize != gridSize ||
      oldDelegate.grid != grid ||
      oldDelegate.colors != colors;
}

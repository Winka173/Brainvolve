import 'dart:math' as math;

import '../framework/candy_mark.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'tangram_rules.dart';
import 'tangram_session.dart';

class TangramScreen extends StatelessWidget {
  const TangramScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final TangramStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<TangramRun, TangramSession, TangramConflict>(
      initialSeed: initialSeed,
      title: copy.tangramTitle,
      introduction: copy.tangramIntro,
      resultTitle: copy.tangramResult,
      resultSummary: (copy, run) => copy.tangramSummary(run.covered, run.total),
      tierDescription: (index) {
        final tier = TangramTier.values[index];
        return copy.tangramScope(tier.rounds, tier.pieces.length);
      },
      practice: () => TangramRun(TangramDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeTangram,
        latest: store.latestTangram,
        start: (seed, tier) =>
            store.startTangram(seed: seed, tier: TangramTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveTangram(session, action, activeMs: elapsed),
        saveTime: store.saveTangramTime,
        discard: store.discardTangram,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  TangramRun run,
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
  TangramRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  final panel = run.panel;
  final placed = run.placed;
  final draft = run.trying;
  VoidCallback? press(String action) =>
      act != null && run.canApply(action) ? () => act(action) : null;
  return [
    ChoiceHeading(
      run.reviewing
          ? (run.correct ? copy.tangramComplete : copy.tangramIncomplete)
          : copy.tangramPrompt,
    ),
    const SizedBox(height: 6),
    if (!run.reviewing) ...[
      Text(copy.tangramPlaced(placed.length, panel.tier.pieces.length)),
      const SizedBox(height: 7),
    ],
    _Surface(
      panel: panel,
      placed: placed,
      active: run.active,
      draft: run.reviewing ? null : draft,
      fits: run.fits,
      choose: act,
    ),
    const SizedBox(height: 8),
    if (run.reviewing) ...[
      if (!run.correct) ...[
        ChoiceHeading(copy.tangramExample),
        const SizedBox(height: 5),
        _Surface(
          panel: panel,
          placed: {
            for (final (index, position) in panel.witness.indexed)
              index: position,
          },
        ),
      ],
    ] else ...[
      ChoiceHeading(copy.tangramPieces),
      const SizedBox(height: 5),
      Wrap(
        spacing: 5,
        runSpacing: 5,
        children: [
          for (final (index, kind) in panel.tier.pieces.indexed)
            OutlinedButton(
              onPressed: press(TangramRun.pieceAction(index)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                backgroundColor: index == run.active
                    ? colors.secondaryContainer
                    : null,
                disabledBackgroundColor: index == run.active
                    ? colors.secondaryContainer
                    : null,
                disabledForegroundColor: colors.onSecondaryContainer,
                foregroundColor: index == run.active
                    ? colors.onSecondaryContainer
                    : null,
              ),
              child: Semantics(
                label: copy.tangramPiece(
                  index + 1,
                  _kind(copy, kind),
                  placed.containsKey(index)
                      ? copy.tangramOnBoard
                      : copy.tangramAvailable,
                ),
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: 28,
                      child: CustomPaint(
                        painter: _PieceIcon(
                          TanShape(
                            kind,
                            index == run.active ? run.turns : 0,
                            index == run.active && run.flipped,
                          ),
                          _paintColor(colors, index),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text('${index + 1}'),
                    if (placed.containsKey(index))
                      const Icon(CandyIcons.check, size: 14),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Text(
        copy.tangramActive(
          run.active + 1,
          _kind(copy, run.piece),
          run.turns * 90,
        ),
      ),
      Text(
        draft == null
            ? copy.tangramAnchorHint
            : run.fits
            ? copy.tangramPositionFits(draft.row + 1, draft.column + 1)
            : copy.tangramPositionBlocked(draft.row + 1, draft.column + 1),
      ),
      const SizedBox(height: 5),
      Wrap(
        spacing: 5,
        runSpacing: 5,
        children: [
          OutlinedButton(
            onPressed: press(TangramRun.rotateAction),
            child: Text(copy.tangramRotate),
          ),
          if (run.piece == TanKind.parallelogram)
            OutlinedButton(
              onPressed: press(TangramRun.reflectAction),
              child: Text(copy.tangramFlip),
            ),
          OutlinedButton(
            onPressed: press(TangramRun.removeAction),
            child: Text(copy.tangramRemove),
          ),
        ],
      ),
      const SizedBox(height: 6),
      FilledButton.tonal(
        onPressed: press(TangramRun.placeAction),
        child: Text(copy.tangramPlace),
      ),
      const SizedBox(height: 5),
      FilledButton(
        onPressed: press(TangramRun.checkAction),
        child: Text(copy.tangramCheck),
      ),
    ],
  ];
}

String _kind(AppLocalizations copy, TanKind kind) => switch (kind) {
  TanKind.large => copy.tangramLarge,
  TanKind.medium => copy.tangramMedium,
  TanKind.small => copy.tangramSmall,
  TanKind.square => copy.tangramSquare,
  TanKind.parallelogram => copy.tangramParallelogram,
};

Color _paintColor(ColorScheme colors, int index) => [
  colors.primary,
  colors.tertiary,
  colors.secondary,
  colors.inversePrimary,
  colors.primaryFixed,
  colors.tertiaryFixed,
  colors.secondaryFixedDim,
][index % 7];

class _Surface extends StatelessWidget {
  const _Surface({
    required this.panel,
    required this.placed,
    this.active = 0,
    this.draft,
    this.fits = false,
    this.choose,
  });
  final TangramPanel panel;
  final Map<int, TanPlacement> placed;
  final int active;
  final TanPlacement? draft;
  final bool fits;
  final ValueChanged<String>? choose;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final size = panel.size;
    final bitsBySquare = <(int, int), List<int>>{};
    for (final (row, column, part) in tanTriangles(panel.target, size)) {
      (bitsBySquare[(row, column)] ??= []).add(part);
    }
    return LayoutBuilder(
      builder: (context, limits) {
        final edge = math.max(44.0 * size, math.min(limits.maxWidth, 440.0));
        final unit = edge / size;
        final grid = SizedBox.square(
          dimension: edge,
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _BoardPainter(
                      panel,
                      placed,
                      active,
                      draft,
                      fits,
                      colors,
                    ),
                  ),
                ),
              ),
              if (choose != null)
                for (var row = 0; row < size; row++)
                  for (var column = 0; column < size; column++)
                    Positioned(
                      top: row * unit,
                      left: column * unit,
                      width: unit,
                      height: unit,
                      child: TextButton(
                        autofocus: row == 0 && column == 0,
                        onPressed: () =>
                            choose!(TangramRun.anchorAction(row, column, size)),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          shape: const RoundedRectangleBorder(),
                        ),
                        child: Semantics(
                          label: copy.tangramCell(
                            row + 1,
                            column + 1,
                            _parts(copy, bitsBySquare[(row, column)] ?? []),
                          ),
                          excludeSemantics: true,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
            ],
          ),
        );
        if (edge <= limits.maxWidth) return Center(child: grid);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(copy.tangramScroll),
            const SizedBox(height: 5),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: grid,
            ),
          ],
        );
      },
    );
  }
}

String _parts(AppLocalizations copy, List<int> parts) => parts.isEmpty
    ? copy.tangramOutside
    : parts.length == 4
    ? copy.tangramFullSquare
    : parts
          .map(
            (part) => [
              copy.tangramTop,
              copy.tangramRight,
              copy.tangramBottom,
              copy.tangramLeft,
            ][part],
          )
          .join(', ');

class _PieceIcon extends CustomPainter {
  const _PieceIcon(this.shape, this.color);
  final TanShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final unit =
        math.min(size.width / shape.width, size.height / shape.height) * .84;
    final origin = Offset(
      (size.width - shape.width * unit) / 2,
      (size.height - shape.height * unit) / 2,
    );
    canvas.drawPath(_polygon(shape, unit, origin), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PieceIcon oldDelegate) =>
      oldDelegate.shape.vertices != shape.vertices ||
      oldDelegate.color != color;
}

class _BoardPainter extends CustomPainter {
  const _BoardPainter(
    this.panel,
    this.placed,
    this.active,
    this.draft,
    this.fits,
    this.colors,
  );
  final TangramPanel panel;
  final Map<int, TanPlacement> placed;
  final int active;
  final TanPlacement? draft;
  final bool fits;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / panel.size;
    final target = Path();
    for (final (row, column, part) in tanTriangles(panel.target, panel.size)) {
      final left = column * unit;
      final top = row * unit;
      final corners = [
        Offset(left, top),
        Offset(left + unit, top),
        Offset(left + unit, top + unit),
        Offset(left, top + unit),
      ];
      target.addPolygon([
        corners[part],
        corners[(part + 1) % 4],
        Offset(left + unit / 2, top + unit / 2),
      ], true);
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = colors.surfaceContainerLowest,
    );
    canvas.drawPath(target, Paint()..color = colors.secondaryContainer);
    final grid = Paint()
      ..color = colors.outlineVariant.withValues(alpha: .66)
      ..strokeWidth = 1;
    for (var index = 0; index <= panel.size; index++) {
      final side = index * unit;
      canvas.drawLine(Offset(side, 0), Offset(side, size.height), grid);
      canvas.drawLine(Offset(0, side), Offset(size.width, side), grid);
    }
    for (final MapEntry(key: index, value: position) in placed.entries) {
      final path = _polygon(
        position.shape(panel.tier.pieces[index]),
        unit,
        Offset(position.column * unit, position.row * unit),
      );
      canvas.drawPath(path, Paint()..color = _paintColor(colors, index));
      canvas.drawPath(
        path,
        Paint()
          ..color = colors.surface
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
    if (draft case final candidate?) {
      final path = _polygon(
        candidate.shape(panel.tier.pieces[active]),
        unit,
        Offset(candidate.column * unit, candidate.row * unit),
      );
      final ink = fits ? colors.primary : colors.error;
      canvas.save();
      canvas.clipRect(Offset.zero & size);
      canvas.drawPath(path, Paint()..color = ink.withValues(alpha: .45));
      canvas.drawPath(
        path,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BoardPainter oldDelegate) =>
      oldDelegate.panel != panel ||
      oldDelegate.placed != placed ||
      oldDelegate.draft != draft ||
      oldDelegate.active != active ||
      oldDelegate.fits != fits ||
      oldDelegate.colors != colors;
}

Path _polygon(TanShape shape, double scale, Offset origin) => Path()
  ..addPolygon([
    for (final (x, y) in shape.vertices) origin + Offset(x * scale, y * scale),
  ], true);

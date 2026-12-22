import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  ShapeAssemblyRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final panel = run.panel;
  final size = panel.tier.size;
  final cells = run.reconstructed;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.shapeAssemblyPrompt,
    solved: copy.shapeAssemblyComplete,
    failed: copy.shapeAssemblyIncomplete,
    note: copy.shapeAssemblyProgress(run.placed.length, panel.pieces.length),
    help: run.rejected
        ? copy.shapeAssemblyTryPlacement
        : copy.shapeAssemblyAnchor,
    check: (copy.shapeAssemblyCheck, ShapeAssemblyRun.checkAction),
    minBoard: 434,
    board: (send, press) {
      final board = PlayScene(
        most: 520,
        pad: 6,
        painter: (box, tone) => _MosaicPainter(
          cells: cells,
          size: size,
          tone: tone,
          verdict: run.reviewing
              ? {
                  for (final cell in panel.target.keys)
                    cell: cells.containsKey(cell),
                }
              : null,
        ),
        spots: (box) {
          final unit = box.width / size;
          return [
            for (var row = 0; row < size; row++)
              for (var column = 0; column < size; column++)
                SceneSpot(
                  at: Rect.fromLTWH(column * unit, row * unit, unit, unit),
                  radius: 8,
                  tapKey: actionKey(
                    ShapeAssemblyRun.placeAction(row, column, size),
                  ),
                  label: copy.shapeAssemblyAnchorCell(
                    row + 1,
                    column + 1,
                    _mark(copy, panel.target[(row, column)]!),
                    cells.containsKey((row, column))
                        ? copy.shapeAssemblyFilled
                        : copy.shapeAssemblyBlank,
                  ),
                  onTap: run.reviewing
                      ? null
                      : () => send(
                          ShapeAssemblyRun.placeAction(row, column, size),
                        ),
                ),
          ];
        },
      );
      final reference = PlayScene(
        pad: 5,
        most: 420,
        label: copy.shapeAssemblyReference(_description(copy, panel.target)),
        painter: (box, tone) =>
            _MosaicPainter(cells: panel.target, size: size, tone: tone),
      );
      final active = _Active(run: run, press: press);
      final pieces = _Pieces(run: run, press: press);
      return LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth > box.maxHeight * 1.15) {
            return Row(
              spacing: 14,
              children: [
                Expanded(flex: 5, child: board),
                Expanded(
                  flex: 6,
                  child: Column(
                    spacing: 8,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Row(
                          spacing: 10,
                          children: [
                            Expanded(child: reference),
                            Expanded(child: active),
                          ],
                        ),
                      ),
                      Expanded(flex: 2, child: pieces),
                    ],
                  ),
                ),
              ],
            );
          }
          final top = math.min(
            (box.maxWidth - 84) / 2,
            math.max(box.maxHeight - box.maxWidth - 78, box.maxHeight * .28),
          );
          return Column(
            spacing: 9,
            children: [
              SizedBox(
                height: top,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 10,
                  children: [
                    SizedBox(width: top, child: reference),
                    SizedBox(width: top + 62, child: active),
                  ],
                ),
              ),
              SizedBox(height: 56, child: pieces),
              Expanded(child: board),
            ],
          );
        },
      );
    },
  );
}

/// The chosen piece, large enough to read its marks, as it is turned now.
class _Active extends StatelessWidget {
  const _Active({required this.run, required this.press});

  final ShapeAssemblyRun run;
  final MachinePress press;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final piece = run.panel.pieces[run.active].rotate(run.turns);
    PadKey tool(IconData icon, String label, String action) => PadKey(
      icon: icon,
      label: label,
      tapKey: actionKey(action),
      onTap: press(action),
    );
    return Row(
      spacing: 6,
      children: [
        Expanded(
          child: Semantics(
            container: true,
            label: copy.shapeAssemblyActive(run.active + 1, run.turns * 90),
            child: SceneSlab(
              flat: true,
              radius: 14,
              face: PlayTone.lit,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: _piece(piece),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 56,
          child: PlayPad(
            gap: 4,
            face: PlayTheme.of(context).face(run.round),
            rows: [
              [
                tool(
                  Icons.rotate_right_rounded,
                  copy.shapeAssemblyRotate,
                  ShapeAssemblyRun.rotateAction,
                ),
              ],
              [
                tool(
                  Icons.delete_outline_rounded,
                  copy.shapeAssemblyRemove,
                  ShapeAssemblyRun.removeAction,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

Widget _piece(AssemblyPiece piece) => Center(
  child: AspectRatio(
    aspectRatio: piece.width / piece.height,
    child: CustomPaint(
      painter: _MosaicPainter(cells: piece.cells, size: piece.width),
    ),
  ),
);

class _Pieces extends StatelessWidget {
  const _Pieces({required this.run, required this.press});

  final ShapeAssemblyRun run;
  final MachinePress press;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final pieces = run.panel.pieces;
    final placed = run.placed;
    return PlayPad(
      gap: 6,
      rows: [
        [
          for (final (i, piece) in pieces.indexed)
            PadKey(
              label: copy.shapeAssemblyPiece(
                i + 1,
                placed.containsKey(i)
                    ? copy.shapeAssemblyPlaced
                    : copy.shapeAssemblyAvailable,
                _description(
                  copy,
                  piece.rotate(i == run.active ? run.turns : 0).cells,
                ),
              ),
              face: placed.containsKey(i) ? PlayCell.fixed : PlayTone.plain,
              look: i == run.active ? PieceLook.lit : PieceLook.idle,
              selected: i == run.active,
              tapKey: actionKey(ShapeAssemblyRun.selectAction(i)),
              onTap: press(ShapeAssemblyRun.selectAction(i)),
              child: (ink) => Padding(
                padding: const EdgeInsets.all(4),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Lying down, a piece is drawn largest.
                    _piece(piece.rotate(piece.height > piece.width ? 1 : 0)),
                    if (placed.containsKey(i))
                      const Align(
                        alignment: Alignment.topRight,
                        child: VerdictMark(true, 1, PlayTone.onFace, 14),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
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

/// Tiles with their marks; free places too where there is a [tone].
class _MosaicPainter extends CustomPainter {
  const _MosaicPainter({
    required this.cells,
    required this.size,
    this.tone,
    this.verdict,
  });

  final Map<AssemblyCell, AssemblyMark> cells;
  final int size;
  final PlayTone? tone;

  /// Covered or not, once judged.
  final Map<AssemblyCell, bool>? verdict;

  static const _faces = [
    Color(0xffffe08a),
    Color(0xffa9e0ff),
    Color(0xffffb7a0),
    Color(0xffd9b8ff),
  ];

  @override
  void paint(Canvas canvas, Size box) {
    final unit = box.width / size;
    Rect at(int row, int column) => Rect.fromLTWH(
      column * unit,
      row * unit,
      unit,
      unit,
    ).deflate(math.min(1.5, unit * .05));
    RRect tile(int row, int column) =>
        RRect.fromRectAndRadius(at(row, column), Radius.circular(unit * .12));
    if (tone case final tone?) {
      for (var row = 0; row < size; row++) {
        for (var column = 0; column < size; column++) {
          canvas.drawRRect(tile(row, column), Paint()..color = tone.ground);
          if (verdict?[(row, column)] == false) {
            _sign(
              canvas,
              at(row, column).center,
              unit * .16,
              false,
              tone.ink.withValues(alpha: .6),
            );
          }
        }
      }
    }
    final ink = Paint()..color = PlayTone.onFace;
    for (final MapEntry(key: (row, column), value: mark) in cells.entries) {
      final rect = at(row, column);
      canvas.drawRRect(
        tile(row, column),
        Paint()..color = _faces[mark.color % _faces.length],
      );
      if (tone?.outline case final outline?) {
        canvas.drawRRect(
          tile(row, column).deflate(1),
          Paint()
            ..color = outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      final c = rect.center.translate(0, -unit * .09);
      final r = unit * .25;
      canvas
        ..save()
        ..translate(c.dx, c.dy);
      switch (mark.glyph) {
        case AssemblyGlyph.circle:
          canvas.drawCircle(Offset.zero, r, ink);
        case AssemblyGlyph.square:
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset.zero,
              width: r * 1.7,
              height: r * 1.7,
            ),
            ink,
          );
        case AssemblyGlyph.diamond:
          canvas.drawPath(
            Path()..addPolygon([
              Offset(0, -r),
              Offset(r, 0),
              Offset(0, r),
              Offset(-r, 0),
            ], true),
            ink,
          );
        case AssemblyGlyph.triangle:
          canvas
            ..rotate(mark.direction * math.pi / 2)
            ..drawPath(
              Path()..addPolygon([
                Offset(0, -r),
                Offset(r, r * .8),
                Offset(-r, r * .8),
              ], true),
              ink,
            );
      }
      canvas.restore();
      for (var dot = 0; dot <= mark.color; dot++) {
        canvas.drawCircle(
          Offset(
            rect.center.dx + (dot - mark.color / 2) * unit * .16,
            rect.bottom - unit * .13,
          ),
          unit * .055,
          ink,
        );
      }
      if (verdict != null) {
        final seal = rect.topRight + Offset(-unit * .14, unit * .14);
        canvas.drawCircle(seal, unit * .15, Paint()..color = PlayTone.right);
        _sign(canvas, seal, unit * .07, true, PlayTone.onVerdict);
      }
    }
  }

  void _sign(Canvas canvas, Offset c, double r, bool tick, Color color) {
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = math.max(2, r * .45);
    tick
        ? canvas.drawPath(
            Path()..addPolygon([
              c + Offset(-r, 0),
              c + Offset(-r * .3, r * .75),
              c + Offset(r, -r * .7),
            ], false),
            pen,
          )
        : canvas.drawPath(
            Path()
              ..moveTo(c.dx - r, c.dy - r)
              ..lineTo(c.dx + r, c.dy + r)
              ..moveTo(c.dx - r, c.dy + r)
              ..lineTo(c.dx + r, c.dy - r),
            pen,
          );
  }

  @override
  bool shouldRepaint(_MosaicPainter old) => true;
}

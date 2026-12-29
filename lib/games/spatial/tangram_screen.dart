import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  TangramRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final panel = run.panel;
  final draft = run.trying;
  final missed = run.reviewing && !run.correct;
  final many = panel.tier.pieces.length > 5;
  final height = (many ? 2 : 1) * 56.0 + 60;
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: copy.tangramPrompt,
    solved: copy.tangramComplete,
    failed: copy.tangramIncomplete,
    note: copy.tangramPlaced(run.placed.length, panel.tier.pieces.length),
    check: (copy.tangramCheck, TangramRun.checkAction),
    minBoard: (panel.size <= 5 ? 300 : 260) + height,
    board: (send, press) => BoardAndPad(
      padHeight: height,
      between: BoardNote(
        run.reviewing
            ? null
            : draft == null
            ? copy.tangramAnchorHint
            : run.fits
            ? copy.tangramPositionFits(draft.row + 1, draft.column + 1)
            : copy.tangramPositionBlocked(draft.row + 1, draft.column + 1),
      ),
      board: _Surface(
        panel: panel,
        placed: run.placed,
        active: run.active,
        draft: run.reviewing ? null : draft,
        fits: run.fits,
        verdict: run.reviewing ? run.correct : null,
        choose: run.reviewing ? null : send,
      ),
      pad: (_) => missed
          ? _Example(panel: panel)
          : _Tools(run: run, press: press, many: many),
    ),
  );
}

/// The pieces, and what can be done with the chosen one.
class _Tools extends StatelessWidget {
  const _Tools({required this.run, required this.press, required this.many});

  final TangramRun run;
  final MachinePress press;
  final bool many;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final pieces = run.panel.tier.pieces;
    final placed = run.placed;
    // One scale for all pieces, so that large looks large.
    final span = [
      for (final kind in pieces)
        for (final (x, y) in kind.vertices) math.max(x, y),
    ].reduce(math.max);
    PadKey piece(int i) {
      final active = i == run.active;
      final on = placed.containsKey(i);
      return PadKey(
        label: active
            ? copy.tangramActive(i + 1, _kind(copy, pieces[i]), run.turns * 90)
            : copy.tangramPiece(
                i + 1,
                _kind(copy, pieces[i]),
                on ? copy.tangramOnBoard : copy.tangramAvailable,
              ),
        face: active
            ? PlayTone.lit
            : on
            ? PlayCell.fixed
            : PlayTone.plain,
        // The chosen piece keeps its colour though a tap changes nothing.
        look: active ? PieceLook.lit : PieceLook.idle,
        selected: active,
        tapKey: actionKey(TangramRun.pieceAction(i)),
        onTap: press(TangramRun.pieceAction(i)),
        child: (ink) => Padding(
          padding: const EdgeInsets.all(4),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _PieceIcon(
                  TanShape(
                    pieces[i],
                    active ? run.turns : 0,
                    active && run.flipped,
                  ),
                  PlayTone.letter(i),
                  span,
                ),
              ),
              if (on)
                const Align(
                  alignment: Alignment.topRight,
                  child: VerdictMark(true, 1, PlayTone.onFace, 13),
                ),
            ],
          ),
        ),
      );
    }

    final half = many ? (pieces.length / 2).ceil() : pieces.length;
    PadKey tool(IconData icon, String label, String action) => PadKey(
      icon: icon,
      label: label,
      tapKey: actionKey(action),
      onTap: press(action),
    );
    return Column(
      spacing: 8,
      children: [
        Expanded(
          flex: many ? 2 : 1,
          child: PlayPad(
            most: 520,
            rows: [
              [for (var i = 0; i < half; i++) piece(i)],
              if (many) [for (var i = half; i < pieces.length; i++) piece(i)],
            ],
          ),
        ),
        Expanded(
          child: PlayPad(
            most: 520,
            size: 18,
            rows: [
              [
                tool(
                  Icons.rotate_right_rounded,
                  copy.tangramRotate,
                  TangramRun.rotateAction,
                ),
                tool(
                  Icons.flip_rounded,
                  copy.tangramFlip,
                  TangramRun.reflectAction,
                ),
                tool(
                  Icons.delete_outline_rounded,
                  copy.tangramRemove,
                  TangramRun.removeAction,
                ),
                PadKey(
                  text: copy.tangramPlace,
                  flex: 2,
                  face: PlayTone.pop,
                  tapKey: actionKey(TangramRun.placeAction),
                  onTap: press(TangramRun.placeAction),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// After a miss: one way to cover the silhouette.
class _Example extends StatelessWidget {
  const _Example({required this.panel});

  final TangramPanel panel;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 14,
    children: [
      Flexible(
        child: Text(
          AppLocalizations.of(context).tangramExample,
          textAlign: TextAlign.end,
          style: playText(context, 16),
        ),
      ),
      Flexible(
        child: _Surface(
          panel: panel,
          verdict: true,
          placed: {
            for (final (index, position) in panel.witness.indexed)
              index: position,
          },
        ),
      ),
    ],
  );
}

String _kind(AppLocalizations copy, TanKind kind) => switch (kind) {
  TanKind.large => copy.tangramLarge,
  TanKind.medium => copy.tangramMedium,
  TanKind.small => copy.tangramSmall,
  TanKind.square => copy.tangramSquare,
  TanKind.parallelogram => copy.tangramParallelogram,
};

class _Surface extends StatelessWidget {
  const _Surface({
    required this.panel,
    required this.placed,
    this.active = 0,
    this.draft,
    this.fits = false,
    this.verdict,
    this.choose,
  });

  final TangramPanel panel;
  final Map<int, TanPlacement> placed;
  final int active;
  final TanPlacement? draft;
  final bool fits;
  final bool? verdict;
  final ValueChanged<String>? choose;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final size = panel.size;
    final parts = <(int, int), List<int>>{};
    for (final (row, column, part) in tanTriangles(panel.target, size)) {
      (parts[(row, column)] ??= []).add(part);
    }
    return PlayScene(
      most: 540,
      pad: 7,
      painter: (box, tone) => _BoardPainter(
        panel: panel,
        placed: placed,
        active: active,
        draft: draft,
        fits: fits,
        verdict: verdict,
        tone: tone,
      ),
      spots: (box) {
        final unit = box.width / size;
        return [
          if (choose != null)
            for (var row = 0; row < size; row++)
              for (var column = 0; column < size; column++)
                SceneSpot(
                  at: Rect.fromLTWH(column * unit, row * unit, unit, unit),
                  radius: 4,
                  tapKey: actionKey(TangramRun.anchorAction(row, column, size)),
                  label: copy.tangramCell(
                    row + 1,
                    column + 1,
                    _parts(copy, parts[(row, column)] ?? []),
                  ),
                  onTap: () =>
                      choose!(TangramRun.anchorAction(row, column, size)),
                ),
        ];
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

Paint _outline(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeJoin = StrokeJoin.round
  ..strokeWidth = width;

class _PieceIcon extends CustomPainter {
  const _PieceIcon(this.shape, this.color, this.span);

  final TanShape shape;
  final Color color;
  final int span;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height) / (span + .2);
    final path = _polygon(
      shape,
      unit,
      Offset(
        (size.width - shape.width * unit) / 2,
        (size.height - shape.height * unit) / 2,
      ),
    );
    canvas
      ..drawPath(path, Paint()..color = color)
      ..drawPath(path, _outline(PlayTone.onFace, 2.5));
  }

  @override
  bool shouldRepaint(_PieceIcon old) =>
      old.shape.vertices != shape.vertices || old.color != color;
}

class _BoardPainter extends CustomPainter {
  const _BoardPainter({
    required this.panel,
    required this.placed,
    required this.active,
    required this.draft,
    required this.fits,
    required this.verdict,
    required this.tone,
  });

  final TangramPanel panel;
  final Map<int, TanPlacement> placed;
  final int active;
  final TanPlacement? draft;
  final bool fits;
  final bool? verdict;
  final PlayTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / panel.size;
    final target = Path();
    for (final (row, column, part) in tanTriangles(panel.target, panel.size)) {
      final corners = [
        Offset(column * unit, row * unit),
        Offset((column + 1) * unit, row * unit),
        Offset((column + 1) * unit, (row + 1) * unit),
        Offset(column * unit, (row + 1) * unit),
      ];
      target.addPolygon([
        corners[part],
        corners[(part + 1) % 4],
        Offset((column + .5) * unit, (row + .5) * unit),
      ], true);
    }
    canvas
      ..drawPath(target, Paint()..color = PlayCell.fixed)
      // Closes the hairlines between the triangles.
      ..drawPath(target, _outline(PlayCell.fixed, 1.2));
    for (var row = 0; row <= panel.size; row++) {
      for (var column = 0; column <= panel.size; column++) {
        canvas.drawCircle(
          Offset(column * unit, row * unit),
          2.2,
          Paint()..color = tone.ink.withValues(alpha: .3),
        );
      }
    }
    void draw(
      int index,
      TanPlacement at,
      Color face,
      Color edge,
      double width,
    ) {
      final path = _polygon(
        at.shape(panel.tier.pieces[index]),
        unit,
        Offset(at.column * unit, at.row * unit),
      );
      canvas
        ..drawPath(path, Paint()..color = face)
        ..drawPath(path, _outline(edge, width));
    }

    for (final MapEntry(key: index, value: at) in placed.entries) {
      draw(index, at, PlayTone.letter(index), PlayTone.onFace, 2.5);
    }
    if (draft case final at?) {
      canvas
        ..save()
        ..clipRect((Offset.zero & size).inflate(3));
      draw(
        active,
        at,
        (fits ? PlayTone.lit : PlayTone.wrong).withValues(alpha: .72),
        fits ? PlayTone.onFace : PlayTone.wrong,
        4,
      );
      canvas.restore();
      if (!fits) {
        // A cross, so that red is not the only sign.
        final shape = at.shape(panel.tier.pieces[active]);
        final c = Offset(
          ((at.column + shape.width / 2) * unit).clamp(12, size.width - 12),
          ((at.row + shape.height / 2) * unit).clamp(12, size.height - 12),
        );
        final pen = Paint()
          ..color = PlayTone.onVerdict
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 4;
        canvas
          ..drawLine(c - const Offset(8, 8), c + const Offset(8, 8), pen)
          ..drawLine(c - const Offset(8, -8), c + const Offset(8, -8), pen);
      }
    }
    if (verdict == true) {
      canvas.drawPath(_hull(target), _outline(PlayTone.right, 5));
    }
  }

  /// The outer edge of the silhouette.
  Path _hull(Path target) => Path.combine(PathOperation.union, target, Path());

  @override
  bool shouldRepaint(_BoardPainter old) => true;
}

Path _polygon(TanShape shape, double scale, Offset origin) => Path()
  ..addPolygon([
    for (final (x, y) in shape.vertices) origin + Offset(x * scale, y * scale),
  ], true);

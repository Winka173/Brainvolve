import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../problem_solving/machine_round.dart';
import 'mate_in_one_rules.dart';
import 'mate_in_one_session.dart';

class MateInOneScreen extends StatelessWidget {
  const MateInOneScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MateInOneStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      MateInOneRun,
      MateInOneSession,
      MateInOneConflict
    >(
      initialSeed: initialSeed,
      title: copy.mateInOneTitle,
      introduction: '${copy.mateInOneIntro} ${copy.mateInOneTwoMoves}',
      resultTitle: copy.mateInOneResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) =>
          copy.mateInOneScope(MateInOneTier.values[index].rounds),
      practice: () => MateInOneRun(MateInOneDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeMateInOne,
        latest: store.latestMateInOne,
        start: (seed, tier) =>
            store.startMateInOne(seed: seed, tier: MateInOneTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveMateInOne(session, action, activeMs: elapsed),
        saveTime: store.saveMateInOneTime,
        discard: store.discardMateInOne,
      ),
    );
  }
}

String pieceLetter(AppLocalizations copy, PieceKind kind) => switch (kind) {
  PieceKind.king => copy.chessKingLetter,
  PieceKind.queen => copy.chessQueenLetter,
  PieceKind.rook => copy.chessRookLetter,
  PieceKind.bishop => copy.chessBishopLetter,
  PieceKind.knight => copy.chessKnightLetter,
};

String pieceName(AppLocalizations copy, Piece p) {
  final name = switch (p.kind) {
    PieceKind.king => copy.chessKing,
    PieceKind.queen => copy.chessQueen,
    PieceKind.rook => copy.chessRook,
    PieceKind.bishop => copy.chessBishop,
    PieceKind.knight => copy.chessKnight,
  };
  return p.white ? copy.chessWhite(name) : copy.chessBlack(name);
}

String squareName(int sq) =>
    '${String.fromCharCode(97 + sq % 8)}${8 - sq ~/ 8}';

PlayRound _play(
  BuildContext context,
  MateInOneRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  late final answer = run.answer;
  final selected = run.selected;
  String moveText(ChessMove m) =>
      '${pieceName(copy, run.position.pieces[m.from]!)} '
      '${squareName(m.from)}-${squareName(m.to)}';
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: selected != null
        ? copy.mateInOneWhere(pieceName(copy, run.position.pieces[selected]!))
        : run.reply != null
        ? copy.mateInOneReply(_replyText(copy, run))
        : run.awaitingKey
        ? copy.mateInOnePickTwo
        : copy.mateInOnePick,
    solved: copy.mateInOneRight,
    failed: copy.mateInOneWrong,
    more: [
      PlayAsk(copy.mateInOnePick),
      if (run.awaitingKey || run.reply != null) PlayAsk(copy.mateInOnePickTwo),
    ],
    note: run.reviewing ? copy.mateInOneAnswer(moveText(answer)) : null,
    noteLines: 1,
    minBoard: 300,
    hold: 1800,
    board: (send, press) => _ChessBoard(run: run, press: press),
  );
}

/// The board as every player knows it, in the game's quiet colours.
class _ChessBoard extends StatelessWidget {
  const _ChessBoard({required this.run, required this.press});

  final MateInOneRun run;
  final MachinePress press;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final answer = run.reviewing ? run.answer : null;
    final played = run.played;
    final targets = run.targets.toSet();
    final style = playText(context, 12, height: 1);
    return PlayScene(
      most: 600,
      pad: 6,
      label: copy.mateInOneBoard,
      painter: (size, tone) => _SquaresPainter(
        selected: run.selected,
        moved: {
          if (run.reply case final reply? when !run.reviewing) ...[
            reply.from,
            reply.to,
          ],
        },
        style: style,
        outline: tone.outline,
      ),
      spots: (size) {
        final cell = size.width / 8;
        return [
          for (var sq = 0; sq < 64; sq++)
            SceneSpot(
              at: Rect.fromLTWH(sq % 8 * cell, sq ~/ 8 * cell, cell, cell),
              radius: 4,
              tapKey: actionKey(MateInOneRun.squareAction(sq)),
              selected: run.selected == sq,
              label: switch (run.position.pieces[sq]) {
                null => copy.mateInOneEmpty(squareName(sq)),
                final piece => copy.mateInOneSquare(
                  squareName(sq),
                  pieceName(copy, piece),
                ),
              },
              onTap: press(MateInOneRun.squareAction(sq)),
              child: _Man(
                piece: run.position.pieces[sq],
                target: targets.contains(sq),
              ),
            ),
        ];
      },
      layers: (size) => const [],
      wrap: (size, scene) => Stack(
        children: [
          Positioned.fill(child: scene),
          if (run.reviewing || run.reply != null)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _ArrowPainter([
                    if (run.reply case final reply? when !run.reviewing)
                      (reply, null),
                    if (run.reviewing) ...[
                      if (played != null && played != answer) (played, false),
                      (answer!, true),
                    ],
                  ]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SquaresPainter extends CustomPainter {
  const _SquaresPainter({
    required this.selected,
    required this.moved,
    required this.style,
    required this.outline,
  });

  final int? selected;
  final Set<int> moved;
  final TextStyle style;
  final Color? outline;

  static const light = Color(0xfff3eddd), dark = Color(0xff8fa6c9);

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 8;
    canvas
      ..save()
      ..clipRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      );
    for (var sq = 0; sq < 64; sq++) {
      final rect = Rect.fromLTWH(sq % 8 * cell, sq ~/ 8 * cell, cell, cell);
      canvas.drawRect(
        rect,
        Paint()
          ..color = sq == selected
              ? PlayTone.lit
              : moved.contains(sq)
              ? const Color(0xffffdc8a)
              : (sq % 8 + sq ~/ 8).isEven
              ? light
              : dark,
      );
      // Ranks along the left edge, files along the lower one.
      final ink = style.copyWith(color: PlayTone.onFace);
      if (sq % 8 == 0) {
        paintLabel(
          canvas,
          rect.topLeft + const Offset(7, 8),
          '${8 - sq ~/ 8}',
          ink,
        );
      }
      if (sq ~/ 8 == 7) {
        paintLabel(
          canvas,
          rect.bottomRight - const Offset(6, 8),
          String.fromCharCode(97 + sq % 8),
          ink,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SquaresPainter old) => true;
}

/// A chess piece as a disc with its letter, a dot on a free square it can
/// go to, or a ring round one it can take.
class _Man extends StatelessWidget {
  const _Man({required this.piece, required this.target});

  final Piece? piece;
  final bool target;

  @override
  Widget build(BuildContext context) {
    final piece = this.piece;
    if (piece == null) {
      return !target
          ? const SizedBox()
          : const FractionallySizedBox(
              widthFactor: .36,
              heightFactor: .36,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: PlayTone.lit,
                  border: Border.fromBorderSide(
                    BorderSide(color: PlayTone.onFace, width: 2.5),
                  ),
                ),
              ),
            );
    }
    final white = piece.white;
    return FractionallySizedBox(
      widthFactor: .82,
      heightFactor: .82,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: white ? const Color(0xffffffff) : PlayTone.onFace,
          border: Border.all(
            color: target
                ? PlayTone.lit
                : white
                ? PlayTone.onFace
                : const Color(0xffffffff),
            width: target ? 5 : 2.5,
          ),
        ),
        child: CellText(
          pieceLetter(AppLocalizations.of(context), piece.kind),
          white ? PlayTone.onFace : const Color(0xffffffff),
          size: .66,
        ),
      ),
    );
  }
}

/// Moves on the board: the right one with a tick at its end, a wrong one
/// with a cross, the reply of the other side with neither.
class _ArrowPainter extends CustomPainter {
  const _ArrowPainter(this.moves);

  final List<(ChessMove, bool?)> moves;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 8;
    Offset centre(int sq) =>
        Offset((sq % 8 + .5) * cell, (sq ~/ 8 + .5) * cell);
    for (final (move, right) in moves) {
      final a = centre(move.from), b = centre(move.to);
      final color = switch (right) {
        null => const Color(0xff5a6b8c),
        true => PlayTone.right,
        false => PlayTone.wrong,
      };
      final way = (b - a) / (b - a).distance;
      final side = Offset(-way.dy, way.dx);
      final neck = b - way * cell * .42;
      for (final (ink, width) in [
        (PlayTone.onVerdict, cell * .14 + 4),
        (color, cell * .14),
      ]) {
        final pen = Paint()
          ..color = ink
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(a + way * cell * .3, neck, pen);
      }
      final head = Path()
        ..addPolygon([
          b - way * cell * .1,
          neck + side * cell * .22,
          neck - side * cell * .22,
        ], true);
      canvas
        ..drawPath(head, Paint()..color = color)
        ..drawPath(
          head,
          Paint()
            ..color = PlayTone.onVerdict
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      if (right == null) continue;
      final seal =
          b + Offset(move.to % 8 == 7 ? -cell * .3 : cell * .3, -cell * .3);
      final r = cell * .1;
      final pen = Paint()
        ..color = PlayTone.onVerdict
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3;
      canvas
        ..drawCircle(seal, cell * .22, Paint()..color = PlayTone.onVerdict)
        ..drawCircle(seal, cell * .19, Paint()..color = color)
        ..drawPath(
          right
              ? (Path()..addPolygon([
                  seal + Offset(-r, 0),
                  seal + Offset(-r * .2, r * .8),
                  seal + Offset(r, -r * .7),
                ], false))
              : (Path()
                  ..moveTo(seal.dx - r * .8, seal.dy - r * .8)
                  ..lineTo(seal.dx + r * .8, seal.dy + r * .8)
                  ..moveTo(seal.dx - r * .8, seal.dy + r * .8)
                  ..lineTo(seal.dx + r * .8, seal.dy - r * .8)),
          pen,
        );
    }
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => true;
}

String _replyText(AppLocalizations copy, MateInOneRun run) {
  final m = run.reply!;
  return '${pieceName(copy, run.position.pieces[m.to]!)} '
      '${squareName(m.from)}-${squareName(m.to)}';
}

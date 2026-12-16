import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  MateInOneRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final input = run.reviewing ? null : act;
  final answer = run.answer;
  final played = run.played;
  String moveText(ChessMove m) =>
      '${pieceName(copy, run.position.pieces[m.from]!)} '
      '${squareName(m.from)}-${squareName(m.to)}';
  return [
    Semantics(
      liveRegion: true,
      child: ChoiceHeading(
        run.reviewing
            ? (run.correct ? copy.mateInOneRight : copy.mateInOneWrong)
            : run.selected == null
            ? (run.reply != null
                  ? copy.mateInOneReply(_replyText(copy, run))
                  : run.awaitingKey
                  ? copy.mateInOnePickTwo
                  : copy.mateInOnePick)
            : copy.mateInOneWhere(
                pieceName(copy, run.position.pieces[run.selected!]!),
              ),
      ),
    ),
    if (run.reviewing) Text(copy.mateInOneAnswer(moveText(answer))),
    const SizedBox(height: 12),
    LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth, 400.0);
        final cell = size / 8;
        final targets = run.targets.toSet();
        return Center(
          child: Semantics(
            container: true,
            label: copy.mateInOneBoard,
            child: SizedBox.square(
              dimension: size,
              child: Stack(
                children: [
                  for (var sq = 0; sq < 64; sq++)
                    Positioned(
                      left: (sq % 8) * cell,
                      top: (sq ~/ 8) * cell,
                      width: cell,
                      height: cell,
                      child: _Square(
                        sq: sq,
                        piece: run.position.pieces[sq],
                        selected: run.selected == sq,
                        target: targets.contains(sq),
                        onTap:
                            input != null &&
                                run.canApply(MateInOneRun.squareAction(sq))
                            ? () => input(MateInOneRun.squareAction(sq))
                            : null,
                      ),
                    ),
                  if (run.reviewing || run.reply != null)
                    IgnorePointer(
                      child: CustomPaint(
                        size: Size.square(size),
                        painter: _ArrowPainter([
                          if (run.reply != null)
                            (run.reply!, const Color(0x99475569)),
                          if (run.reviewing) ...[
                            (answer, const Color(0xcc15803d)),
                            if (played != null && played != answer)
                              (played, const Color(0xccdc2626)),
                          ],
                        ], cell),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  ];
}

class _Square extends StatelessWidget {
  const _Square({
    required this.sq,
    required this.piece,
    required this.selected,
    required this.target,
    required this.onTap,
  });

  final int sq;
  final Piece? piece;
  final bool selected;
  final bool target;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final light = (sq % 8 + sq ~/ 8).isEven;
    final piece = this.piece;
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: piece == null
          ? copy.mateInOneEmpty(squareName(sq))
          : copy.mateInOneSquare(squareName(sq), pieceName(copy, piece)),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          color: selected
              ? const Color(0xfffde047)
              : light
              ? const Color(0xfff1e4c3)
              : const Color(0xffb58863),
          alignment: Alignment.center,
          child: piece != null
              ? FractionallySizedBox(
                  widthFactor: .78,
                  heightFactor: .78,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: piece.white
                          ? Colors.white
                          : const Color(0xff1f2937),
                      border: Border.all(
                        color: target
                            ? const Color(0xffdc2626)
                            : const Color(0xff111827),
                        width: target ? 3 : 1.5,
                      ),
                    ),
                    child: Center(
                      child: FittedBox(
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Text(
                            pieceLetter(copy, piece.kind),
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: piece.white
                                  ? const Color(0xff111827)
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : target
              ? const FractionallySizedBox(
                  widthFactor: .3,
                  heightFactor: .3,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0x88111827),
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.moves, this.cell);

  final List<(ChessMove, Color)> moves;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    Offset centre(int sq) =>
        Offset((sq % 8 + .5) * cell, (sq ~/ 8 + .5) * cell);
    for (final (m, colour) in moves) {
      final a = centre(m.from), b = centre(m.to);
      final paint = Paint()
        ..color = colour
        ..strokeWidth = cell * .14
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(a, b, paint);
      final dir = (b - a) / (b - a).distance;
      final normal = Offset(-dir.dy, dir.dx);
      final head = Path()
        ..moveTo(b.dx, b.dy)
        ..lineTo(
          (b - dir * cell * .35 + normal * cell * .2).dx,
          (b - dir * cell * .35 + normal * cell * .2).dy,
        )
        ..lineTo(
          (b - dir * cell * .35 - normal * cell * .2).dx,
          (b - dir * cell * .35 - normal * cell * .2).dy,
        )
        ..close();
      canvas.drawPath(head, Paint()..color = colour);
    }
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.moves.length != moves.length;
}

String _replyText(AppLocalizations copy, MateInOneRun run) {
  final m = run.reply!;
  return '${pieceName(copy, run.position.pieces[m.to]!)} '
      '${squareName(m.from)}-${squareName(m.to)}';
}

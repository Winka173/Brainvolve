import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import 'knights_tour_rules.dart';
import 'knights_tour_session.dart';

class KnightsTourScreen extends StatelessWidget {
  const KnightsTourScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final KnightsTourStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      KnightsTourRun,
      KnightsTourSession,
      KnightsTourConflict
    >(
      initialSeed: initialSeed,
      title: copy.knightsTourTitle,
      introduction: copy.knightsTourIntro,
      resultTitle: copy.knightsTourResult,
      resultSummary: (copy, run) => copy.knightsTourCompleted(run.roundCount),
      tierDescription: (index) {
        final tier = KnightsTourTier.values[index];
        return copy.knightsTourScope(
          tier.rounds,
          tier.columns,
          tier.rows,
          tier.openCells,
        );
      },
      practice: () => KnightsTourRun(KnightsTourDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeKnightsTour,
        latest: store.latestKnightsTour,
        start: (seed, tier) => store.startKnightsTour(
          seed: seed,
          tier: KnightsTourTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveKnightsTour(session, action, activeMs: elapsed),
        saveTime: store.saveKnightsTourTime,
        discard: store.discardKnightsTour,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  KnightsTourRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final tone = PlayTheme.of(context);
  final puzzle = run.puzzle;
  final tier = puzzle.tier;
  final path = run.path;
  final stuck = !run.reviewing && !puzzle.open.any(run.canVisit);
  final ask = PlayAsk(
    copy.knightsTourVisited(path.length, puzzle.open.length),
    note: copy.knightsTourEffort(run.effort, puzzle.open.length - 1),
  );
  final cleared = PlayAsk(copy.knightsTourCleared(run.roundPoints));
  String place(int cell) =>
      '${String.fromCharCode(65 + cell % tier.columns)}'
      '${cell ~/ tier.columns + 1}';
  String status(int cell) {
    final visited = path.indexOf(cell) + 1;
    return cell == run.current
        ? copy.knightsTourHere(visited)
        : !puzzle.open.contains(cell)
        ? copy.knightsTourBlocked
        : visited > 0
        ? copy.knightsTourTrail(visited)
        : run.canVisit(cell)
        ? copy.knightsTourLegal
        : copy.knightsTourOpen;
  }

  return PlayRound(
    ask: run.reviewing ? cleared : ask,
    asks: [ask, cleared],
    minBoard: 300,
    hold: 1500,
    progress:
        (run.round + (path.length - 1) / (puzzle.open.length - 1)) /
        run.roundCount,
    action: OutlinedButton(
      onPressed: act == null || !run.canApply(KnightsTourRun.undoAction)
          ? null
          : () => act(KnightsTourRun.undoAction),
      child: Text(copy.knightsTourUndo, textAlign: TextAlign.center),
    ),
    board: Column(
      children: [
        Expanded(
          child: BufferedRoundInput(
            run: run,
            send: act,
            builder: (context, queue) => PlayCells(
              rows: tier.rows,
              columns: tier.columns,
              boardLabel: copy.knightsTourBoard,
              solved: run.reviewing,
              cellKey: (i) => ValueKey(place(i)),
              label: (i) => copy.knightsTourSquare(place(i), status(i)),
              enabled: run.canVisit,
              onTap: run.reviewing
                  ? null
                  : (i) => queue(KnightsTourRun.visit(i)),
              cell: (i) {
                final visited = path.indexOf(i) + 1;
                if (i == run.current) {
                  return PlayCell(
                    face: PlayTone.lit,
                    value: path.length,
                    content: (ink) =>
                        CustomPaint(size: Size.infinite, painter: _Knight(ink)),
                  );
                }
                if (!puzzle.open.contains(i)) {
                  return PlayCell.bare(
                    content: (ink) =>
                        CellIcon(Icons.close_rounded, ink, size: .5),
                  );
                }
                if (visited > 0) {
                  return PlayCell.given(
                    content: (ink) => CellText('$visited', ink, size: .46),
                  );
                }
                return run.canVisit(i)
                    ? PlayCell(
                        face: tone.face(run.round),
                        content: (ink) => CellIcon(Icons.circle, ink, size: .3),
                      )
                    : const PlayCell();
              },
            ),
          ),
        ),
        BoardNote(
          run.reviewing
              ? null
              : stuck
              ? copy.knightsTourDeadEnd
              : copy.knightsTourLegend,
        ),
      ],
    ),
  );
}

class _Knight extends CustomPainter {
  const _Knight(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final scale = size.shortestSide / 34;
    canvas
      ..translate((size.width - 26 * scale) / 2, (size.height - 26 * scale) / 2)
      ..scale(scale);
    final outline = Path()
      ..moveTo(6, 23)
      ..lineTo(21, 23)
      ..lineTo(20, 20)
      ..quadraticBezierTo(22, 14, 19, 9)
      ..lineTo(17, 5)
      ..lineTo(16, 2)
      ..lineTo(12, 5)
      ..lineTo(9, 4)
      ..lineTo(8, 8)
      ..lineTo(3, 13)
      ..lineTo(5, 16)
      ..lineTo(10, 15)
      ..quadraticBezierTo(8, 19, 6, 23)
      ..close();
    canvas.drawPath(outline, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Knight oldDelegate) =>
      oldDelegate.color != color;
}

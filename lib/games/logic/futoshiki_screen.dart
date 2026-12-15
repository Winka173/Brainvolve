import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'futoshiki_rules.dart';
import 'futoshiki_session.dart';
import 'grid_puzzle.dart';
import 'grid_puzzle_board.dart';

class FutoshikiScreen extends StatelessWidget {
  const FutoshikiScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FutoshikiStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      FutoshikiRun,
      FutoshikiSession,
      FutoshikiConflict
    >(
      initialSeed: initialSeed,
      title: copy.futoshikiTitle,
      introduction: copy.futoshikiIntro,
      resultTitle: copy.futoshikiResult,
      resultSummary: (copy, run) =>
          copy.gridSolvedCount(run.solvedCount, run.roundCount),
      tierDescription: (index) {
        final tier = FutoshikiTier.values[index];
        return copy.gridScope(tier.rounds, tier.size, tier.size);
      },
      practice: () =>
          GridPuzzleRun(FutoshikiDeck.practice().puzzles, input: GridInput.pad),
      buildBoard: (context, run, act) => gridPuzzleBoard(
        context,
        run,
        act,
        futoshikiLook,
        prompt: copy.latinPrompt(run.puzzle.size),
      ),
      actions: (
        active: store.activeFutoshiki,
        latest: store.latestFutoshiki,
        start: (seed, tier) =>
            store.startFutoshiki(seed: seed, tier: FutoshikiTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveFutoshiki(session, action, activeMs: elapsed),
        saveTime: store.saveFutoshikiTime,
        discard: store.discardFutoshiki,
      ),
    );
  }
}

/// Digit cells shared by the Latin-square games.
Widget latinDigit(BuildContext context, int value, {required bool given}) =>
    Center(
      child: Text(
        value == 0 ? '' : '$value',
        style: TextStyle(
          fontSize: 20,
          fontWeight: given ? FontWeight.w900 : FontWeight.w600,
          color: given
              ? Theme.of(context).colorScheme.onSurface
              : Theme.of(context).colorScheme.primary,
        ),
      ),
    );

String latinLabel(
  AppLocalizations copy,
  int cols,
  int cell,
  int value,
  bool given,
) {
  final state = value == 0 ? copy.gridEmpty : '$value';
  return copy.gridCellLabel(
    cell ~/ cols + 1,
    cell % cols + 1,
    given ? copy.gridGiven(state) : state,
  );
}

final futoshikiLook = GridLook<FutoshikiPuzzle>(
  conflict: (copy, p, cells) => latinConflict(copy, p.size, cells),
  cell: (context, p, cell, value) =>
      latinDigit(context, value, given: p.givens[cell] != null),
  cellLabel: (copy, p, cell, value) {
    final base = latinLabel(copy, p.cols, cell, value, p.givens[cell] != null);
    final notes = [
      for (final s in p.signs)
        if (s.small == cell)
          copy.futoshikiLess(s.big ~/ p.cols + 1, s.big % p.cols + 1)
        else if (s.big == cell)
          copy.futoshikiMore(s.small ~/ p.cols + 1, s.small % p.cols + 1),
    ];
    return notes.isEmpty ? base : '$base. ${notes.join('. ')}';
  },
  overlay: (p, cell) => _SignPainter(p, cell),
  maxCell: 52,
);

/// Draws each sign as a small chevron pointing at the smaller cell, on the
/// border between the two cells.
class _SignPainter extends CustomPainter {
  _SignPainter(this.puzzle, this.cell);

  final FutoshikiPuzzle puzzle;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    final n = puzzle.cols;
    final paint = Paint()
      ..color = const Color(0xffdc2626)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final s in puzzle.signs) {
      final a = s.small, b = s.big;
      final ra = a ~/ n, ca = a % n, rb = b ~/ n, cb = b % n;
      final mid = Offset((ca + cb + 1) / 2 * cell, (ra + rb + 1) / 2 * cell);
      // Unit vector from the small cell toward the big one.
      final dir = Offset((cb - ca).toDouble(), (rb - ra).toDouble());
      final normal = Offset(-dir.dy, dir.dx);
      final w = cell * .12;
      // The tip points at the small cell: "small < big".
      final tip = mid - dir * w;
      final path = Path()
        ..moveTo(
          (mid + dir * w + normal * w).dx,
          (mid + dir * w + normal * w).dy,
        )
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(
          (mid + dir * w - normal * w).dx,
          (mid + dir * w - normal * w).dy,
        );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_SignPainter old) =>
      old.puzzle != puzzle || old.cell != cell;
}

/// The first repeated number in a row or column, as a plain reason.
String? latinConflict(AppLocalizations copy, int n, List<int> cells) {
  for (var i = 0; i < n; i++) {
    final row = <int>{}, col = <int>{};
    for (var k = 0; k < n; k++) {
      final r = cells[i * n + k], c = cells[k * n + i];
      if (r != 0 && !row.add(r)) return copy.gridConflictRow(i + 1, r);
      if (c != 0 && !col.add(c)) return copy.gridConflictColumn(i + 1, c);
    }
  }
  return null;
}

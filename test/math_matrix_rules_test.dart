import 'package:cognivia/games/math/exact_fraction.dart';
import 'package:cognivia/games/math/math_matrix_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks have one exact solution from their displayed sums and givens',
    () {
      for (final tier in MathMatrixTier.values) {
        final size = tier.size;
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = MathMatrixDeck(seed: seed, tier: tier);
          final repeat = MathMatrixDeck(seed: seed, tier: tier);
          expect(deck.panels, hasLength(tier.rounds));
          for (final (index, panel) in deck.panels.indexed) {
            expect(panel.holes, hasLength(tier.holes));
            expect(panel.solution, repeat.panels[index].solution);
            expect(panel.holes, repeat.panels[index].holes);
            final holes = panel.holes.toList();
            List<int> equation(Iterable<int> cells, int total) {
              final involved = cells.toSet();
              final sum = involved
                  .where((cell) => !panel.holes.contains(cell))
                  .fold(0, (total, cell) => total + panel.solution[cell]);
              return [
                for (final cell in holes) involved.contains(cell) ? 1 : 0,
                total - sum,
              ];
            }

            final system = [
              for (var row = 0; row < size; row++)
                equation(
                  Iterable.generate(size, (column) => row * size + column),
                  panel.rowTotal(row),
                ),
              for (var col = 0; col < size; col++)
                equation(
                  Iterable.generate(size, (row) => row * size + col),
                  panel.columnTotal(col),
                ),
              if (tier.diagonals) ...[
                equation(
                  Iterable.generate(size, (index) => index * (size + 1)),
                  panel.diagonalTotal(falling: true),
                ),
                equation(
                  Iterable.generate(size, (index) => (index + 1) * (size - 1)),
                  panel.diagonalTotal(falling: false),
                ),
              ],
            ];
            final result = _solve(system, holes.length);
            expect(
              result,
              holes.map((cell) => ExactFraction(panel.solution[cell])),
            );
            if (tier.diagonals) {
              expect(_solve(system.take(size * 2), holes.length), isNull);
            }
          }
        }
      }
    },
  );

  test(
    'selection isolates drafts and a single wrong cell does not earn a matrix point',
    () {
      final run = MathMatrixRun(MathMatrixDeck.practice());
      expect(run.apply(MathMatrixRun.checkAction), isFalse);
      expect(run.apply(MathMatrixRun.signAction), isFalse);
      for (final action in [
        '1',
        '3',
        MathMatrixRun.eraseAction,
        MathMatrixRun.cellAction(1),
        '6',
        MathMatrixRun.cellAction(4),
        '1',
      ]) {
        expect(run.apply(action), isTrue);
      }
      expect(run.entered(0), 1);
      expect(run.entered(1), 6);
      expect(run.apply(MathMatrixRun.checkAction), isTrue);
      expect(run.complete, isTrue);
      expect(run.correct, isFalse);
      expect(run.scoredCells, 3);
      expect(run.rightCells, 2);
      expect(run.points, 0);
    },
  );
}

List<ExactFraction>? _solve(Iterable<List<int>> system, int variables) {
  final rows = [
    for (final input in system) input.map(ExactFraction.new).toList(),
  ];
  for (var variable = 0; variable < variables; variable++) {
    final pivotRow = rows.indexWhere(
      (row) => row[variable].numerator != BigInt.zero,
      variable,
    );
    if (pivotRow < 0) return null;
    final pivot = rows[pivotRow];
    rows[pivotRow] = rows[variable];
    rows[variable] = pivot;
    final scale = pivot[variable];
    for (var column = variable; column <= variables; column++) {
      pivot[column] = pivot[column] / scale;
    }
    for (var r = 0; r < rows.length; r++) {
      if (r == variable) continue;
      final factor = rows[r][variable];
      if (factor.numerator == BigInt.zero) continue;
      for (var column = variable; column <= variables; column++) {
        rows[r][column] = rows[r][column] - pivot[column] * factor;
      }
    }
  }
  return [for (var r = 0; r < variables; r++) rows[r][variables]];
}

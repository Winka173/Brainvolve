import 'package:cognivia/games/math/exact_fraction.dart';
import 'package:cognivia/games/math/number_tower_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks disclose enough independent clues for one complete tower',
    () {
      for (final tier in NumberTowerTier.values) {
        final height = tier.height;
        final cells = towerCell(height, 0);
        final sources = [
          for (var basis = 0; basis < height; basis++)
            _tower([
              for (var column = 0; column < height; column++)
                column == basis ? 1 : 0,
            ]),
        ];
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = NumberTowerDeck(seed: seed, tier: tier);
          final copy = NumberTowerDeck(seed: seed, tier: tier);
          expect(deck.panels.length, tier.rounds);
          for (final (index, panel) in deck.panels.indexed) {
            expect(panel.solution.length, cells);
            expect(panel.holes.length, tier.holes);
            expect(panel.holes.any((cell) => cell >= cells - height), isTrue);
            expect(panel.holes, copy.panels[index].holes);
            expect(panel.tiles, copy.panels[index].tiles);
            final clues = [
              for (var cell = 0; cell < cells; cell++)
                if (!panel.holes.contains(cell))
                  [
                    for (final source in sources) ExactFraction(source[cell]),
                    ExactFraction(panel.solution[cell]),
                  ],
            ];
            expect(
              _solve(clues, height),
              panel.solution.skip(cells - height).map(ExactFraction.new),
            );
            expect(
              _tower(panel.solution.sublist(cells - height)),
              panel.solution,
            );
            final inventory = [...panel.tiles];
            final required = panel.holes
                .map((cell) => panel.solution[cell])
                .toSet();
            for (final cell in panel.holes) {
              expect(inventory.remove(panel.solution[cell]), isTrue);
            }
            expect(inventory.length, tier.decoys);
            expect(
              inventory.every((value) => !required.contains(value)),
              isTrue,
            );
          }
        }
      }
    },
  );

  test(
    'moves an existing tile without copying it and grades each cell exactly once',
    () {
      final run = NumberTowerRun(NumberTowerDeck.practice());
      expect(run.apply(NumberTowerRun.checkAction), isFalse);
      expect(run.apply(NumberTowerRun.tileAction(2)), isTrue);
      expect(run.picked(1), 9);
      expect(run.active, 4);
      expect(run.apply(NumberTowerRun.tileAction(2)), isTrue);
      expect(run.picked(1), isNull);
      expect(run.picked(4), 9);
      expect(run.apply(NumberTowerRun.tileAction(2)), isTrue);
      expect(run.apply(NumberTowerRun.tileAction(0)), isTrue);
      expect(run.apply(NumberTowerRun.checkAction), isTrue);
      expect(run.correct, isTrue);
      expect(
        (run.wins, run.rightCells, run.scoredCells, run.points),
        (1, 2, 2, 100),
      );
      expect(run.apply(NumberTowerRun.checkAction), isFalse);
    },
  );
}

List<int> _tower(List<int> bottom) {
  final rows = [bottom];
  while (rows.last.length > 1) {
    final row = rows.last;
    rows.add([for (var i = 1; i < row.length; i++) row[i - 1] + row[i]]);
  }
  return rows.reversed.expand((row) => row).toList();
}

List<ExactFraction> _solve(List<List<ExactFraction>> matrix, int count) {
  final zero = ExactFraction(0);
  for (var col = 0; col < count; col++) {
    final pivot = matrix.indexWhere((row) => row[col] != zero, col);
    expect(pivot, greaterThanOrEqualTo(col));
    final swap = matrix[col];
    matrix[col] = matrix[pivot];
    matrix[pivot] = swap;
    final basis = matrix[col];
    final scale = basis[col];
    for (var x = col; x <= count; x++) {
      basis[x] = basis[x] / scale;
    }
    for (var row = 0; row < matrix.length; row++) {
      if (row == col) continue;
      final factor = matrix[row][col];
      if (factor == zero) continue;
      for (var x = col; x <= count; x++) {
        matrix[row][x] = matrix[row][x] - factor * basis[x];
      }
    }
  }
  return matrix.take(count).map((row) => row.last).toList();
}

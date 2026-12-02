import 'package:cognivia/games/logic/mini_sudoku_rules.dart';
import 'package:flutter_test/flutter_test.dart';

bool _isValidGrid(SudokuSize size, List<int> grid) {
  final side = size.side;
  final digits = {for (var digit = 1; digit <= side; digit++) digit};
  for (var line = 0; line < side; line++) {
    final row = {for (var col = 0; col < side; col++) grid[line * side + col]};
    final col = {for (var row = 0; row < side; row++) grid[row * side + line]};
    if (!row.containsAll(digits) || !col.containsAll(digits)) return false;
  }
  for (var row = 0; row < side; row += size.boxRows) {
    for (var col = 0; col < side; col += size.boxColumns) {
      final box = {
        for (var r = row; r < row + size.boxRows; r++)
          for (var c = col; c < col + size.boxColumns; c++) grid[r * side + c],
      };
      if (!box.containsAll(digits)) return false;
    }
  }
  return true;
}

void main() {
  test(
    'an independent solver finds no second solution for 45 seeded boards',
    () {
      for (final size in SudokuSize.values) {
        for (var seed = 1; seed <= 15; seed++) {
          final puzzle = SudokuPuzzle(seed: seed, size: size);
          expect(_countTwoSolutions([...puzzle.givens], size), 1);
        }
      }
    },
  );

  test(
    'seeded boards have consistent clues, a valid solution, and no second solution',
    () {
      for (final size in SudokuSize.values) {
        for (var seed = 1; seed <= 75; seed++) {
          final puzzle = SudokuPuzzle(seed: seed, size: size);
          final replay = SudokuPuzzle(seed: seed, size: size);
          expect(puzzle.givens, replay.givens);
          expect(_isValidGrid(size, puzzle.solution), isTrue);
          expect(
            puzzle.givens.where((digit) => digit == 0).length,
            greaterThanOrEqualTo(size.side),
          );
          expect(
            puzzle.givens.where((digit) => digit != 0).length,
            lessThanOrEqualTo(size.targetClues + 4),
          );
          for (final (index, clue) in puzzle.givens.indexed) {
            expect(clue == 0 || puzzle.solution[index] == clue, isTrue);
          }
          expect(SudokuSolver.countSolutions(size, puzzle.givens), 1);
        }
      }
    },
  );

  test(
    'the solver distinguishes multiple solutions, duplicates and invalid cells',
    () {
      final blank = List.filled(16, 0);
      expect(SudokuSolver.countSolutions(SudokuSize.mini, blank), 2);
      blank[0] = blank[1] = 1;
      expect(SudokuSolver.countSolutions(SudokuSize.mini, blank), 0);
      expect(
        () => SudokuSolver.countSolutions(SudokuSize.mini, [2]),
        throwsArgumentError,
      );
      blank[0] = 5;
      expect(
        () => SudokuSolver.countSolutions(SudokuSize.mini, blank),
        throwsArgumentError,
      );
    },
  );

  test(
    'fixed clues, notes and clear have distinct effects on the playable board',
    () {
      final puzzle = SudokuPuzzle(seed: 32, size: SudokuSize.mini);
      final run = SudokuRun(puzzle);
      final fixed = puzzle.givens.indexWhere((digit) => digit != 0);
      final open = puzzle.givens.indexOf(0);
      expect(run.place(fixed, 1), isFalse);
      expect(run.toggleNote(fixed, 2), isFalse);
      expect(run.toggleNote(open, 2), isTrue);
      expect(run.notesAt(open), {2});
      expect(run.values[open], 0);
      expect(run.place(open, puzzle.solution[open]), isTrue);
      expect(run.notesAt(open), isEmpty);
      expect(run.toggleNote(open, 2), isFalse);
      expect(run.place(open, 0), isTrue);
      expect(run.values[open], 0);
      expect(run.mistakes, 0);
      for (final (index, digit) in puzzle.solution.indexed) {
        if (puzzle.givens[index] == 0) expect(run.place(index, digit), isTrue);
      }
      expect(run.complete, isTrue);
      expect(run.points, 100);
      expect(run.place(open, 0), isFalse);
    },
  );
}

int _countTwoSolutions(List<int> board, SudokuSize size) {
  final side = size.side;
  final choices = <int, Set<int>>{};
  for (final (cell, value) in board.indexed) {
    if (value != 0) continue;
    final row = cell ~/ side;
    final col = cell % side;
    final banned = {
      for (final (other, digit) in board.indexed)
        if (other ~/ side == row ||
            other % side == col ||
            (other ~/ side ~/ size.boxRows == row ~/ size.boxRows &&
                other % side ~/ size.boxColumns == col ~/ size.boxColumns))
          digit,
    };
    choices[cell] = {
      for (var digit = 1; digit <= side; digit++)
        if (!banned.contains(digit)) digit,
    };
  }
  if (choices.isEmpty) return 1;
  final branch = choices.entries.reduce(
    (a, b) => a.value.length <= b.value.length ? a : b,
  );
  var count = 0;
  for (final digit in branch.value) {
    board[branch.key] = digit;
    count += _countTwoSolutions(board, size);
    if (count > 1) break;
  }
  board[branch.key] = 0;
  return count;
}

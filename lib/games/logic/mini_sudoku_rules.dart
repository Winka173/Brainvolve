import '../framework/seeded_random.dart';

enum SudokuSize {
  mini(side: 4, boxRows: 2, boxColumns: 2, targetClues: 7),
  standard(side: 6, boxRows: 2, boxColumns: 3, targetClues: 16),
  full(side: 9, boxRows: 3, boxColumns: 3, targetClues: 32);

  const SudokuSize({
    required this.side,
    required this.boxRows,
    required this.boxColumns,
    required this.targetClues,
  });

  final int side;
  final int boxRows;
  final int boxColumns;
  final int targetClues;

  int get cellCount => side * side;

  String get tier => const ['starter', 'standard', 'advanced'][index];

  int boxAt(int row, int column) =>
      row ~/ boxRows * (side ~/ boxColumns) + column ~/ boxColumns;
}

final class SudokuPuzzle {
  factory SudokuPuzzle({required int seed, required SudokuSize size}) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final rows = _shuffleAxis(random, size.side, size.boxRows);
    final columns = _shuffleAxis(random, size.side, size.boxColumns);
    final digits = List.generate(size.side, (index) => index + 1);
    random.shuffle(digits);
    final solution = [
      for (final row in rows)
        for (final column in columns)
          digits[(row * size.boxColumns + row ~/ size.boxRows + column) %
              size.side],
    ];
    final givens = [...solution];
    final positions = List.generate(size.cellCount, (index) => index);
    random.shuffle(positions);
    var clues = size.cellCount;
    for (final position in positions) {
      givens[position] = 0;
      if (SudokuSolver.countSolutions(size, givens) == 1) {
        clues--;
        if (clues == size.targetClues) break;
      } else {
        givens[position] = solution[position];
      }
    }
    return SudokuPuzzle._(
      size: size,
      givens: List.unmodifiable(givens),
      solution: List.unmodifiable(solution),
    );
  }

  const SudokuPuzzle._({
    required this.size,
    required this.givens,
    required this.solution,
  });

  static const gameId = 'LOG06';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  static const practice = SudokuPuzzle._(
    size: SudokuSize.mini,
    givens: [1, 2, 0, 4, 3, 0, 1, 2, 2, 1, 4, 3, 4, 3, 2, 1],
    solution: [1, 2, 3, 4, 3, 4, 1, 2, 2, 1, 4, 3, 4, 3, 2, 1],
  );

  final SudokuSize size;
  final List<int> givens;
  final List<int> solution;

  static List<int> _shuffleAxis(SeededRandom random, int side, int groupSize) {
    final groups = List.generate(side ~/ groupSize, (index) => index);
    random.shuffle(groups);
    final axis = <int>[];
    for (final group in groups) {
      final lines = List.generate(
        groupSize,
        (index) => group * groupSize + index,
      );
      random.shuffle(lines);
      axis.addAll(lines);
    }
    return axis;
  }
}

/// Counts completions up to a supplied limit. The puzzle's array stays intact.
final class SudokuSolver {
  static int countSolutions(
    SudokuSize size,
    List<int> givens, {
    int limit = 2,
  }) {
    if (givens.length != size.cellCount ||
        givens.any((digit) => digit < 0 || digit > size.side) ||
        limit < 1) {
      throw ArgumentError('Invalid Sudoku board or search limit.');
    }
    final solver = _SudokuSearch(size, [...givens]);
    if (!solver.initialize()) return 0;
    return solver.count(limit);
  }
}

final class _SudokuSearch {
  _SudokuSearch(this.size, this.grid)
    : rows = List.filled(size.side, 0),
      columns = List.filled(size.side, 0),
      boxes = List.filled(size.side, 0),
      allDigits = (1 << size.side) - 1;

  final SudokuSize size;
  final List<int> grid;
  final List<int> rows;
  final List<int> columns;
  final List<int> boxes;
  final int allDigits;

  bool initialize() {
    for (final (index, value) in grid.indexed) {
      if (value == 0) continue;
      final row = index ~/ size.side;
      final column = index % size.side;
      final box = size.boxAt(row, column);
      final bit = 1 << (value - 1);
      if (((rows[row] | columns[column] | boxes[box]) & bit) != 0) return false;
      rows[row] |= bit;
      columns[column] |= bit;
      boxes[box] |= bit;
    }
    return true;
  }

  int count(int limit) {
    var index = -1;
    var options = 0;
    var shortest = size.side + 1;
    for (var cell = 0; cell < grid.length; cell++) {
      if (grid[cell] != 0) continue;
      final row = cell ~/ size.side;
      final column = cell % size.side;
      final box = size.boxAt(row, column);
      final choices = allDigits & ~(rows[row] | columns[column] | boxes[box]);
      if (choices == 0) return 0;
      final length = _population(choices);
      if (length >= shortest) continue;
      index = cell;
      options = choices;
      shortest = length;
      if (length == 1) break;
    }
    if (index == -1) return 1;
    final row = index ~/ size.side;
    final column = index % size.side;
    final box = size.boxAt(row, column);
    var found = 0;
    while (options != 0 && found < limit) {
      final bit = options & -options;
      options ^= bit;
      grid[index] = bit.bitLength;
      rows[row] |= bit;
      columns[column] |= bit;
      boxes[box] |= bit;
      found += count(limit - found);
      rows[row] ^= bit;
      columns[column] ^= bit;
      boxes[box] ^= bit;
    }
    grid[index] = 0;
    return found;
  }

  static int _population(int mask) {
    var count = 0;
    for (; mask != 0; mask &= mask - 1) {
      count++;
    }
    return count;
  }
}

final class SudokuRun {
  SudokuRun(this.puzzle)
    : _values = [...puzzle.givens],
      _notes = List.filled(puzzle.size.cellCount, 0);

  static const scoreVersion = 1;
  final SudokuPuzzle puzzle;
  final List<int> _values;
  final List<int> _notes;
  int _mistakes = 0;
  int _hints = 0;

  List<int> get values => List.unmodifiable(_values);
  int get mistakes => _mistakes;
  int get hints => _hints;
  int get points => (100 - 2 * _mistakes - 8 * _hints).clamp(0, 100);
  int get filled => _values.where((digit) => digit != 0).length;
  bool get complete =>
      _values.indexed.every((entry) => entry.$2 == puzzle.solution[entry.$1]);

  bool isFixed(int cell) => puzzle.givens[cell] != 0;
  int valueAt(int cell) => _values[cell];

  bool place(int cell, int value) {
    if (!_editable(cell) ||
        value < 0 ||
        value > puzzle.size.side ||
        _values[cell] == value) {
      return false;
    }
    _values[cell] = value;
    _notes[cell] = 0;
    if (value != 0 && value != puzzle.solution[cell]) _mistakes++;
    return true;
  }

  bool toggleNote(int cell, int value) {
    if (!_editable(cell) ||
        _values[cell] != 0 ||
        value < 1 ||
        value > puzzle.size.side) {
      return false;
    }
    _notes[cell] ^= 1 << (value - 1);
    return true;
  }

  Set<int> notesAt(int cell) => {
    for (var digit = 1; digit <= puzzle.size.side; digit++)
      if ((_notes[cell] & (1 << (digit - 1))) != 0) digit,
  };

  bool hint(int cell) {
    if (!_editable(cell) || _values[cell] == puzzle.solution[cell]) {
      return false;
    }
    _hints++;
    _values[cell] = puzzle.solution[cell];
    _notes[cell] = 0;
    return true;
  }

  bool hasConflict(int cell) {
    final value = _values[cell];
    if (value == 0) return false;
    final size = puzzle.size;
    final row = cell ~/ size.side;
    final column = cell % size.side;
    final box = size.boxAt(row, column);
    for (final (position, digit) in _values.indexed) {
      if (position == cell || digit != value) continue;
      final r = position ~/ size.side;
      final c = position % size.side;
      if (row == r || column == c || box == size.boxAt(r, c)) return true;
    }
    return false;
  }

  bool _editable(int cell) =>
      cell >= 0 && cell < _values.length && !isFixed(cell) && !complete;
}

import '../framework/seeded_random.dart';
import 'grid_puzzle.dart';

/// Logic Mines: numbers say how many of the eight neighbours hold a mine;
/// flag every mine among the blank cells. Each puzzle has one answer, so
/// it can always be solved without guessing.
enum LogicMinesTier {
  starter(5, 4, 4, 2),
  standard(6, 6, 7, 2),
  advanced(7, 9, 11, 2);

  const LogicMinesTier(this.size, this.mines, this.hiddenSafe, this.rounds);

  final int size;
  final int mines;

  /// Safe cells left blank (without their number).
  final int hiddenSafe;
  final int rounds;
}

final class LogicMinesPuzzle extends GridPuzzle {
  LogicMinesPuzzle._(this.size, this.mineCells, this.blank)
    : solution = List.unmodifiable([
        for (var i = 0; i < size * size; i++) mineCells.contains(i) ? 1 : 2,
      ]);

  /// Cell states: unmarked, flagged as a mine, marked safe.
  static const unmarked = 0, flag = 1, safe = 2;

  final int size;
  final Set<int> mineCells;

  /// Cells shown blank: every mine plus the hidden safe cells.
  final Set<int> blank;
  @override
  final List<int> solution;

  @override
  int get rows => size;
  @override
  int get cols => size;
  @override
  int get states => 3;
  @override
  List<int?> get givens => [
    for (var i = 0; i < size * size; i++) blank.contains(i) ? null : safe,
  ];

  /// Unmarked counts as safe; only flags must match mines exactly.
  @override
  bool accepts(int cell, int value) =>
      (value == flag) == mineCells.contains(cell);

  Iterable<int> neighbours(int cell) sync* {
    final r = cell ~/ size, c = cell % size;
    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        final nr = r + dr, nc = c + dc;
        if ((dr != 0 || dc != 0) &&
            nr >= 0 &&
            nc >= 0 &&
            nr < size &&
            nc < size) {
          yield nr * size + nc;
        }
      }
    }
  }

  /// The number shown in a revealed cell.
  int number(int cell) => neighbours(cell).where(mineCells.contains).length;

  /// How many mine layouts fit the shown numbers and mine count (up to 2).
  int countLayouts() => _count(this, mineCells.length);
}

int _count(LogicMinesPuzzle p, int mines) {
  final unknown = p.blank.toList()..sort();
  final shown = [
    for (var i = 0; i < p.size * p.size; i++)
      if (!p.blank.contains(i)) i,
  ];
  final need = {for (final s in shown) s: p.number(s)};
  final placed = <int>{};
  var count = 0;
  bool feasible(int next) {
    for (final s in shown) {
      var have = 0, open = 0;
      for (final n in p.neighbours(s)) {
        if (placed.contains(n)) {
          have++;
        } else if (p.blank.contains(n) && unknown.indexOf(n) >= next) {
          open++;
        }
      }
      if (have > need[s]! || have + open < need[s]!) return false;
    }
    return true;
  }

  void go(int i) {
    if (count > 1) return;
    if (!feasible(i)) return;
    final left = unknown.length - i;
    if (placed.length > mines || placed.length + left < mines) return;
    if (i == unknown.length) {
      if (placed.length == mines) count++;
      return;
    }
    placed.add(unknown[i]);
    go(i + 1);
    placed.remove(unknown[i]);
    go(i + 1);
  }

  go(0);
  return count;
}

final class LogicMinesDeck {
  LogicMinesDeck({required int seed, required this.tier})
    : puzzles = _generate(seed, tier);

  LogicMinesDeck.practice()
    : tier = LogicMinesTier.starter,
      puzzles = List.unmodifiable([
        _make(SeededRandom(11), LogicMinesTier.starter),
      ]);

  static const gameId = 'LOG22';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final LogicMinesTier tier;
  final List<LogicMinesPuzzle> puzzles;

  static List<LogicMinesPuzzle> _generate(int seed, LogicMinesTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++) _make(random, tier),
    ]);
  }

  /// Places mines, then blanks safe cells one at a time while the layout
  /// stays the only one that fits.
  static LogicMinesPuzzle _make(SeededRandom random, LogicMinesTier tier) {
    final n = tier.size;
    while (true) {
      final cells = List.generate(n * n, (i) => i);
      random.shuffle(cells);
      final mines = cells.take(tier.mines).toSet();
      final blank = {...mines};
      final safe = cells.skip(tier.mines).toList();
      var hidden = 0;
      for (final cell in safe) {
        if (hidden == tier.hiddenSafe) break;
        final trial = LogicMinesPuzzle._(n, mines, {...blank, cell});
        if (trial.countLayouts() == 1) {
          blank.add(cell);
          hidden++;
        }
      }
      if (hidden == tier.hiddenSafe) {
        return LogicMinesPuzzle._(n, mines, blank);
      }
    }
  }
}

typedef LogicMinesRun = GridPuzzleRun<LogicMinesPuzzle>;

const logicMinesScoreVersion = 1;

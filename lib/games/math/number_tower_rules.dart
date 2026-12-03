import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum NumberTowerTier {
  starter(4, 3, 2, 1, 9),
  standard(5, 4, 5, 2, 16),
  advanced(6, 5, 8, 3, 19);

  const NumberTowerTier(
    this.rounds,
    this.height,
    this.holes,
    this.decoys,
    this.range,
  );

  final int rounds;
  final int height;
  final int holes;
  final int decoys;
  final int range;
}

int towerCell(int row, int column) => row * (row + 1) ~/ 2 + column;

final class TowerPanel {
  TowerPanel(
    this.tier,
    Iterable<int> solution,
    Iterable<int> holes,
    Iterable<int> tiles,
  ) : solution = List.unmodifiable(solution),
      holes = Set.unmodifiable(holes),
      tiles = List.unmodifiable(tiles);

  final NumberTowerTier tier;
  final List<int> solution;
  final Set<int> holes;
  final List<int> tiles;
}

final class NumberTowerDeck {
  NumberTowerDeck({required int seed, required NumberTowerTier tier})
    : panels = _generate(seed, tier);

  NumberTowerDeck.practice()
    : panels = List.unmodifiable([
        TowerPanel(
          NumberTowerTier.starter,
          const [21, 9, 12, 4, 5, 7],
          const {1, 4},
          const [5, 11, 9],
        ),
      ]);

  static const gameId = 'MAT12';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<TowerPanel> panels;

  static List<TowerPanel> _generate(int seed, NumberTowerTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final coefficients = _coefficients(tier.height);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _panel(random, tier, coefficients),
    ]);
  }

  static List<List<int>> _coefficients(int height) {
    final cells = List.generate(
      towerCell(height, 0),
      (_) => List.filled(height, 0),
    );
    for (var row = height - 1; row >= 0; row--) {
      for (var column = 0; column <= row; column++) {
        final vector = cells[towerCell(row, column)];
        if (row == height - 1) {
          vector[column] = 1;
        } else {
          final left = cells[towerCell(row + 1, column)];
          final right = cells[towerCell(row + 1, column + 1)];
          for (var index = 0; index < height; index++) {
            vector[index] = left[index] + right[index];
          }
        }
      }
    }
    return cells;
  }

  static TowerPanel _panel(
    SeededRandom random,
    NumberTowerTier tier,
    List<List<int>> coefficients,
  ) {
    final height = tier.height;
    final bottom = List.generate(
      height,
      (_) => tier == NumberTowerTier.advanced
          ? random.next(2 * tier.range + 1) - tier.range
          : 1 + random.next(tier.range),
    );
    final solution = [
      for (final vector in coefficients)
        vector.indexed.fold<int>(
          0,
          (sum, pair) => sum + pair.$2 * bottom[pair.$1],
        ),
    ];
    final bottomStart = towerCell(height - 1, 0);
    // The apex and the other bottom clues can always determine this hidden cell.
    final hiddenBottom = bottomStart + random.next(height);
    final candidates = [
      for (var cell = 1; cell < solution.length; cell++)
        if (cell != hiddenBottom) cell,
    ];
    random.shuffle(candidates);
    final shown = {0};
    for (final cell in candidates) {
      if (shown.length == height) break;
      if (_rank([...shown, cell].map((id) => coefficients[id]), height) >
          shown.length) {
        shown.add(cell);
      }
    }
    final spare = candidates.where((cell) => !shown.contains(cell)).toList();
    shown.addAll(spare.take(solution.length - tier.holes - height));
    final holes = {
      for (var cell = 0; cell < solution.length; cell++)
        if (!shown.contains(cell)) cell,
    };
    final tiles = [for (final cell in holes) solution[cell]];
    final unavailable = tiles.toSet();
    final start = solution.reduce((a, b) => a > b ? a : b);
    var next = start + 1 + random.next(3);
    for (var decoy = 0; decoy < tier.decoys; decoy++) {
      // Alternate nearby missing values and guaranteed distinct upper values.
      var candidate =
          solution[holes.elementAt(random.next(holes.length))] +
          (decoy.isEven ? 1 : -1);
      if (unavailable.contains(candidate)) candidate = next++;
      while (!unavailable.add(candidate)) {
        candidate = next++;
      }
      tiles.add(candidate);
    }
    random.shuffle(tiles);
    return TowerPanel(tier, solution, holes, tiles);
  }

  static int _rank(Iterable<List<int>> vectors, int columns) {
    final matrix = vectors.map((vector) => vector.toList()).toList();
    var rank = 0;
    for (var column = 0; column < columns; column++) {
      final swap = matrix.indexWhere((row) => row[column] != 0, rank);
      if (swap < 0) continue;
      final pivot = matrix[swap];
      matrix[swap] = matrix[rank];
      matrix[rank] = pivot;
      for (var lower = rank + 1; lower < matrix.length; lower++) {
        final row = matrix[lower];
        final factor = row[column];
        if (factor == 0) continue;
        for (var right = column; right < columns; right++) {
          row[right] = row[right] * pivot[column] - pivot[right] * factor;
        }
      }
      rank++;
      if (rank == matrix.length) break;
    }
    return rank;
  }
}

final class NumberTowerRun implements RoundRun {
  NumberTowerRun(this.deck) {
    _active = panel.holes.first;
  }

  static const scoreVersion = 1;
  static const clearAction = 'x';
  static const checkAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;
  static String cellAction(int cell) => String.fromCharCode(65 + cell);
  static String tileAction(int tile) => String.fromCharCode(97 + tile);

  final NumberTowerDeck deck;
  final _filled = <int, int>{};
  late int _active;
  var _round = 0;
  var _wins = 0;
  var _rightCells = 0;
  var _scoredCells = 0;
  var _reviewing = false;

  TowerPanel get panel => deck.panels[round];
  Map<int, int> get filled => Map.unmodifiable(_filled);
  int get active => _active;
  int get wins => _wins;
  int get rightCells => _rightCells;
  int get scoredCells => _scoredCells;
  int? picked(int cell) =>
      _filled[cell] == null ? null : panel.tiles[_filled[cell]!];

  @override
  int get round => _round;
  @override
  int get roundCount => deck.panels.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct =>
      reviewing &&
      panel.holes.every((cell) => picked(cell) == panel.solution[cell]);
  @override
  int get points => (100 * wins / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == clearAction) return _filled.containsKey(active);
    if (action == checkAction) return _filled.length == panel.holes.length;
    if (action.length != 1) return false;
    final code = action.codeUnitAt(0);
    final cell = code - 65;
    final tile = code - 97;
    return (cell != active && panel.holes.contains(cell)) ||
        (tile >= 0 && tile < panel.tiles.length && tile != _filled[active]);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _filled.clear();
        _active = panel.holes.first;
        _reviewing = false;
      case clearAction:
        _filled.remove(active);
      case checkAction:
        _reviewing = true;
        _scoredCells += panel.holes.length;
        _rightCells += panel.holes
            .where((cell) => picked(cell) == panel.solution[cell])
            .length;
        if (correct) _wins++;
      default:
        final code = action.codeUnitAt(0);
        if (code < 97) {
          _active = code - 65;
        } else {
          final tile = code - 97;
          _filled.removeWhere((_, selected) => selected == tile);
          _filled[active] = tile;
          _active =
              panel.holes
                  .where((cell) => !_filled.containsKey(cell))
                  .firstOrNull ??
              active;
        }
    }
    return true;
  }
}

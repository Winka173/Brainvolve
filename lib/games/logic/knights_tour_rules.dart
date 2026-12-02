import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum KnightsTourTier {
  starter(3, 4, 5, 16),
  standard(4, 5, 5, 22),
  advanced(5, 6, 6, 32);

  const KnightsTourTier(this.rounds, this.rows, this.columns, this.openCells);

  final int rounds;
  final int rows;
  final int columns;
  final int openCells;
}

final class KnightsTourPuzzle {
  KnightsTourPuzzle(this.tier, Iterable<int> path)
    : witness = List.unmodifiable(path),
      open = Set.unmodifiable(path);

  final KnightsTourTier tier;
  final List<int> witness;
  final Set<int> open;

  int get start => witness.first;

  static bool isStep(int from, int to, int columns) {
    final dy = (from ~/ columns - to ~/ columns).abs();
    final dx = (from % columns - to % columns).abs();
    return (dy == 1 && dx == 2) || (dy == 2 && dx == 1);
  }
}

final class KnightsTourDeck {
  KnightsTourDeck({required int seed, required KnightsTourTier tier})
    : puzzles = _generate(seed, tier);

  KnightsTourDeck.practice()
    : puzzles = List.unmodifiable([
        KnightsTourPuzzle(
          KnightsTourTier.starter,
          _witnesses[KnightsTourTier.starter]!.first.take(16),
        ),
      ]);

  static const gameId = 'LOG17';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<KnightsTourPuzzle> puzzles;

  // Open tours of the full rectangles. A contiguous segment has a valid tour
  // of precisely its retained squares after any board symmetry.
  static const _witnesses = {
    KnightsTourTier.starter: [
      [4, 13, 16, 5, 2, 9, 18, 11, 0, 7, 10, 1, 8, 19, 12, 15, 6, 3, 14, 17],
      [1, 10, 17, 14, 3, 6, 15, 12, 19, 8, 11, 0, 7, 4, 13, 16, 5, 2, 9, 18],
      [19, 8, 1, 10, 17, 14, 3, 6, 15, 12, 5, 16, 13, 4, 7, 0, 11, 18, 9, 2],
      [18, 9, 2, 11, 0, 7, 4, 13, 16, 5, 12, 19, 8, 1, 10, 17, 14, 3, 6, 15],
    ],
    KnightsTourTier.standard: [
      [
        12,
        23,
        14,
        3,
        6,
        15,
        22,
        19,
        8,
        1,
        10,
        21,
        18,
        9,
        2,
        5,
        16,
        7,
        0,
        11,
        20,
        17,
        24,
        13,
        4,
      ],
      [
        4,
        13,
        24,
        17,
        20,
        11,
        0,
        7,
        18,
        9,
        2,
        5,
        16,
        23,
        14,
        3,
        6,
        15,
        22,
        19,
        8,
        1,
        12,
        21,
        10,
      ],
      [
        18,
        21,
        10,
        1,
        8,
        19,
        22,
        15,
        6,
        3,
        14,
        23,
        12,
        9,
        2,
        5,
        16,
        7,
        0,
        11,
        20,
        17,
        24,
        13,
        4,
      ],
      [
        10,
        1,
        8,
        19,
        22,
        15,
        6,
        3,
        14,
        23,
        16,
        5,
        12,
        21,
        18,
        9,
        2,
        11,
        20,
        17,
        24,
        13,
        4,
        7,
        0,
      ],
    ],
    KnightsTourTier.advanced: [
      [
        24,
        32,
        28,
        17,
        4,
        8,
        0,
        13,
        2,
        6,
        19,
        30,
        26,
        34,
        21,
        10,
        23,
        15,
        11,
        3,
        7,
        18,
        31,
        27,
        35,
        22,
        14,
        1,
        12,
        25,
        33,
        29,
        16,
        20,
        9,
        5,
      ],
      [
        8,
        0,
        13,
        24,
        32,
        28,
        17,
        4,
        15,
        2,
        6,
        19,
        30,
        26,
        34,
        23,
        10,
        21,
        29,
        33,
        25,
        12,
        1,
        9,
        5,
        16,
        20,
        7,
        3,
        11,
        22,
        35,
        27,
        31,
        18,
        14,
      ],
      [
        3,
        11,
        22,
        35,
        27,
        31,
        18,
        7,
        15,
        4,
        17,
        28,
        32,
        24,
        20,
        33,
        29,
        16,
        5,
        9,
        1,
        12,
        25,
        14,
        6,
        2,
        10,
        23,
        34,
        21,
        13,
        0,
        8,
        19,
        30,
        26,
      ],
      [
        15,
        4,
        17,
        28,
        32,
        24,
        13,
        0,
        8,
        12,
        1,
        9,
        5,
        16,
        29,
        21,
        25,
        33,
        20,
        7,
        3,
        11,
        22,
        35,
        27,
        31,
        18,
        14,
        6,
        2,
        10,
        23,
        34,
        26,
        30,
        19,
      ],
    ],
  };

  static final _variants = {
    for (final tier in KnightsTourTier.values) tier: _buildVariants(tier),
  };

  static List<KnightsTourPuzzle> _buildVariants(KnightsTourTier tier) {
    final boards = <String, KnightsTourPuzzle>{};
    final gap = tier.rows * tier.columns - tier.openCells;
    final symmetryCount = tier.rows == tier.columns ? 8 : 4;
    for (final witness in _witnesses[tier]!) {
      for (var offset = 0; offset <= gap; offset++) {
        final segment = witness.skip(offset).take(tier.openCells);
        for (var symmetry = 0; symmetry < symmetryCount; symmetry++) {
          final route = segment
              .map((cell) => _transform(tier, cell, symmetry))
              .toList();
          for (final path in [route, route.reversed]) {
            final key = '${path.first}/${path.toList()..sort()}';
            boards.putIfAbsent(key, () => KnightsTourPuzzle(tier, path));
          }
        }
      }
    }
    return List.unmodifiable(boards.values);
  }

  static List<KnightsTourPuzzle> _generate(int seed, KnightsTourTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final choices = _variants[tier]!.toList();
    SeededRandom(seed).shuffle(choices);
    return List.unmodifiable(choices.take(tier.rounds));
  }

  static int _transform(KnightsTourTier tier, int cell, int symmetry) {
    var row = cell ~/ tier.columns;
    var column = cell % tier.columns;
    if (symmetry & 4 != 0) (row, column) = (column, row);
    if (symmetry & 2 != 0) row = tier.rows - row - 1;
    if (symmetry & 1 != 0) column = tier.columns - column - 1;
    return row * tier.columns + column;
  }
}

final class KnightsTourRun implements RoundRun {
  KnightsTourRun(this.deck) : _path = [deck.puzzles.first.start];

  static const scoreVersion = 1;
  static const undoAction = '!';
  static const advanceAction = ChoiceRun.advanceAction;

  final KnightsTourDeck deck;
  final List<int> _path;
  var _round = 0;
  var _effort = 0;
  var _total = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _path.length == puzzle.open.length;
  @override
  bool get correct => reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (_total / roundCount).round();

  KnightsTourPuzzle get puzzle => deck.puzzles[round];
  List<int> get path => List.unmodifiable(_path);
  int get current => _path.last;
  int get effort => _effort;
  int get roundPoints =>
      reviewing ? (100 * (puzzle.open.length - 1) / effort).round() : 0;

  bool canVisit(int cell) =>
      puzzle.open.contains(cell) &&
      !_path.contains(cell) &&
      KnightsTourPuzzle.isStep(current, cell, puzzle.tier.columns);

  static String visit(int cell) => cell.toRadixString(36);

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == undoAction) return _path.length > 1;
    final cell = int.tryParse(action, radix: 36);
    return cell != null && visit(cell) == action && canVisit(cell);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _path
          ..clear()
          ..add(puzzle.start);
        _effort = 0;
      case undoAction:
        _path.removeLast();
      default:
        _path.add(int.parse(action, radix: 36));
        _effort++;
        if (reviewing) _total += roundPoints;
    }
    return true;
  }
}

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

/// Number Link: join each pair of matching numbers with a path through
/// neighbouring cells. Paths may not cross or share cells, and together
/// they must fill the board. Any layout that follows the rules counts.
enum NumberLinkTier {
  starter(5, 4, 2),
  standard(6, 5, 2),
  advanced(7, 6, 1);

  const NumberLinkTier(this.size, this.pairs, this.rounds);

  final int size;
  final int pairs;
  final int rounds;
}

final class NumberLinkPuzzle {
  NumberLinkPuzzle._(this.size, List<List<int>> solution)
    : solution = List.unmodifiable(solution.map(List<int>.unmodifiable)),
      ends = List.unmodifiable([for (final p in solution) (p.first, p.last)]);

  final int size;

  /// One layout that fills the board (other valid layouts count too).
  final List<List<int>> solution;

  /// The two end cells of each pair, numbered from 1 in list order.
  final List<(int, int)> ends;

  /// The pair number (1-based) whose end sits on [cell], or 0.
  int endAt(int cell) {
    for (final (i, (a, b)) in ends.indexed) {
      if (cell == a || cell == b) return i + 1;
    }
    return 0;
  }

  bool adjacent(int a, int b) =>
      (a - b).abs() == size && (a ~/ size - b ~/ size).abs() == 1 ||
      (a - b).abs() == 1 && a ~/ size == b ~/ size;
}

/// A random path through every cell, by "backbite" moves on a zigzag.
List<int> randomHamiltonianPath(int n, SeededRandom random) {
  var path = [
    for (var r = 0; r < n; r++)
      for (var k = 0; k < n; k++) r * n + (r.isEven ? k : n - 1 - k),
  ];
  List<int> around(int c) => [
    if (c ~/ n > 0) c - n,
    if (c ~/ n < n - 1) c + n,
    if (c % n > 0) c - 1,
    if (c % n < n - 1) c + 1,
  ];
  for (var step = 0; step < n * n * 30; step++) {
    if (random.next(2) == 0) path = path.reversed.toList();
    final end = path.last;
    final options = around(
      end,
    ).where((c) => c != path[path.length - 2]).toList();
    if (options.isEmpty) continue;
    final join = options[random.next(options.length)];
    final at = path.indexOf(join);
    // Reverse the tail after the joined cell: the path stays a path.
    path = [...path.sublist(0, at + 1), ...path.sublist(at + 1).reversed];
  }
  return path;
}

final class NumberLinkDeck {
  NumberLinkDeck({required int seed, required this.tier})
    : puzzles = _generate(seed, tier);

  NumberLinkDeck.practice()
    : tier = NumberLinkTier.starter,
      puzzles = List.unmodifiable([
        NumberLinkPuzzle._(4, const [
          [0, 1, 2, 3],
          [4, 5, 6, 7],
          [8, 9, 10, 11, 15, 14],
          [12, 13],
        ]),
      ]);

  static const gameId = 'PRB18';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final NumberLinkTier tier;
  final List<NumberLinkPuzzle> puzzles;

  static List<NumberLinkPuzzle> _generate(int seed, NumberLinkTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final n = tier.size;
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++)
        () {
          final path = randomHamiltonianPath(n, random);
          // Cut into pieces of at least three cells.
          final cuts = <int>{};
          while (cuts.length < tier.pairs - 1) {
            final c = 3 + random.next(n * n - 5);
            if (cuts.every((k) => (k - c).abs() >= 3) && n * n - c >= 3) {
              cuts.add(c);
            }
          }
          final bounds = [0, ...(cuts.toList()..sort()), n * n];
          return NumberLinkPuzzle._(n, [
            for (var k = 0; k + 1 < bounds.length; k++)
              path.sublist(bounds[k], bounds[k + 1]),
          ]);
        }(),
    ]);
  }
}

/// Single-character actions on cell characters ('0' is cell 0): tapping an
/// end starts (or restarts) that pair's path; tapping a free neighbouring
/// cell extends the active path; tapping a cell on it cuts back to there.
/// [undoAction] removes the last cell, [restartAction] clears every path,
/// [checkAction] grades, [advanceAction] moves on.
final class NumberLinkRun implements RoundRun {
  NumberLinkRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '.';
  static const undoAction = '{';
  static const restartAction = '}';
  static const maxActionsPerPuzzle = 500;
  static String cellAction(int cell) => String.fromCharCode(48 + cell);

  final NumberLinkDeck deck;
  final _scores = <double>[];
  var _round = 0;
  var _actions = 0;
  var _reviewing = false;
  int? _active;
  var _paths = <int, List<int>>{};

  NumberLinkPuzzle get puzzle => deck.puzzles[_round];
  int? get active => _active;
  Map<int, List<int>> get paths => Map.unmodifiable(_paths);
  int get solvedCount => _scores.where((s) => s == 1).length;

  /// The pair whose path covers [cell], or 0.
  int ownerOf(int cell) {
    for (final MapEntry(key: pair, value: path) in _paths.entries) {
      if (path.contains(cell)) return pair;
    }
    return 0;
  }

  bool linked(int pair) {
    final path = _paths[pair];
    if (path == null || path.length < 2) return false;
    final (a, b) = puzzle.ends[pair - 1];
    return (path.first == a && path.last == b) ||
        (path.first == b && path.last == a);
  }

  bool get filled =>
      List.generate(puzzle.size * puzzle.size, ownerOf).every((o) => o != 0);

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && _scores.last == 1;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points =>
      (100 * _scores.fold(0.0, (a, b) => a + b) / roundCount).round();

  bool _canExtend(int cell) {
    final pair = _active;
    if (pair == null) return false;
    final path = _paths[pair]!;
    if (path.contains(cell)) return true;
    if (linked(pair)) return false;
    final end = puzzle.endAt(cell);
    return puzzle.adjacent(path.last, cell) &&
        ownerOf(cell) == 0 &&
        (end == 0 || end == pair);
  }

  @override
  bool canApply(String action) {
    if (action.length != 1) return false;
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing || _actions >= maxActionsPerPuzzle) return false;
    if (action == checkAction) return true;
    if (action == undoAction) {
      final path = _active == null ? null : _paths[_active];
      return path != null && path.length > 1;
    }
    if (action == restartAction) return _paths.isNotEmpty;
    final cell = action.codeUnitAt(0) - 48;
    if (cell < 0 || cell >= puzzle.size * puzzle.size) return false;
    return puzzle.endAt(cell) != 0 || _canExtend(cell);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    _actions++;
    switch (action) {
      case advanceAction:
        _round++;
        _actions = 0;
        _active = null;
        _paths = {};
        _reviewing = false;
      case checkAction:
        final pairs = puzzle.ends.length;
        final done = [
          for (var p = 1; p <= pairs; p++)
            if (linked(p)) p,
        ].length;
        _scores.add(done == pairs && filled ? 1 : .5 * done / pairs);
        _active = null;
        _reviewing = true;
      case undoAction:
        _paths[_active!]!.removeLast();
      case restartAction:
        _paths = {};
        _active = null;
      default:
        final cell = action.codeUnitAt(0) - 48;
        final end = puzzle.endAt(cell);
        final path = _active == null ? null : _paths[_active];
        if (path != null && path.contains(cell)) {
          path.removeRange(path.indexOf(cell) + 1, path.length);
        } else if (_active != null && _canExtend(cell)) {
          path!.add(cell);
        } else if (end != 0) {
          _active = end;
          // Starting from an end clears that pair and anything it covered.
          _paths[end] = [cell];
          for (final other in _paths.keys.toList()) {
            if (other != end) _paths[other]!.removeWhere((c) => c == cell);
          }
        }
    }
    return true;
  }
}

const numberLinkScoreVersion = NumberLinkRun.scoreVersion;

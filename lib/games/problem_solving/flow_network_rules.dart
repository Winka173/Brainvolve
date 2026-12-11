import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../speed/color_rush_rules.dart' show RushCategory;

export '../speed/color_rush_rules.dart' show RushCategory;

enum FlowNetworkTier {
  starter(rounds: 4, size: 5, pairs: 3),
  standard(rounds: 5, size: 6, pairs: 4),
  advanced(rounds: 5, size: 7, pairs: 4);

  const FlowNetworkTier({
    required this.rounds,
    required this.size,
    required this.pairs,
  });

  final int rounds;
  final int size;
  final int pairs;
}

/// Each pair's colour is also its symbol, so pairs read without colour.
const pairColours = RushCategory.values;

final class FlowPuzzle {
  FlowPuzzle(this.size, Iterable<(int, int)> ends, Iterable<List<int>> solution)
    : ends = List.unmodifiable(ends),
      solution = List.unmodifiable(solution.map(List<int>.unmodifiable));

  final int size;

  /// The two end cells of each pair.
  final List<(int, int)> ends;

  /// One known set of non-overlapping paths, proving the board solvable.
  final List<List<int>> solution;

  int? pairAt(int cell) {
    for (final (i, (a, b)) in ends.indexed) {
      if (cell == a || cell == b) return i;
    }
    return null;
  }

  bool adjacent(int a, int b) {
    final ra = a ~/ size, ca = a % size, rb = b ~/ size, cb = b % size;
    return (ra - rb).abs() + (ca - cb).abs() == 1;
  }

  /// Whether [paths] join every pair through adjacent cells without sharing
  /// any cell, the oracle used for grading.
  bool solves(List<List<int>> paths) {
    final used = <int>{};
    for (final (i, (a, b)) in ends.indexed) {
      final path = paths[i];
      if (path.length < 2) return false;
      if (!((path.first == a && path.last == b) ||
          (path.first == b && path.last == a))) {
        return false;
      }
      for (var k = 0; k < path.length; k++) {
        if (!used.add(path[k])) return false;
        if (k > 0 && !adjacent(path[k - 1], path[k])) return false;
        if (k > 0 && k < path.length - 1 && pairAt(path[k]) != null) {
          return false;
        }
      }
    }
    return true;
  }
}

final class FlowNetworkDeck {
  FlowNetworkDeck({required int seed, required this.tier})
    : puzzles = _generate(seed, tier);

  FlowNetworkDeck.practice()
    : tier = FlowNetworkTier.starter,
      puzzles = List.unmodifiable([
        FlowPuzzle(
          3,
          const [(0, 2), (3, 8)],
          const [
            [0, 1, 2],
            [3, 4, 5, 8],
          ],
        ),
      ]);

  static const gameId = 'PRB04';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final FlowNetworkTier tier;
  final List<FlowPuzzle> puzzles;

  static List<FlowPuzzle> _generate(int seed, FlowNetworkTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  /// Lays random self-avoiding walks one pair at a time; their ends become
  /// the endpoints, and the walks are a known solution.
  static FlowPuzzle _build(SeededRandom random, FlowNetworkTier tier) {
    final n = tier.size;
    outer:
    while (true) {
      final used = <int>{};
      final paths = <List<int>>[];
      for (var pair = 0; pair < tier.pairs; pair++) {
        List<int>? walk;
        for (var tries = 0; tries < 40 && walk == null; tries++) {
          final free = [
            for (var cell = 0; cell < n * n; cell++)
              if (!used.contains(cell)) cell,
          ];
          var head = free[random.next(free.length)];
          final path = [head];
          final length = 4 + random.next(n - 1);
          while (path.length < length) {
            final r = head ~/ n, c = head % n;
            final options =
                [
                      for (final (dr, dc) in const [
                        (-1, 0),
                        (0, 1),
                        (1, 0),
                        (0, -1),
                      ])
                        if (r + dr >= 0 &&
                            r + dr < n &&
                            c + dc >= 0 &&
                            c + dc < n)
                          (r + dr) * n + c + dc,
                    ]
                    .where(
                      (cell) => !used.contains(cell) && !path.contains(cell),
                    )
                    .toList();
            if (options.isEmpty) break;
            head = options[random.next(options.length)];
            path.add(head);
          }
          // Ends must not be neighbours, so every pair needs a real path.
          final probe = FlowPuzzle(n, const [], const []);
          if (path.length >= 4 && !probe.adjacent(path.first, path.last)) {
            walk = path;
          }
        }
        if (walk == null) continue outer;
        used.addAll(walk);
        paths.add(walk);
      }
      return FlowPuzzle(n, [for (final p in paths) (p.first, p.last)], paths);
    }
  }
}

final class FlowNetworkRun implements RoundRun {
  FlowNetworkRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const resetAction = 'c';
  static const editLimit = 200;
  static const _cellBase = 0x0C00;
  static String cellAction(int cell) => String.fromCharCode(_cellBase + cell);

  final FlowNetworkDeck deck;
  final _paths = <List<int>>[];
  int? _selected;
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  FlowPuzzle get puzzle => deck.puzzles[round];
  List<List<int>> get paths => [for (final p in _paths) List.unmodifiable(p)];
  int? get selected => _selected;
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  /// The pair whose path covers [cell], if any.
  int? pathAt(int cell) {
    for (final (i, path) in _paths.indexed) {
      if (path.contains(cell)) return i;
    }
    return null;
  }

  bool joined(int pair) {
    final (a, b) = puzzle.ends[pair];
    final path = _paths[pair];
    return path.length >= 2 && {path.first, path.last}.containsAll([a, b]);
  }

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && puzzle.solves(_paths);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return true;
    if (exhausted || action.length != 1) return false;
    if (action == resetAction) return _paths.any((p) => p.isNotEmpty);
    final cell = action.codeUnitAt(0) - _cellBase;
    if (cell < 0 || cell >= puzzle.size * puzzle.size) return false;
    if (puzzle.pairAt(cell) != null) return true;
    final pair = _selected;
    if (pair == null) return false;
    final path = _paths[pair];
    if (path.contains(cell)) return true;
    if (path.isEmpty || joined(pair)) return false;
    return pathAt(cell) == null && puzzle.adjacent(path.last, cell);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
      case checkAction:
        _reviewing = true;
        _selected = null;
        if (correct) _totalCorrect++;
      case resetAction:
        _edits++;
        for (final p in _paths) {
          p.clear();
        }
        _selected = null;
      default:
        _edits++;
        _tap(action.codeUnitAt(0) - _cellBase);
    }
    return true;
  }

  void _tap(int cell) {
    final end = puzzle.pairAt(cell);
    final pair = _selected;
    if (pair != null) {
      final path = _paths[pair];
      // The other end of the selected pair completes the path.
      if (end == pair &&
          path.isNotEmpty &&
          path.first != cell &&
          !joined(pair) &&
          puzzle.adjacent(path.last, cell)) {
        path.add(cell);
        return;
      }
      final at = path.indexOf(cell);
      if (end == null && at >= 0) {
        path.removeRange(at + 1, path.length);
        return;
      }
      if (end == null) {
        path.add(cell);
        return;
      }
    }
    // Tapping an end starts that pair's path again from it.
    _selected = end;
    _paths[end!]
      ..clear()
      ..add(cell);
  }

  void _reset() {
    _paths
      ..clear()
      ..addAll([for (var i = 0; i < puzzle.ends.length; i++) <int>[]]);
    _selected = null;
    _edits = 0;
  }
}

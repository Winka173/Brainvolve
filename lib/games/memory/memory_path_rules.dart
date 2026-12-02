import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum MemoryPathTier {
  starter(4, 4, 5, 2, 2, 2, 4600),
  standard(5, 5, 7, 4, 3, 3, 3900),
  advanced(6, 6, 9, 7, 4, 5, 3400);

  const MemoryPathTier(
    this.rounds,
    this.side,
    this.length,
    this.obstacles,
    this.minTurns,
    this.minBranches,
    this.exposureMs,
  );

  final int rounds;
  final int side;
  final int length;
  final int obstacles;
  final int minTurns;
  final int minBranches;
  final int exposureMs;
}

final class MemoryPathPuzzle {
  MemoryPathPuzzle._(this.side, List<int> route, Set<int> blocked)
    : route = List.unmodifiable(route),
      blocked = Set.unmodifiable(blocked);

  final int side;
  final List<int> route;
  final Set<int> blocked;

  bool adjacent(int from, int to) =>
      (from ~/ side - to ~/ side).abs() + (from % side - to % side).abs() == 1;
}

final class MemoryPathDeck {
  MemoryPathDeck({required int seed, required MemoryPathTier tier})
    : exposure = Duration(milliseconds: tier.exposureMs),
      puzzles = _generate(seed, tier);

  MemoryPathDeck.practice()
    : exposure = const Duration(seconds: 7),
      puzzles = List.unmodifiable([
        MemoryPathPuzzle._(4, const [0, 1, 5, 9, 10], const {2, 7}),
      ]);

  static const gameId = 'MEM09';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final Duration exposure;
  final List<MemoryPathPuzzle> puzzles;

  static List<MemoryPathPuzzle> _generate(int seed, MemoryPathTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _puzzle(random, tier),
    ]);
  }

  static MemoryPathPuzzle _puzzle(SeededRandom random, MemoryPathTier tier) {
    final side = tier.side;
    final starts = List.generate(side * side, (cell) => cell);
    random.shuffle(starts);
    final route = <int>[];
    final used = <int>{};

    bool seek(int cell, int direction, int turns) {
      route.add(cell);
      used.add(cell);
      final bool accepted;
      if (route.length == tier.length) {
        accepted =
            turns >= tier.minTurns &&
            _branches(side, route).length >= tier.minBranches;
      } else {
        final options = _neighbors(
          side,
          cell,
        ).where((next) => !used.contains(next)).toList();
        random.shuffle(options);
        accepted = options.any((next) {
          final step = next - cell;
          return seek(
            next,
            step,
            turns + (direction != 0 && direction != step ? 1 : 0),
          );
        });
      }
      if (accepted) return true;
      route.removeLast();
      used.remove(cell);
      return false;
    }

    if (!starts.any((cell) => seek(cell, 0, 0))) {
      throw StateError('No Memory Path meets the deck constraints.');
    }
    final retained = _branches(side, route).take(tier.minBranches).toSet();
    final blanks = [
      for (var cell = 0; cell < side * side; cell++)
        if (!used.contains(cell) && !retained.contains(cell)) cell,
    ];
    random.shuffle(blanks);
    return MemoryPathPuzzle._(side, route, blanks.take(tier.obstacles).toSet());
  }

  static List<int> _branches(int side, List<int> route) {
    final found = <int>[];
    final visited = <int>{};
    for (var index = 0; index < route.length - 1; index++) {
      final here = route[index];
      visited.add(here);
      final options = _neighbors(side, here);
      final branch = options
          .where((cell) => !visited.contains(cell) && cell != route[index + 1])
          .firstOrNull;
      if (branch != null) found.add(branch);
    }
    return found;
  }

  static Iterable<int> _neighbors(int side, int cell) sync* {
    if (cell >= side) yield cell - side;
    if (cell % side > 0) yield cell - 1;
    if (cell % side < side - 1) yield cell + 1;
    if (cell < side * (side - 1)) yield cell + side;
  }
}

enum MemoryPathPhase { show, recall, review }

final class MemoryPathRun implements RoundRun {
  MemoryPathRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const hideAction = 'H';
  static const undoAction = 'U';
  static const gradeAction = 'S';

  final MemoryPathDeck deck;
  final _answer = <int>[];
  var _round = 0;
  var _hits = 0;
  var _phase = MemoryPathPhase.show;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => phase == MemoryPathPhase.review;
  @override
  bool get correct => reviewing && currentHits == puzzle.route.length - 1;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * hits / opportunities).round();

  MemoryPathPhase get phase => _phase;
  MemoryPathPuzzle get puzzle => deck.puzzles[round];
  List<int> get route => List.unmodifiable(_answer);
  int get hits => _hits;
  int get opportunities =>
      deck.puzzles.fold(0, (sum, board) => sum + board.route.length - 1);
  int get currentHits => _answer.indexed
      .skip(1)
      .where((entry) => entry.$2 == puzzle.route[entry.$1])
      .length;

  @override
  bool canApply(String action) => switch (phase) {
    MemoryPathPhase.show => action == hideAction,
    MemoryPathPhase.review => action == advanceAction && !complete,
    MemoryPathPhase.recall when action == undoAction => _answer.length > 1,
    MemoryPathPhase.recall when action == gradeAction =>
      _answer.length == puzzle.route.length,
    MemoryPathPhase.recall => _canStep(action),
  };

  bool _canStep(String action) {
    final cell = int.tryParse(action, radix: 36);
    return action.length == 1 &&
        cell != null &&
        cell >= 0 &&
        cell < puzzle.side * puzzle.side &&
        action == cell.toRadixString(36) &&
        _answer.length < puzzle.route.length &&
        !_answer.contains(cell) &&
        !puzzle.blocked.contains(cell) &&
        puzzle.adjacent(_answer.last, cell);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case hideAction:
        _phase = MemoryPathPhase.recall;
        _answer.add(puzzle.route.first);
      case undoAction:
        _answer.removeLast();
      case gradeAction:
        _hits += currentHits;
        _phase = MemoryPathPhase.review;
      case advanceAction:
        _answer.clear();
        _round++;
        _phase = MemoryPathPhase.show;
      default:
        _answer.add(int.parse(action, radix: 36));
    }
    return true;
  }
}

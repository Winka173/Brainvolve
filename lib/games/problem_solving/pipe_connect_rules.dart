import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum PipeConnectTier {
  starter(rounds: 4, size: 4),
  standard(rounds: 5, size: 5),
  advanced(rounds: 5, size: 6);

  const PipeConnectTier({required this.rounds, required this.size});

  final int rounds;
  final int size;
}

/// Openings of a pipe tile as bits: north 1, east 2, south 4, west 8.
typedef Pipe = int;

const north = 1, east = 2, south = 4, west = 8;

/// The same tile turned a quarter clockwise.
Pipe turn(Pipe pipe) => ((pipe << 1) | (pipe >> 3)) & 15;

Pipe opposite(int side) => switch (side) {
  north => south,
  east => west,
  south => north,
  _ => east,
};

/// Whether every opening meets a matching opening and all tiles join one
/// network, the connectivity oracle used for grading.
bool connected(List<Pipe> pipes, int size) {
  for (var r = 0; r < size; r++) {
    for (var c = 0; c < size; c++) {
      final pipe = pipes[r * size + c];
      for (final (side, dr, dc) in const [
        (north, -1, 0),
        (east, 0, 1),
        (south, 1, 0),
        (west, 0, -1),
      ]) {
        if (pipe & side == 0) continue;
        final rr = r + dr, cc = c + dc;
        if (rr < 0 || cc < 0 || rr >= size || cc >= size) return false;
        if (pipes[rr * size + cc] & opposite(side) == 0) return false;
      }
    }
  }
  return reach(pipes, size).length == pipes.length;
}

/// Cells joined to the source cell (top left) through matching openings.
Set<int> reach(List<Pipe> pipes, int size) {
  final seen = {0};
  final queue = [0];
  while (queue.isNotEmpty) {
    final cell = queue.removeLast();
    final r = cell ~/ size, c = cell % size;
    for (final (side, dr, dc) in const [
      (north, -1, 0),
      (east, 0, 1),
      (south, 1, 0),
      (west, 0, -1),
    ]) {
      final rr = r + dr, cc = c + dc;
      if (pipes[cell] & side == 0 || rr < 0 || cc < 0) continue;
      if (rr >= size || cc >= size) continue;
      final next = rr * size + cc;
      if (pipes[next] & opposite(side) != 0 && seen.add(next)) {
        queue.add(next);
      }
    }
  }
  return seen;
}

final class PipePuzzle {
  PipePuzzle(this.size, Iterable<Pipe> start)
    : start = List.unmodifiable(start);

  final int size;

  /// The scrambled tiles the player begins with.
  final List<Pipe> start;
}

final class PipeConnectDeck {
  PipeConnectDeck({required int seed, required this.tier})
    : puzzles = _generate(seed, tier);

  PipeConnectDeck.practice()
    : tier = PipeConnectTier.starter,
      puzzles = List.unmodifiable([
        // One quarter turn of the first tile closes the loop.
        PipePuzzle(2, const [
          north | east,
          south | west,
          north | east,
          west | north,
        ]),
      ]);

  static const gameId = 'PRB03';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final PipeConnectTier tier;
  final List<PipePuzzle> puzzles;

  static List<PipePuzzle> _generate(int seed, PipeConnectTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _build(random, tier.size),
    ]);
  }

  /// A random spanning tree of the grid, drawn as pipes, then scrambled.
  static PipePuzzle _build(SeededRandom random, int n) {
    while (true) {
      final pipes = List.filled(n * n, 0);
      final inTree = {random.next(n * n)};
      final frontier = <(int, int, int)>[];
      void grow(int cell) {
        final r = cell ~/ n, c = cell % n;
        for (final (side, dr, dc) in const [
          (north, -1, 0),
          (east, 0, 1),
          (south, 1, 0),
          (west, 0, -1),
        ]) {
          final rr = r + dr, cc = c + dc;
          if (rr >= 0 && cc >= 0 && rr < n && cc < n) {
            frontier.add((cell, rr * n + cc, side));
          }
        }
      }

      grow(inTree.first);
      while (inTree.length < n * n) {
        final (from, to, side) = frontier.removeAt(
          random.next(frontier.length),
        );
        if (!inTree.add(to)) continue;
        pipes[from] |= side;
        pipes[to] |= opposite(side);
        grow(to);
      }
      // Avoid boards made mostly of dead ends.
      final ends = pipes.where((p) => [1, 2, 4, 8].contains(p)).length;
      if (ends > n * n ~/ 2) continue;
      final start = [
        for (final pipe in pipes)
          () {
            var p = pipe;
            for (var t = random.next(4); t > 0; t--) {
              p = turn(p);
            }
            return p;
          }(),
      ];
      if (connected(start, n)) continue;
      return PipePuzzle(n, start);
    }
  }
}

final class PipeConnectRun implements RoundRun {
  PipeConnectRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const resetAction = 'c';
  static const editLimit = 200;
  static const _cellBase = 0x0C00;
  static String turnAction(int cell) => String.fromCharCode(_cellBase + cell);

  final PipeConnectDeck deck;
  final _pipes = <Pipe>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  PipePuzzle get puzzle => deck.puzzles[round];
  List<Pipe> get pipes => List.unmodifiable(_pipes);
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;
  Set<int> get flowing => reach(_pipes, puzzle.size);

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && connected(_pipes, puzzle.size);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return true;
    if (exhausted || action.length != 1) return false;
    if (action == resetAction) {
      return [
        for (var i = 0; i < _pipes.length; i++) _pipes[i] != puzzle.start[i],
      ].any((changed) => changed);
    }
    final cell = action.codeUnitAt(0) - _cellBase;
    return cell >= 0 && cell < _pipes.length;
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
        if (correct) _totalCorrect++;
      case resetAction:
        _edits++;
        _pipes.setAll(0, puzzle.start);
      default:
        _edits++;
        final cell = action.codeUnitAt(0) - _cellBase;
        _pipes[cell] = turn(_pipes[cell]);
    }
    return true;
  }

  void _reset() {
    _pipes
      ..clear()
      ..addAll(puzzle.start);
    _edits = 0;
  }
}

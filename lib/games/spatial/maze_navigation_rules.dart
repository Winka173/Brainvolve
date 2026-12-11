import 'dart:collection';

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum MazeNavigationTier {
  starter(size: 6, loops: 0, rounds: 4, minimumRoute: 12),
  standard(size: 8, loops: 4, rounds: 5, minimumRoute: 18),
  advanced(size: 10, loops: 9, rounds: 6, minimumRoute: 24);

  const MazeNavigationTier({
    required this.size,
    required this.loops,
    required this.rounds,
    required this.minimumRoute,
  });

  final int size;

  /// Walls removed after the spanning tree is carved, each adding a cycle.
  final int loops;
  final int rounds;
  final int minimumRoute;
}

enum MazeDirection {
  up(-1, 0, 'n'),
  right(0, 1, 'e'),
  down(1, 0, 's'),
  left(0, -1, 'w');

  const MazeDirection(this.rows, this.columns, this.action);
  final int rows;
  final int columns;
  final String action;

  int get bit => 1 << index;
  MazeDirection get opposite => values[(index + 2) % 4];
}

/// A square grid of cells; each cell stores a bit for every open side.
final class Maze {
  Maze(this.size, Iterable<int> openings, this.start, this.exit)
    : openings = List.unmodifiable(openings) {
    if (this.openings.length != size * size) {
      throw ArgumentError.value(size, 'size');
    }
  }

  final int size;
  final List<int> openings;
  final int start;
  final int exit;

  bool open(int cell, MazeDirection direction) =>
      openings[cell] & direction.bit != 0;

  int? neighbor(int cell, MazeDirection direction) {
    final row = cell ~/ size + direction.rows;
    final column = cell % size + direction.columns;
    if (row < 0 || row >= size || column < 0 || column >= size) return null;
    return row * size + column;
  }

  int? step(int cell, MazeDirection direction) =>
      open(cell, direction) ? neighbor(cell, direction) : null;

  /// Breadth-first distance from [from] to every reachable cell.
  List<int?> distances(int from) {
    final result = List<int?>.filled(size * size, null)..[from] = 0;
    final queue = Queue.of([from]);
    while (queue.isNotEmpty) {
      final cell = queue.removeFirst();
      for (final direction in MazeDirection.values) {
        final next = step(cell, direction);
        if (next != null && result[next] == null) {
          result[next] = result[cell]! + 1;
          queue.add(next);
        }
      }
    }
    return result;
  }

  int get shortest => distances(start)[exit]!;

  /// One shortest route from start to exit, including both ends.
  List<int> get route {
    final back = distances(exit);
    final path = [start];
    while (path.last != exit) {
      final cell = path.last;
      path.add(
        MazeDirection.values
            .map((direction) => step(cell, direction))
            .firstWhere(
              (next) => next != null && back[next] == back[cell]! - 1,
            )!,
      );
    }
    return path;
  }

  int get passages => openings.fold(0, (sum, cell) => sum + _bits(cell)) ~/ 2;

  int get deadEnds => openings.where((cell) => _bits(cell) == 1).length;

  static int _bits(int value) =>
      (value & 1) + (value >> 1 & 1) + (value >> 2 & 1) + (value >> 3 & 1);
}

final class MazeNavigationDeck {
  factory MazeNavigationDeck({
    required int seed,
    required MazeNavigationTier tier,
  }) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    var fallbacks = 0;
    final mazes = <Maze>[];
    for (var round = 0; round < tier.rounds; round++) {
      Maze? found;
      for (var attempt = 0; attempt < attempts && found == null; attempt++) {
        final maze = _carve(random, tier);
        if (maze.shortest >= tier.minimumRoute) found = maze;
      }
      if (found == null) {
        fallbacks++;
        found = serpentine(tier.size);
      }
      mazes.add(found);
    }
    return MazeNavigationDeck._(tier, List.unmodifiable(mazes), fallbacks);
  }

  MazeNavigationDeck._(this.tier, this.mazes, this.fallbacks);

  MazeNavigationDeck.practice()
    : tier = MazeNavigationTier.starter,
      fallbacks = 0,
      mazes = List.unmodifiable([
        // A 3 by 3 maze whose shortest route takes four steps.
        Maze(3, const [6, 12, 4, 3, 13, 5, 2, 11, 9], 0, 8),
      ]);

  static const gameId = 'SPA11';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  static const attempts = 64;

  final MazeNavigationTier tier;
  final List<Maze> mazes;

  /// Rounds that used the serpentine fallback because the search failed.
  final int fallbacks;

  /// A single winding corridor, solvable and long, used only as a fallback.
  static Maze serpentine(int size) {
    final openings = List.filled(size * size, 0);
    void join(int a, int b, MazeDirection direction) {
      openings[a] |= direction.bit;
      openings[b] |= direction.opposite.bit;
    }

    for (var row = 0; row < size; row++) {
      for (var column = 0; column + 1 < size; column++) {
        join(row * size + column, row * size + column + 1, MazeDirection.right);
      }
      if (row + 1 < size) {
        final column = row.isEven ? size - 1 : 0;
        join(
          row * size + column,
          (row + 1) * size + column,
          MazeDirection.down,
        );
      }
    }
    final last = size.isEven ? (size - 1) * size : size * size - 1;
    return Maze(size, openings, 0, last);
  }

  static Maze _carve(SeededRandom random, MazeNavigationTier tier) {
    final size = tier.size;
    final openings = List.filled(size * size, 0);
    final visited = List.filled(size * size, false);
    final stack = [random.next(size * size)];
    visited[stack.first] = true;
    final probe = Maze(size, openings, 0, 0);
    while (stack.isNotEmpty) {
      final cell = stack.last;
      final options = [
        for (final direction in MazeDirection.values)
          if (probe.neighbor(cell, direction) case final next?
              when !visited[next])
            (direction, next),
      ];
      if (options.isEmpty) {
        stack.removeLast();
        continue;
      }
      final (direction, next) = options[random.next(options.length)];
      openings[cell] |= direction.bit;
      openings[next] |= direction.opposite.bit;
      visited[next] = true;
      stack.add(next);
    }
    var added = 0;
    for (
      var guard = 0;
      added < tier.loops && guard < size * size * 4;
      guard++
    ) {
      final cell = random.next(size * size);
      final direction = MazeDirection.values[random.next(4)];
      final next = probe.neighbor(cell, direction);
      if (next == null || openings[cell] & direction.bit != 0) continue;
      openings[cell] |= direction.bit;
      openings[next] |= direction.opposite.bit;
      added++;
    }
    final corners = [0, size - 1, size * (size - 1), size * size - 1];
    final start = corners[random.next(4)];
    final reach = Maze(size, openings, start, start).distances(start);
    var exit = start;
    for (var cell = 0; cell < reach.length; cell++) {
      if (reach[cell]! > reach[exit]!) exit = cell;
    }
    return Maze(size, openings, start, exit);
  }
}

final class MazeNavigationRun implements RoundRun {
  MazeNavigationRun(this.deck) : _position = deck.mazes.first.start;

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const forfeitAction = 'x';

  /// Steps allowed per maze as a multiple of its cell count.
  static const stepAllowance = 3;
  static String moveAction(MazeDirection direction) => direction.action;

  final MazeNavigationDeck deck;
  final _trail = <int>[];
  int _position;
  var _round = 0;
  var _reviewing = false;
  var _solved = 0;
  var _shortestTotal = 0;
  var _stepTotal = 0;

  Maze get maze => deck.mazes[round];
  int get position => _position;
  List<int> get trail => List.unmodifiable(_trail);
  int get steps => _trail.length;
  int get stepLimit => stepAllowance * maze.size * maze.size;
  int get solved => _solved;
  bool get arrived => _position == maze.exit;

  /// Percentage of the shortest total route over the steps actually taken.
  int get efficiency =>
      _stepTotal == 0 ? 0 : (100 * _shortestTotal / _stepTotal).round();

  @override
  int get round => _round;
  @override
  int get roundCount => deck.mazes.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && arrived;
  @override
  bool get complete => reviewing && round + 1 == roundCount;

  /// Each solved maze earns its shortest route as a share of the steps taken.
  @override
  int get points => (100 * _earned / roundCount).round();
  double _earned = 0;

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == forfeitAction) return true;
    final direction = MazeDirection.values
        .where((item) => item.action == action)
        .firstOrNull;
    return direction != null && maze.step(_position, direction) != null;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _trail.clear();
        _position = maze.start;
      case forfeitAction:
        _finish();
      default:
        final direction = MazeDirection.values.firstWhere(
          (item) => item.action == action,
        );
        _trail.add(_position);
        _position = maze.step(_position, direction)!;
        if (arrived || steps >= stepLimit) _finish();
    }
    return true;
  }

  void _finish() {
    _reviewing = true;
    if (!arrived) return;
    _solved++;
    _shortestTotal += maze.shortest;
    _stepTotal += steps;
    _earned += maze.shortest / steps;
  }
}

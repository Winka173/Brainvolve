import 'package:cognivia/games/spatial/maze_navigation_rules.dart';
import 'package:flutter_test/flutter_test.dart';

const _moves = [(-1, 0, 1), (0, 1, 2), (1, 0, 4), (0, -1, 8)];

/// Independent graph built from the opening bits, checking both sides of every wall.
Map<int, Set<int>> graph(Maze maze) {
  final n = maze.size;
  final edges = {for (var cell = 0; cell < n * n; cell++) cell: <int>{}};
  for (var cell = 0; cell < n * n; cell++) {
    for (final (index, (dr, dc, bit)) in _moves.indexed) {
      if (maze.openings[cell] & bit == 0) continue;
      final r = cell ~/ n + dr, c = cell % n + dc;
      expect(r >= 0 && r < n && c >= 0 && c < n, isTrue, reason: 'border');
      final back = _moves[(index + 2) % 4].$3;
      expect(maze.openings[r * n + c] & back, isNonZero, reason: 'one-sided');
      edges[cell]!.add(r * n + c);
    }
  }
  return edges;
}

Map<int, int> depth(Map<int, Set<int>> edges, int from) {
  final result = {from: 0};
  var frontier = [from];
  while (frontier.isNotEmpty) {
    final next = <int>[];
    for (final cell in frontier) {
      for (final other in edges[cell]!) {
        if (!result.containsKey(other)) {
          result[other] = result[cell]! + 1;
          next.add(other);
        }
      }
    }
    frontier = next;
  }
  return result;
}

String walk(Maze maze, List<int> cells) {
  final n = maze.size;
  return [
    for (var i = 0; i + 1 < cells.length; i++)
      MazeDirection.values
          .firstWhere(
            (d) =>
                cells[i] ~/ n + d.rows == cells[i + 1] ~/ n &&
                cells[i] % n + d.columns == cells[i + 1] % n,
          )
          .action,
  ].join();
}

void main() {
  test('3,000 seeded decks are connected mazes with long, exact routes', () {
    var fallbacks = 0;
    for (final tier in MazeNavigationTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = MazeNavigationDeck(seed: seed * 6007, tier: tier);
        final repeat = MazeNavigationDeck(seed: seed * 6007, tier: tier);
        fallbacks += deck.fallbacks;
        expect(deck.mazes, hasLength(tier.rounds));
        for (final (index, maze) in deck.mazes.indexed) {
          expect(maze.openings, repeat.mazes[index].openings);
          final n = tier.size;
          final edges = graph(maze);
          final reach = depth(edges, maze.start);
          expect(reach, hasLength(n * n));
          final passages =
              edges.values.fold(0, (sum, item) => sum + item.length) ~/ 2;
          expect(passages, maze.passages);
          expect(passages, greaterThanOrEqualTo(n * n - 1));
          expect(passages, lessThanOrEqualTo(n * n - 1 + tier.loops));
          if (tier.loops == 0) expect(passages, n * n - 1);
          expect([0, n - 1, n * (n - 1), n * n - 1], contains(maze.start));
          final far = reach.values.reduce((a, b) => a > b ? a : b);
          expect(reach[maze.exit], far);
          expect(maze.shortest, reach[maze.exit]);
          expect(maze.shortest, greaterThanOrEqualTo(tier.minimumRoute));
          final route = maze.route;
          expect(route.first, maze.start);
          expect(route.last, maze.exit);
          expect(route, hasLength(maze.shortest + 1));
          for (var i = 0; i + 1 < route.length; i++) {
            expect(edges[route[i]], contains(route[i + 1]));
          }
        }
      }
    }
    expect(fallbacks, 0);
  });

  test('the serpentine fallback and the practice maze are solvable', () {
    for (final size in [3, 6, 7, 8, 10]) {
      final maze = MazeNavigationDeck.serpentine(size);
      final reach = depth(graph(maze), maze.start);
      expect(reach, hasLength(size * size));
      expect(reach[maze.exit], size * size - 1);
    }
    final practice = MazeNavigationDeck.practice().mazes.single;
    expect(depth(graph(practice), practice.start)[practice.exit], 4);
    expect(practice.shortest, 4);
  });

  test('routes score their shortest share and walls block movement', () {
    final deck = MazeNavigationDeck(
      seed: 61,
      tier: MazeNavigationTier.standard,
    );
    final run = MazeNavigationRun(deck);
    for (var round = 0; round < deck.mazes.length; round++) {
      if (round > 0) expect(run.apply(MazeNavigationRun.advanceAction), isTrue);
      final maze = run.maze;
      for (final direction in MazeDirection.values) {
        expect(
          run.canApply(direction.action),
          maze.step(maze.start, direction) != null,
        );
      }
      final path = walk(maze, maze.route);
      if (round == 0) {
        final first = path[0];
        final back = MazeDirection.values
            .firstWhere((d) => d.action == first)
            .opposite
            .action;
        expect(run.apply(first), isTrue);
        expect(run.apply(back), isTrue);
      }
      if (round == 1) {
        expect(run.apply(MazeNavigationRun.forfeitAction), isTrue);
        expect(run.correct, isFalse);
        continue;
      }
      for (final action in path.split('')) {
        expect(run.apply(action), isTrue);
      }
      expect(run.reviewing, isTrue);
      expect(run.correct, isTrue);
      expect(run.canApply(path[0]), isFalse);
    }
    expect(run.complete, isTrue);
    final first = deck.mazes[0].shortest;
    final expected =
        (100 *
                (first / (first + 2) + deck.mazes.length - 2) /
                deck.mazes.length)
            .round();
    expect(run.points, expected);
    expect(run.solved, deck.mazes.length - 1);
  });

  test('the step limit ends an unfinished maze', () {
    final run = MazeNavigationRun(MazeNavigationDeck.practice());
    final maze = run.maze;
    final out = MazeDirection.values.firstWhere(
      (d) => maze.step(maze.start, d) != null,
    );
    for (var step = 0; step < run.stepLimit; step++) {
      expect(run.apply(step.isEven ? out.action : out.opposite.action), isTrue);
    }
    expect(run.reviewing, isTrue);
    expect(run.correct, isFalse);
    expect(run.points, 0);
    expect(run.efficiency, 0);
  });
}

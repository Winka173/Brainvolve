import 'package:cognivia/games/problem_solving/pipe_connect_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Openings as a set of side names, turned by an explicit table.
const sides = ['n', 'e', 's', 'w'];
Set<String> open(int pipe) => {
  for (var i = 0; i < 4; i++)
    if (pipe >> i & 1 == 1) sides[i],
};
Set<String> rotate(Set<String> o) =>
    o.map((s) => sides[(sides.indexOf(s) + 1) % 4]).toSet();

/// Backtracking solver that rotates each tile until every opening matches.
List<Set<String>>? solve(List<int> start, int n) {
  final tiles = [for (final p in start) open(p)];
  final choice = List<Set<String>?>.filled(n * n, null);
  bool fits(int cell, Set<String> o) {
    final r = cell ~/ n, c = cell % n;
    if (r == 0 && o.contains('n')) return false;
    if (c == 0 && o.contains('w')) return false;
    if (r == n - 1 && o.contains('s')) return false;
    if (c == n - 1 && o.contains('e')) return false;
    if (r > 0 && choice[cell - n]!.contains('s') != o.contains('n')) {
      return false;
    }
    if (c > 0 && choice[cell - 1]!.contains('e') != o.contains('w')) {
      return false;
    }
    return true;
  }

  bool place(int cell) {
    if (cell == n * n) return tree([for (final o in choice) o!], n);
    var o = tiles[cell];
    final seen = <String>{};
    for (var t = 0; t < 4; t++) {
      final key = (o.toList()..sort()).join();
      if (seen.add(key) && fits(cell, o)) {
        choice[cell] = o;
        if (place(cell + 1)) return true;
      }
      o = rotate(o);
    }
    choice[cell] = null;
    return false;
  }

  return place(0) ? [for (final o in choice) o!] : null;
}

bool tree(List<Set<String>> tiles, int n) {
  final seen = {0};
  final stack = [0];
  var edges = 0;
  for (final t in tiles) {
    edges += t.length;
  }
  while (stack.isNotEmpty) {
    final cell = stack.removeLast();
    final r = cell ~/ n, c = cell % n;
    for (final (s, next) in [
      ('n', cell - n),
      ('e', c + 1 < n ? cell + 1 : -1),
      ('s', cell + n),
      ('w', c > 0 ? cell - 1 : -1),
    ]) {
      if (tiles[cell].contains(s) && next >= 0 && next < n * n && r >= 0) {
        if (seen.add(next)) stack.add(next);
      }
    }
  }
  return seen.length == n * n && edges ~/ 2 >= n * n - 1;
}

void main() {
  test('3,000 seeded decks are scrambled yet solvable by rotation alone', () {
    for (final tier in PipeConnectTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = PipeConnectDeck(seed: seed * 257, tier: tier);
        final repeat = PipeConnectDeck(seed: seed * 257, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.start, repeat.puzzles[index].start);
          expect(puzzle.start, hasLength(tier.size * tier.size));
          expect(puzzle.start.every((p) => p != 0), isTrue);
          expect(connected(puzzle.start, tier.size), isFalse);
          final solution = solve(puzzle.start, tier.size);
          expect(solution, isNotNull);
          expect(tree(solution!, tier.size), isTrue);
          final pipes = [
            for (final o in solution)
              [
                for (var i = 0; i < 4; i++)
                  if (o.contains(sides[i])) 1 << i,
              ].fold(0, (a, b) => a | b),
          ];
          expect(connected(pipes, tier.size), isTrue);
        }
      }
    }
  });

  test('turning tiles to a solution is graded as joined', () {
    final deck = PipeConnectDeck(seed: 61, tier: PipeConnectTier.advanced);
    final run = PipeConnectRun(deck);
    for (var round = 0; round < deck.puzzles.length; round++) {
      if (round > 0) expect(run.apply(PipeConnectRun.advanceAction), isTrue);
      final n = run.puzzle.size;
      final solution = solve(run.puzzle.start, n)!;
      for (var cell = 0; cell < n * n; cell++) {
        var o = open(run.pipes[cell]);
        while (!(o.length == solution[cell].length &&
            o.containsAll(solution[cell]))) {
          expect(run.apply(PipeConnectRun.turnAction(cell)), isTrue);
          o = open(run.pipes[cell]);
        }
      }
      if (round == 0) {
        // One extra turn on a tile that is not a straight breaks the network.
        final cell = [
          for (var i = 0; i < n * n; i++)
            if (turn(turn(run.pipes[i])) != run.pipes[i]) i,
        ].first;
        expect(run.apply(PipeConnectRun.turnAction(cell)), isTrue);
      }
      expect(run.apply(PipeConnectRun.checkAction), isTrue);
      expect(run.correct, round != 0);
    }
    expect(run.points, 80);
  });

  test('the practice board needs one turn', () {
    final run = PipeConnectRun(PipeConnectDeck.practice());
    expect(run.apply(PipeConnectRun.turnAction(0)), isTrue);
    expect(connected(run.pipes, 2), isTrue);
  });
}

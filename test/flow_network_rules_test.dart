import 'package:cognivia/games/problem_solving/flow_network_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent checker: paths are simple, join their ends, step to
/// neighbours, and never share a square.
bool valid(FlowPuzzle p, List<List<int>> paths) {
  final seen = <int>{};
  final ends = {
    for (final (a, b) in p.ends) ...[a, b],
  };
  for (final (i, path) in paths.indexed) {
    final (a, b) = p.ends[i];
    if ({path.first, path.last}.length != 2 ||
        !{path.first, path.last}.containsAll([a, b])) {
      return false;
    }
    for (var k = 0; k < path.length; k++) {
      if (!seen.add(path[k])) return false;
      if (k > 0) {
        final d =
            (path[k] ~/ p.size - path[k - 1] ~/ p.size).abs() +
            (path[k] % p.size - path[k - 1] % p.size).abs();
        if (d != 1) return false;
      }
      if (k > 0 && k < path.length - 1 && ends.contains(path[k])) return false;
    }
  }
  return true;
}

void main() {
  test('3,000 seeded decks carry a verified non-overlapping solution', () {
    for (final tier in FlowNetworkTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = FlowNetworkDeck(seed: seed * 251, tier: tier);
        final repeat = FlowNetworkDeck(seed: seed * 251, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.ends, repeat.puzzles[index].ends);
          expect(puzzle.ends, hasLength(tier.pairs));
          final cells = {
            for (final (a, b) in puzzle.ends) ...[a, b],
          };
          expect(cells, hasLength(2 * tier.pairs));
          for (final (a, b) in puzzle.ends) {
            expect(puzzle.adjacent(a, b), isFalse);
          }
          expect(valid(puzzle, puzzle.solution), isTrue);
          expect(puzzle.solves(puzzle.solution), isTrue);
        }
      }
    }
  });

  test('drawing the known paths by taps solves; a broken path does not', () {
    final deck = FlowNetworkDeck(seed: 61, tier: FlowNetworkTier.advanced);
    final run = FlowNetworkRun(deck);
    for (var round = 0; round < deck.puzzles.length; round++) {
      if (round > 0) expect(run.apply(FlowNetworkRun.advanceAction), isTrue);
      final solution = run.puzzle.solution;
      for (final (pair, path) in solution.indexed) {
        final cells = round == 0 && pair == 0
            ? path.take(path.length - 1)
            : path;
        for (final cell in cells) {
          expect(run.apply(FlowNetworkRun.cellAction(cell)), isTrue);
        }
      }
      expect(run.apply(FlowNetworkRun.checkAction), isTrue);
      expect(run.correct, round != 0);
      expect(valid(run.puzzle, run.paths), round != 0);
    }
    expect(run.points, 80);
  });

  test('paths cannot enter another path, and tapping cuts back', () {
    final run = FlowNetworkRun(FlowNetworkDeck.practice());
    for (final cell in [3, 4, 5]) {
      expect(run.apply(FlowNetworkRun.cellAction(cell)), isTrue);
    }
    expect(run.apply(FlowNetworkRun.cellAction(0)), isTrue);
    expect(run.canApply(FlowNetworkRun.cellAction(4)), isFalse);
    expect(run.apply(FlowNetworkRun.cellAction(1)), isTrue);
    expect(run.apply(FlowNetworkRun.cellAction(2)), isTrue);
    expect(run.joined(0), isTrue);
    expect(run.apply(FlowNetworkRun.cellAction(3)), isTrue);
    expect(run.paths[1], [3]);
    for (final cell in [4, 5, 8]) {
      expect(run.apply(FlowNetworkRun.cellAction(cell)), isTrue);
    }
    expect(run.apply(FlowNetworkRun.checkAction), isTrue);
    expect(run.correct, isTrue);
  });
}

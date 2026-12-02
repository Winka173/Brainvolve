import 'package:cognivia/games/memory/memory_path_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks have legal routes and exposed branch alternatives', () {
    for (final tier in MemoryPathTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = MemoryPathDeck(seed: seed, tier: tier);
        final again = MemoryPathDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, board) in deck.puzzles.indexed) {
          expect(board.side, tier.side);
          expect(board.route, again.puzzles[index].route);
          expect(board.blocked, again.puzzles[index].blocked);
          expect(board.blocked, hasLength(tier.obstacles));
          expect(board.route, hasLength(tier.length));
          expect(board.route.toSet(), hasLength(tier.length));
          expect(board.blocked.intersection(board.route.toSet()), isEmpty);
          final directions = <int>[];
          var branching = 0;
          for (var point = 0; point < board.route.length - 1; point++) {
            final at = board.route[point];
            final next = board.route[point + 1];
            expect(at, inInclusiveRange(0, board.side * board.side - 1));
            expect(_distance(board.side, at, next), 1);
            directions.add(next - at);
            final prior = board.route.take(point + 1).toSet();
            if (Iterable<int>.generate(board.side * board.side).any(
              (cell) =>
                  cell != next &&
                  !prior.contains(cell) &&
                  !board.blocked.contains(cell) &&
                  _distance(board.side, at, cell) == 1,
            )) {
              branching++;
            }
          }
          final turns = Iterable<int>.generate(
            directions.length - 1,
          ).where((index) => directions[index] != directions[index + 1]).length;
          expect(turns, greaterThanOrEqualTo(tier.minTurns));
          expect(branching, greaterThanOrEqualTo(tier.minBranches));
        }
      }
    }
  });

  test(
    'start receives no credit, diagonal and revisited moves are rejected',
    () {
      final run = MemoryPathRun(MemoryPathDeck.practice());
      expect(run.canApply('1'), isFalse);
      expect(run.apply(MemoryPathRun.hideAction), isTrue);
      expect(run.route, [0]);
      expect(run.opportunities, 4);
      expect(run.apply('5'), isFalse);
      expect(run.apply(MemoryPathRun.gradeAction), isFalse);
      expect(run.apply('1'), isTrue);
      expect(run.apply('0'), isFalse);
      expect(run.apply('2'), isFalse);
      expect(run.apply('5'), isTrue);
      expect(run.apply(MemoryPathRun.undoAction), isTrue);
      expect(run.route, [0, 1]);
      expect(run.apply('5'), isTrue);
      expect(run.apply('9'), isTrue);
      expect(run.apply('d'), isTrue);
      expect(run.apply(MemoryPathRun.gradeAction), isTrue);
      expect(run.points, 75);
      expect(run.currentHits, 3);
      expect(run.complete, isTrue);
    },
  );
}

int _distance(int side, int a, int b) =>
    (a ~/ side - b ~/ side).abs() + (a % side - b % side).abs();

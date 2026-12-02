import 'package:cognivia/games/logic/order_puzzle_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks have several accepted orders and a non-solving start', () {
    for (final tier in OrderPuzzleTier.values) {
      final candidates = _orders(tier.items).toList();
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = OrderPuzzleDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final puzzle in deck.puzzles) {
          final valid = candidates.where((order) {
            final positions = List.generate(tier.items, order.indexOf);
            return puzzle.clues.every(
              (clue) => positions[clue.before] < positions[clue.after],
            );
          }).toList();
          expect(valid.length, inInclusiveRange(2, tier.maxAccepted));
          expect(puzzle.accepted, valid.length);
          expect(valid, contains(equals(puzzle.example)));
          expect(puzzle.matched(puzzle.start), lessThan(puzzle.clues.length));
          expect(puzzle.start.toSet(), hasLength(tier.items));
          expect(puzzle.clues.toSet(), hasLength(puzzle.clues.length));
        }
      }
    }
  });

  test(
    'a valid alternative receives the same score as the illustrated order',
    () {
      final run = OrderPuzzleRun(const OrderPuzzleDeck.practice());
      expect(run.apply(OrderPuzzleRun.move(0, up: true)), isFalse);
      expect(run.apply(OrderPuzzleRun.move(3, up: false)), isFalse);
      expect(run.apply(OrderPuzzleRun.move(0, up: false)), isTrue);
      expect(run.apply(OrderPuzzleRun.move(1, up: false)), isTrue);
      expect(run.order, [1, 0, 2, 3]);
      expect(run.order, isNot(run.puzzle.example));
      expect(run.apply(OrderPuzzleRun.gradeAction), isTrue);
      expect(run.complete, isTrue);
      expect(run.points, 100);
    },
  );
}

Iterable<List<int>> _orders(int count, [List<int> used = const []]) sync* {
  if (used.length == count) {
    yield used;
  } else {
    for (var item = 0; item < count; item++) {
      if (!used.contains(item)) yield* _orders(count, [...used, item]);
    }
  }
}

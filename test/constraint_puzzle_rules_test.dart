import 'package:cognivia/games/logic/constraint_puzzle_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks leave one arrangement under independent ordering checks',
    () {
      for (final tier in ConstraintPuzzleTier.values) {
        final permutations = _orders(tier.items).toList();
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = ConstraintPuzzleDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final puzzle in deck.puzzles) {
            final accepted = permutations
                .where(
                  (order) =>
                      puzzle.clues.every((clue) => _satisfies(order, clue)),
                )
                .toList();
            expect(accepted, hasLength(1));
            final order = accepted.single;
            expect(
              List.generate(tier.items, (item) => order.indexOf(item)),
              puzzle.positions,
            );
            if (tier == ConstraintPuzzleTier.advanced) {
              expect(
                puzzle.clues.any(
                  (clue) => clue.kind == PlacementClueKind.between,
                ),
                isTrue,
              );
              expect(
                puzzle.clues.any(
                  (clue) => clue.kind == PlacementClueKind.apart,
                ),
                isTrue,
              );
            }
          }
        }
      }
    },
  );

  test(
    'moving assigned items swaps positions and only complete layouts can score',
    () {
      final run = ConstraintPuzzleRun(const ConstraintPuzzleDeck.practice());
      expect(run.apply('06'), isFalse);
      expect(run.apply(ConstraintPuzzleRun.gradeAction), isFalse);
      expect(run.apply('00'), isTrue);
      expect(run.apply('11'), isTrue);
      expect(run.apply('01'), isTrue);
      expect(run.placed, {0: 1, 1: 0});
      expect(run.apply('22'), isTrue);
      expect(run.apply('33'), isTrue);
      expect(run.apply(ConstraintPuzzleRun.gradeAction), isTrue);
      expect(run.points, 100);
    },
  );
}

Iterable<List<int>> _orders(int count, [List<int> used = const []]) sync* {
  if (used.length == count) {
    yield used;
  } else {
    for (var next = 0; next < count; next++) {
      if (!used.contains(next)) yield* _orders(count, [...used, next]);
    }
  }
}

bool _satisfies(List<int> order, PlacementClue clue) {
  final a = order.indexOf(clue.first);
  final b = clue.second == null ? -1 : order.indexOf(clue.second!);
  final c = clue.third == null ? -1 : order.indexOf(clue.third!);
  return switch (clue.kind) {
    PlacementClueKind.earlier => a.compareTo(b) < 0,
    PlacementClueKind.justBefore => b - a == 1,
    PlacementClueKind.beside => a - b == 1 || b - a == 1,
    PlacementClueKind.apart => a - b > 1 || b - a > 1,
    PlacementClueKind.between => (b - a) * (c - a) < 0,
    PlacementClueKind.edge =>
      order.first == clue.first || order.last == clue.first,
  };
}

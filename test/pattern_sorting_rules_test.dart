import 'package:cognivia/games/patterns/pattern_sorting_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Features as plain strings, grouped and compared independently.
List<String> values(SortingPuzzle p, int attribute) => [
  for (final c in p.cards)
    ['${c.shape.index}', '${c.colour.index}', '${c.count}'][attribute],
];

bool even(List<String> v, int groups) {
  final counts = <String, int>{};
  for (final x in v) {
    counts[x] = (counts[x] ?? 0) + 1;
  }
  return counts.length == groups &&
      counts.values.every((n) => n * groups == v.length);
}

void main() {
  test('3,000 seeded decks have exactly one feature that splits evenly', () {
    for (final tier in PatternSortingTier.values) {
      final features = <FlashAttribute>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = PatternSortingDeck(seed: seed * 271, tier: tier);
        final repeat = PatternSortingDeck(seed: seed * 271, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.cards, repeat.puzzles[index].cards);
          expect(puzzle.cards, hasLength(tier.cards));
          expect(puzzle.cards.toSet(), hasLength(tier.cards));
          final splitting = [
            for (var a = 0; a < 3; a++)
              if (even(values(puzzle, a), tier.groups)) a,
          ];
          expect(splitting, [puzzle.attribute.index]);
          features.add(puzzle.attribute);
        }
      }
      expect(features.length, tier.groups == 4 ? 2 : 3);
    }
  });

  test('any labelling of the right partition is correct', () {
    final deck = PatternSortingDeck(
      seed: 61,
      tier: PatternSortingTier.advanced,
    );
    final run = PatternSortingRun(deck);
    for (var round = 0; round < deck.puzzles.length; round++) {
      if (round > 0) expect(run.apply(PatternSortingRun.advanceAction), isTrue);
      expect(run.canApply(PatternSortingRun.checkAction), isFalse);
      final puzzle = run.puzzle;
      // Label groups in reverse order of first appearance.
      final order = <int>[];
      for (final card in puzzle.cards) {
        final v = feature(card, puzzle.attribute);
        if (!order.contains(v)) order.add(v);
      }
      for (final (i, card) in puzzle.cards.indexed) {
        var target =
            puzzle.groups - order.indexOf(feature(card, puzzle.attribute));
        if (round == 0 && i == 0) target = target % puzzle.groups + 1;
        for (var tap = 0; tap < target; tap++) {
          expect(run.apply(PatternSortingRun.moveAction(i)), isTrue);
        }
      }
      expect(run.apply(PatternSortingRun.checkAction), isTrue);
      expect(run.correct, round != 0);
    }
    expect(run.points, 83);
  });
}

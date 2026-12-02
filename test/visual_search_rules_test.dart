import 'package:cognivia/games/attention/visual_search_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 seeded decks have one exact glyph and controlled similarity', () {
    for (final tier in VisualSearchTier.values) {
      final slots = <int>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = VisualSearchDeck(seed: seed, tier: tier);
        final same = VisualSearchDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (round, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.options, same.puzzles[round].options);
          expect(puzzle.options.toSet(), hasLength(tier.tiles));
          expect(puzzle.options.indexOf(puzzle.reference), puzzle.answerIndex);
          var near = 0;
          for (final (index, glyph) in puzzle.options.indexed) {
            final difference = [
              for (var position = 0; position < 12; position++)
                if (((glyph >> position) & 1) !=
                    ((puzzle.reference >> position) & 1))
                  position,
            ];
            expect([
              for (var bit = 0; bit < 12; bit++)
                if ((glyph & (1 << bit)) != 0) bit,
            ], hasLength(5));
            if (index == puzzle.answerIndex) {
              expect(difference, isEmpty);
            } else {
              expect(difference.length, anyOf(2, 4));
              if (difference.length == 2) near++;
            }
          }
          expect(near, tier.nearDistractors);
          slots.add(puzzle.answerIndex);
        }
      }
      expect(slots, hasLength(tier.tiles));
    }
  });

  test('one answer per round and a missed glyph scores zero in practice', () {
    final run = VisualSearchRun(const VisualSearchDeck.practice());
    expect(run.answer(run.puzzle.answerIndex), isTrue);
    expect(run.answer(run.puzzle.answerIndex), isFalse);
    expect(run.complete, isTrue);
    expect(run.points, 100);
    final miss = VisualSearchRun(const VisualSearchDeck.practice());
    expect(
      miss.answer((miss.puzzle.answerIndex + 1) % miss.puzzle.optionCount),
      isTrue,
    );
    expect(miss.points, 0);
  });

  test('the reachable options after nine have exact replay commands', () {
    final run = VisualSearchRun(
      VisualSearchDeck(seed: 81, tier: VisualSearchTier.advanced),
    );
    expect(run.canApply('j'), isTrue);
    expect(run.canApply('J'), isFalse);
    expect(run.apply('j'), isTrue);
    expect(run.selected, 19);
    expect(run.apply('i'), isFalse);
  });
}

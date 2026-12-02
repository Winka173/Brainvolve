import 'package:cognivia/games/logic/odd_one_out_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 seeds produce one defensible outlier across all displayed traits',
    () {
      for (final tier in OddOneOutTier.values) {
        final outcomes = <int>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = OddOneOutDeck(seed: seed, tier: tier);
          final sameSeed = OddOneOutDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final (index, puzzle) in deck.puzzles.indexed) {
            expect(puzzle.tiles, sameSeed.puzzles[index].tiles);
            expect(puzzle.tiles.length, tier.tiles);
            expect(puzzle.tiles.toSet(), hasLength(tier.tiles));
            final candidates = <(int, int)>[];
            for (var property = 0; property < tier.traits; property++) {
              for (var ignored = 0; ignored < puzzle.tiles.length; ignored++) {
                final grouped = [
                  for (final (i, tile) in puzzle.tiles.indexed)
                    if (i != ignored) tile.valueAt(property),
                ];
                if (grouped.toSet().length == 1 &&
                    grouped.first != puzzle.tiles[ignored].valueAt(property)) {
                  candidates.add((property, ignored));
                }
              }
            }
            expect(candidates, [(puzzle.trait.index, puzzle.answerIndex)]);
            outcomes.add(puzzle.answerIndex);
          }
        }
        expect(outcomes, hasLength(tier.tiles));
      }
    },
  );

  test('only the different property wins in the two-stage practice round', () {
    final correct = OddOneOutRun(const OddOneOutDeck.practice());
    final answer = correct.puzzle.answerIndex;
    expect(correct.answer(answer), isTrue);
    expect(correct.correct, isTrue);
    expect(correct.answer(0), isFalse);
    expect(correct.complete, isTrue);
    expect(correct.points, 100);

    final wrong = OddOneOutRun(const OddOneOutDeck.practice());
    expect(wrong.answer((answer + 1) % wrong.puzzle.tiles.length), isTrue);
    expect(wrong.points, 0);
    expect(wrong.advance(), isFalse);
  });
}

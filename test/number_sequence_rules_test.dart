import 'package:cognivia/games/logic/number_sequence_rules.dart';
import 'package:flutter_test/flutter_test.dart';

int _next(NumberRule family, List<int> terms) {
  final last = terms.last;
  final currentStep = last - terms[terms.length - 2];
  final previousStep = terms[terms.length - 2] - terms[terms.length - 3];
  return switch (family) {
    NumberRule.constantStep => last + terms[1] - terms[0],
    NumberRule.constantRatio => (last * terms[1]) ~/ terms[0],
    NumberRule.alternatingSteps => last + previousStep,
    NumberRule.changingStep => last + 2 * currentStep - previousStep,
    NumberRule.multiplyAndAdd =>
      last + currentStep * (currentStep ~/ previousStep),
    NumberRule.interleaved =>
      terms[terms.length - 2] +
          terms[terms.length - 2] -
          terms[terms.length - 4],
  };
}

void main() {
  test('3,000 generated decks solve under the stated rule family', () {
    for (final tier in NumberSequenceTier.values) {
      final families = <NumberRule>{};
      final answerSlots = <int>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = NumberSequenceDeck(seed: seed, tier: tier);
        final second = NumberSequenceDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          final expected = _next(puzzle.rule, puzzle.terms);
          expect(puzzle.terms, second.puzzles[index].terms);
          expect(puzzle.choices, second.puzzles[index].choices);
          expect(puzzle.choices.toSet(), hasLength(4));
          expect(puzzle.choices[puzzle.correctIndex], expected);
          expect(puzzle.base * puzzle.multiplier + puzzle.adjustment, expected);
          expect(tier.rules, contains(puzzle.rule));
          families.add(puzzle.rule);
          answerSlots.add(puzzle.correctIndex);
        }
      }
      expect(families, unorderedEquals(tier.rules));
      expect(answerSlots, hasLength(4));
    }
  });

  test(
    'mixed answers count one grade per puzzle and one score at completion',
    () {
      final run = NumberSequenceRun(
        NumberSequenceDeck(seed: 499, tier: NumberSequenceTier.starter),
      );
      var correct = 0;
      for (var round = 0; round < run.deck.puzzles.length; round++) {
        final puzzle = run.puzzle;
        if (round.isEven) correct++;
        final selected = round.isEven
            ? puzzle.correctIndex
            : (puzzle.correctIndex + 1) % 4;
        expect(run.answer(selected), isTrue);
        expect(run.answer(selected), isFalse);
        if (!run.complete) expect(run.advance(), isTrue);
      }
      expect(run.points, (100 * correct / run.deck.puzzles.length).round());
      expect(run.complete, isTrue);
      expect(run.advance(), isFalse);
    },
  );
}

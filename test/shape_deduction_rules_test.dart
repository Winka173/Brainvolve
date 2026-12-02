import 'package:cognivia/games/logic/shape_deduction_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks have one design and each clue is needed', () {
    for (final tier in ShapeDeductionTier.values) {
      final allDesigns = _enumerate(tier.traits, tier.options).toList();
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = ShapeDeductionDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        expect(
          deck.puzzles.map((puzzle) => puzzle.target.join()).toSet(),
          hasLength(tier.rounds),
        );
        for (final puzzle in deck.puzzles) {
          final answers = <List<int>>[];
          final needed = <int>{};
          for (final design in allDesigns) {
            var failed = -1;
            for (final (index, clue) in puzzle.clues.indexed) {
              if (_independent(clue, design)) continue;
              if (failed != -1) {
                failed = -2;
                break;
              }
              failed = index;
            }
            if (failed == -1) answers.add(design);
            if (failed >= 0) needed.add(failed);
          }
          expect(answers, [puzzle.target]);
          expect(needed, hasLength(puzzle.clues.length));
          expect(
            puzzle.clues,
            everyElement(
              predicate<ShapeClue>(
                (clue) =>
                    clue.left.trait != clue.right.trait &&
                    tier.relations.contains(clue.relation),
              ),
            ),
          );
        }
      }
    }
  });

  test('practice permits revision and grades attribute accuracy', () {
    final run = ShapeDeductionRun(const ShapeDeductionDeck.practice());
    expect(run.apply('+'), isFalse);
    expect(run.apply(ShapeDeductionRun.select(ShapeTrait.size, 0)), isFalse);
    expect(run.apply(ShapeDeductionRun.select(ShapeTrait.shape, 3)), isFalse);
    for (final (trait, value) in [
      (ShapeTrait.shape, 2),
      (ShapeTrait.texture, 1),
      (ShapeTrait.shape, 1),
      (ShapeTrait.quantity, 1),
    ]) {
      expect(run.apply(ShapeDeductionRun.select(trait, value)), isTrue);
    }
    expect(run.apply(ShapeDeductionRun.gradeAction), isTrue);
    expect(run.designHits, 2);
    expect(run.points, 67);
    expect(run.correct, isFalse);
    expect(run.complete, isTrue);
  });
}

Iterable<List<int>> _enumerate(int remaining, int each) sync* {
  if (remaining == 0) {
    yield const [];
  } else {
    for (var option = 0; option < each; option++) {
      for (final suffix in _enumerate(remaining - 1, each)) {
        yield [option, ...suffix];
      }
    }
  }
}

bool _independent(ShapeClue clue, List<int> design) {
  final a = design[clue.left.trait.index] == clue.left.value ? 1 : 0;
  final b = design[clue.right.trait.index] == clue.right.value ? 1 : 0;
  final table = switch (clue.relation) {
    ShapeRelation.exactlyOne => const [false, true, true, false],
    ShapeRelation.neither => const [true, false, false, false],
    ShapeRelation.implies => const [true, true, false, true],
    ShapeRelation.equivalent => const [true, false, false, true],
  };
  return table[2 * a + b];
}

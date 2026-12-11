import 'package:cognivia/games/patterns/visual_analogy_rules.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Cell = (int, int);

String norm(Iterable<Cell> cells) {
  final list = cells.toList();
  final top = list.map((c) => c.$1).reduce((a, b) => a < b ? a : b);
  final left = list.map((c) => c.$2).reduce((a, b) => a < b ? a : b);
  return (list.map((c) => '${c.$1 - top},${c.$2 - left}').toList()..sort())
      .join(' ');
}

/// The eight symmetries of the square as integer matrices.
const matrices = [
  (1, 0, 0, 1),
  (0, 1, -1, 0),
  (-1, 0, 0, -1),
  (0, -1, 1, 0),
  (1, 0, 0, -1),
  (0, -1, -1, 0),
  (-1, 0, 0, 1),
  (0, 1, 1, 0),
];

Iterable<Cell> move(Iterable<Cell> cells, (int, int, int, int) m) =>
    cells.map((c) => (m.$1 * c.$1 + m.$2 * c.$2, m.$3 * c.$1 + m.$4 * c.$2));

void main() {
  test('3,000 seeded decks have one option that repeats the relation', () {
    for (final tier in VisualAnalogyTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = VisualAnalogyDeck(seed: seed * 283, tier: tier);
        final repeat = VisualAnalogyDeck(seed: seed * 283, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(figureKey(puzzle.a), figureKey(repeat.puzzles[index].a));
          final a = puzzle.a.shape.cells, b = puzzle.b.shape.cells;
          // A is asymmetric, so exactly one matrix maps it onto B.
          final relations = [
            for (final m in matrices)
              if (norm(move(a, m)) == norm(b)) m,
          ];
          expect(relations, hasLength(1));
          expect(relations.single, isNot(matrices.first));
          if (!tier.reflections) {
            expect(matrices.indexOf(relations.single), lessThan(4));
          }
          expect(puzzle.b.colour != puzzle.a.colour, tier.recolour);
          expect(puzzle.c.colour, puzzle.a.colour);
          final want =
              '${norm(move(puzzle.c.shape.cells, relations.single))}/${puzzle.b.colour.index}';
          final matching = [
            for (final (i, choice) in puzzle.choices.indexed)
              if ('${norm(choice.shape.cells)}/${choice.colour.index}' == want)
                i,
          ];
          expect(matching, [puzzle.answerIndex]);
          expect(
            puzzle.choices.map(figureKey).toSet(),
            hasLength(tier.choices),
          );
        }
      }
    }
  });

  test('the practice analogy is a half turn', () {
    final run = VisualAnalogyRun(VisualAnalogyDeck.practice());
    expect(run.puzzle.relation, [ShapeOperator.halfTurn]);
    expect(run.puzzle.answerIndex, 0);
    expect(run.apply(VisualAnalogyRun.answerAction(0)), isTrue);
    expect(run.correct, isTrue);
  });
}

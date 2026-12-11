import 'package:cognivia/games/patterns/color_pattern_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Completions of the row whose every token equals the one a period earlier,
/// for some period up to [maxUnit] shown at least twice.
List<int> completions(ColorPatternPuzzle puzzle) => [
  for (final (index, choice) in puzzle.choices.indexed)
    if (List.generate(puzzle.maxUnit, (p) => p + 1).any((period) {
      if (2 * period > puzzle.row.length) return false;
      final filled = [...puzzle.row]..[puzzle.blank] = choice;
      for (var i = 0; i < filled.length; i++) {
        if (filled[i] != filled[i % period]) return false;
      }
      return true;
    }))
      index,
];

void main() {
  test('3,000 seeded decks have exactly one completion within the grammar', () {
    for (final tier in ColorPatternTier.values) {
      final blanks = <int>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = ColorPatternDeck(seed: seed * 347, tier: tier);
        final repeat = ColorPatternDeck(seed: seed * 347, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.row, repeat.puzzles[index].row);
          expect(puzzle.row, hasLength(tier.length));
          expect(puzzle.row.toSet().length, greaterThanOrEqualTo(2));
          expect(puzzle.row.toSet().length, lessThanOrEqualTo(tier.palette));
          expect(puzzle.choices, hasLength(tier.choices));
          expect(puzzle.choices.toSet(), hasLength(tier.choices));
          expect(completions(puzzle), [puzzle.answerIndex]);
          expect(puzzle.valid, [puzzle.answerIndex]);
          blanks.add(puzzle.blank);
        }
      }
      expect(blanks, hasLength(tier.length));
    }
  });

  test('the practice row alternates two tokens', () {
    final run = ColorPatternRun(ColorPatternDeck.practice());
    expect(completions(run.puzzle), [1]);
    expect(run.apply(ColorPatternRun.answerAction(1)), isTrue);
    expect(run.correct, isTrue);
  });
}

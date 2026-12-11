import 'package:cognivia/games/patterns/rhythm_pattern_rules.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> beats(Measure measure, int slots) => [
  for (var s = 0; s < slots; s++) (measure >> s) % 2 == 1 ? 'x' : '.',
];

/// Choices that make every measure equal to the one a period earlier.
List<int> completions(RhythmPatternPuzzle puzzle) => [
  for (final (index, choice) in puzzle.choices.indexed)
    if ([
      for (var p = 1; p <= puzzle.period; p++)
        if (2 * p <= puzzle.row.length) p,
    ].any((p) {
      final filled = [...puzzle.row]..[puzzle.blank] = choice;
      return [
        for (var i = 0; i < filled.length; i++) filled[i] == filled[i % p],
      ].every((same) => same);
    }))
      index,
];

void main() {
  test('3,000 seeded decks have exactly one completing measure', () {
    for (final tier in RhythmPatternTier.values) {
      final blanks = <int>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = RhythmPatternDeck(seed: seed * 331, tier: tier);
        final repeat = RhythmPatternDeck(seed: seed * 331, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.row, repeat.puzzles[index].row);
          expect(puzzle.row, hasLength(tier.measures));
          expect(puzzle.row.toSet().length, greaterThanOrEqualTo(2));
          expect(puzzle.choices.toSet(), hasLength(tier.choices));
          for (final measure in [...puzzle.row, ...puzzle.choices]) {
            final pattern = beats(measure, tier.slots);
            expect(measure, lessThan(1 << tier.slots));
            expect(pattern.first, 'x');
            expect(
              pattern.where((b) => b == 'x').length,
              greaterThanOrEqualTo(1),
            );
          }
          expect(completions(puzzle), [puzzle.answerIndex]);
          expect(puzzle.valid, [puzzle.answerIndex]);
          blanks.add(puzzle.blank);
        }
      }
      expect(blanks, hasLength(tier.measures));
    }
  });

  test('the practice row alternates two measures', () {
    final run = RhythmPatternRun(RhythmPatternDeck.practice());
    expect(completions(run.puzzle), [1]);
    expect(beats(run.puzzle.answer, 4), ['x', 'x', '.', 'x']);
  });
}

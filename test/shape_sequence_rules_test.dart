import 'package:cognivia/games/patterns/shape_sequence_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks admit one next tile under the stated pattern grammar', () {
    for (final tier in ShapeSequenceTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = ShapeSequenceDeck(seed: seed, tier: tier);
        final replay = ShapeSequenceDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (round, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.shown, replay.puzzles[round].shown);
          expect(puzzle.options.toSet(), hasLength(4));
          final expected = [
            for (var property = 0; property < tier.traits; property++)
              _next(
                puzzle.rhythm,
                puzzle.shown.map((tile) => tile.valueAt(property)).toList(),
              ),
          ];
          final matching = [
            for (final (index, option) in puzzle.options.indexed)
              if (expected.indexed.every(
                (entry) => option.valueAt(entry.$1) == entry.$2,
              ))
                index,
          ];
          expect(matching, [puzzle.answerIndex]);
        }
      }
    }
  });

  test(
    'the unscored example fixes the next geometry using the reference rhythm',
    () {
      final run = ShapeSequenceRun(const ShapeSequenceDeck.practice());
      expect(run.puzzle.rhythm, ShapeRhythm.alternating);
      expect(run.answer(run.puzzle.answerIndex), isTrue);
      expect(run.points, 100);
      expect(run.apply('1'), isFalse);
    },
  );
}

int _next(ShapeRhythm rhythm, List<int> values) => switch (rhythm) {
  ShapeRhythm.alternating => values[values.length - 2],
  ShapeRhythm.cycle => values[values.length - 3],
  ShapeRhythm.doubled => values[values.length - 6],
  ShapeRhythm.mirrored => values[5 - (values.length % 6)],
};

import 'package:cognivia/games/spatial/mirror_image_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks have one exact fixed-grid answer across all four axes', () {
    for (final tier in MirrorImageTier.values) {
      final observed = <MirrorAxis>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = MirrorImageDeck(seed: seed, tier: tier);
        final repeat = MirrorImageDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          observed.add(puzzle.axis);
          expect(puzzle.reference.points, hasLength(tier.marks));
          expect(
            puzzle.options.map((pattern) => pattern.signature).toSet(),
            hasLength(tier.options),
          );
          expect(
            puzzle.options.map((pattern) => pattern.signature),
            repeat.puzzles[index].options.map((pattern) => pattern.signature),
          );
          final size = tier.size;
          final center = size - 1;
          final expected = <int, MirrorMark>{};
          for (final MapEntry(key: cell, value: mark)
              in puzzle.reference.points.entries) {
            final x = 2 * (cell % size) - center;
            final y = 2 * (cell ~/ size) - center;
            final (mirrorX, mirrorY) = switch (puzzle.axis) {
              MirrorAxis.vertical => (-x, y),
              MirrorAxis.horizontal => (x, -y),
              MirrorAxis.descending => (y, x),
              MirrorAxis.ascending => (-y, -x),
            };
            final target =
                ((mirrorY + center) ~/ 2) * size + (mirrorX + center) ~/ 2;
            expect(puzzle.reference.points.containsKey(target), isFalse);
            expected[target] = mark;
          }
          expect(puzzle.solution.points, expected);
          expect(puzzle.options[puzzle.answerIndex].points, expected);
          expect(
            puzzle.solution.reflect(puzzle.axis).signature,
            puzzle.reference.signature,
          );
          final labels = puzzle.reference.points.values.toList()
            ..sort((a, b) => a.index.compareTo(b.index));
          for (final option in puzzle.options) {
            expect(
              option.points.values.toList()
                ..sort((a, b) => a.index.compareTo(b.index)),
              labels,
            );
          }
        }
      }
      expect(observed, MirrorAxis.values.take(tier.axes).toSet());
    }
  });

  test('the near-miss marker swap is wrong and a grade is applied once', () {
    final run = MirrorImageRun(MirrorImageDeck.practice());
    final puzzle = run.puzzle;
    final moved = puzzle.solution.swapFirstTwoKinds();
    expect(moved.points.keys, puzzle.solution.points.keys);
    final wrong = puzzle.options.indexWhere(
      (option) => option.signature == moved.signature,
    );
    expect(run.apply('$wrong'), isTrue);
    expect(run.correct, isFalse);
    expect(run.apply('${puzzle.answerIndex}'), isFalse);
    expect(run.apply('-'), isTrue);
    expect(run.apply('${run.puzzle.answerIndex}'), isTrue);
    expect(run.correct, isTrue);
    expect(run.complete, isTrue);
    expect(run.points, 50);
  });
}

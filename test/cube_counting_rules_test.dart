import 'package:cognivia/games/spatial/cube_counting_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 deterministic structures have connected, bottom-supported stacks and exact layers',
    () {
      for (final tier in CubeCountingTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = CubeCountingDeck(seed: seed, tier: tier);
          final replay = CubeCountingDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final (index, puzzle) in deck.puzzles.indexed) {
            final cells = puzzle.heights.indexed
                .where((entry) => entry.$2 > 0)
                .map((entry) => entry.$1)
                .toSet();
            expect(puzzle.heights, replay.puzzles[index].heights);
            expect(puzzle.heights, hasLength(tier.side * tier.side));
            expect(
              puzzle.heights.every(
                (height) => height >= 0 && height <= tier.maxHeight,
              ),
              isTrue,
            );
            final count = puzzle.heights.fold(0, (sum, height) => sum + height);
            expect(puzzle.choices, hasLength(4));
            expect(puzzle.choices.toSet(), hasLength(4));
            expect(puzzle.choices[puzzle.answerIndex], count);
            final byLayer = [
              for (var layer = 1; layer <= puzzle.height; layer++)
                puzzle.layer(layer).length,
            ];
            expect(byLayer.fold(0, (a, b) => a + b), count);
            expect(byLayer.first, cells.length);
            final pending = [cells.first];
            final seen = {cells.first};
            while (pending.isNotEmpty) {
              final current = pending.removeLast();
              final row = current ~/ tier.side;
              final col = current % tier.side;
              for (final (r, c) in [
                (row - 1, col),
                (row + 1, col),
                (row, col - 1),
                (row, col + 1),
              ]) {
                if (r < 0 || r >= tier.side || c < 0 || c >= tier.side) {
                  continue;
                }
                final cell = r * tier.side + c;
                if (cells.contains(cell) && seen.add(cell)) pending.add(cell);
              }
            }
            expect(seen, cells);
          }
        }
      }
    },
  );

  test('practice layers add up to the solution', () {
    final run = CubeCountingRun(const CubeCountingDeck.practice());
    expect(run.puzzle.layer(1), {0, 1, 2});
    expect(run.puzzle.layer(2), {0});
    for (var turn = 0; turn < 4; turn++) {
      final rotated = {
        for (var row = 0; row < 2; row++)
          for (var col = 0; col < 2; col++)
            run.puzzle.rotatedIndex(row, col, turn),
      };
      expect(rotated, {0, 1, 2, 3});
    }
    expect(run.puzzle.rotatedIndex(0, 0, 1), 2);
    expect(run.puzzle.rotatedIndex(0, 0, 4), 0);
    expect(run.apply(run.puzzle.answerIndex.toString()), isTrue);
    expect(run.points, 100);
  });
}

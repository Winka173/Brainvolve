import 'package:cognivia/games/patterns/mosaic_match_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// The tile map to build: the target, or its mirror computed from corners.
List<int> goal(MosaicPuzzle puzzle) {
  final n = puzzle.size;
  // Corners as (top?, left?) pairs, flipped left to right for a mirror.
  const corners = [(true, true), (true, false), (false, false), (false, true)];
  return [
    for (var r = 0; r < n; r++)
      for (var c = 0; c < n; c++)
        puzzle.mirror
            ? corners.indexOf((
                corners[puzzle.target[r * n + n - 1 - c]].$1,
                !corners[puzzle.target[r * n + n - 1 - c]].$2,
              ))
            : puzzle.target[r * n + c],
  ];
}

void main() {
  test('3,000 seeded decks have distinct targets with every orientation', () {
    for (final tier in MosaicMatchTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = MosaicMatchDeck(seed: seed * 311, tier: tier);
        final repeat = MosaicMatchDeck(seed: seed * 311, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        expect(
          deck.puzzles.map((p) => p.target.join()).toSet(),
          hasLength(tier.rounds),
        );
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.target, repeat.puzzles[index].target);
          expect(puzzle.target, hasLength(tier.size * tier.size));
          expect(puzzle.target.toSet(), {0, 1, 2, 3});
          expect(puzzle.mirror, tier.mirror);
          expect(puzzle.goal, goal(puzzle));
        }
      }
    }
  });

  test('turning every tile to the goal, and only then, is exact', () {
    final deck = MosaicMatchDeck(seed: 61, tier: MosaicMatchTier.advanced);
    final run = MosaicMatchRun(deck);
    for (var round = 0; round < deck.puzzles.length; round++) {
      if (round > 0) expect(run.apply(MosaicMatchRun.advanceAction), isTrue);
      final target = goal(run.puzzle);
      for (final (cell, tile) in target.indexed) {
        for (var turn = 0; turn < tile; turn++) {
          expect(run.apply(MosaicMatchRun.turnAction(cell)), isTrue);
        }
      }
      if (round == 0) {
        expect(run.apply(MosaicMatchRun.turnAction(0)), isTrue);
        expect(run.mismatches, [0]);
      }
      expect(run.edits, lessThanOrEqualTo(MosaicMatchRun.editLimit));
      expect(run.apply(MosaicMatchRun.checkAction), isTrue);
      expect(run.correct, round != 0);
    }
    expect(run.points, (100 * 5 / 6).round());
  });

  test('the practice mosaic needs three turns', () {
    final run = MosaicMatchRun(MosaicMatchDeck.practice());
    for (final cell in [1, 2, 2, 2, 3, 3]) {
      run.apply(MosaicMatchRun.turnAction(cell));
    }
    expect(run.mismatches, isEmpty);
  });
}

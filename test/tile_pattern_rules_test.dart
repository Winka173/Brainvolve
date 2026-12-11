import 'package:cognivia/games/patterns/tile_pattern_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Whether [tile] at the gap agrees with every neighbour along shared edges.
bool fitsGap(TilePatternPuzzle puzzle, EdgeTile tile) {
  final n = puzzle.size;
  final r = puzzle.gap ~/ n, c = puzzle.gap % n;
  EdgeTile? at(int rr, int cc) =>
      rr < 0 || cc < 0 || rr >= n || cc >= n ? null : puzzle.tiles[rr * n + cc];
  final up = at(r - 1, c), right = at(r, c + 1);
  final down = at(r + 1, c), left = at(r, c - 1);
  return (up == null || up.bottom == tile.top) &&
      (right == null || right.left == tile.right) &&
      (down == null || down.top == tile.bottom) &&
      (left == null || left.right == tile.left);
}

void main() {
  test('3,000 seeded decks have consistent edges and one fitting tile', () {
    for (final tier in TilePatternTier.values) {
      final gaps = <int>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = TilePatternDeck(seed: seed * 293, tier: tier);
        final repeat = TilePatternDeck(seed: seed * 293, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          final n = tier.size;
          expect(
            puzzle.tiles.map((t) => t.key),
            repeat.puzzles[index].tiles.map((t) => t.key),
          );
          for (var r = 0; r < n; r++) {
            for (var c = 0; c < n; c++) {
              final tile = puzzle.tiles[r * n + c];
              if (c + 1 < n) {
                expect(tile.right, puzzle.tiles[r * n + c + 1].left);
              }
              if (r + 1 < n) {
                expect(tile.bottom, puzzle.tiles[(r + 1) * n + c].top);
              }
            }
          }
          expect(
            puzzle.tiles.expand((t) => t.edges).toSet().length,
            lessThanOrEqualTo(tier.colours),
          );
          expect(
            puzzle.choices.map((t) => t.key).toSet(),
            hasLength(tier.choices),
          );
          final fitting = [
            for (final (i, tile) in puzzle.choices.indexed)
              if (fitsGap(puzzle, tile)) i,
          ];
          expect(fitting, [puzzle.answerIndex]);
          expect(puzzle.choices[puzzle.answerIndex].key, puzzle.answer.key);
          gaps.add(puzzle.gap);
        }
      }
      expect(gaps, hasLength(tier.size * tier.size));
    }
  });

  test('a quarter turn moves the left edge to the top', () {
    const tile = EdgeTile(
      RushCategory.amberCircle,
      RushCategory.greenTriangle,
      RushCategory.blueSquare,
      RushCategory.roseDiamond,
    );
    expect(tile.turned.edges, [
      RushCategory.roseDiamond,
      RushCategory.amberCircle,
      RushCategory.greenTriangle,
      RushCategory.blueSquare,
    ]);
    final run = TilePatternRun(TilePatternDeck.practice());
    expect(run.puzzle.answerIndex, 0);
  });
}

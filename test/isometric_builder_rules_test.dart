import 'package:cognivia/games/spatial/isometric_builder_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Enumerates height maps on the occupied cells, abandoning a branch once any
/// stack exceeds the tallest stack its column or row shows, and keeps those
/// whose three views equal the target's.
List<String> models(int side, int layers, List<int> target) {
  final front = [
    for (var c = 0; c < side; c++)
      [
        for (var r = 0; r < side; r++) target[r * side + c],
      ].reduce((a, b) => a > b ? a : b),
  ];
  final right = [
    for (var r = 0; r < side; r++)
      [
        for (var c = 0; c < side; c++) target[r * side + c],
      ].reduce((a, b) => a > b ? a : b),
  ];
  final occupied = [
    for (var i = 0; i < target.length; i++)
      if (target[i] > 0) i,
  ];
  final found = <String>[];
  final h = List.filled(side * side, 0);
  bool exact() {
    for (var c = 0; c < side; c++) {
      var top = 0;
      for (var r = 0; r < side; r++) {
        if (h[r * side + c] > top) top = h[r * side + c];
      }
      if (top != front[c]) return false;
    }
    for (var r = 0; r < side; r++) {
      var top = 0;
      for (var c = 0; c < side; c++) {
        if (h[r * side + c] > top) top = h[r * side + c];
      }
      if (top != right[r]) return false;
    }
    return true;
  }

  void fill(int k) {
    if (k == occupied.length) {
      if (exact()) found.add(h.join(','));
      return;
    }
    final cell = occupied[k];
    for (var v = 1; v <= layers; v++) {
      if (v > front[cell % side] || v > right[cell ~/ side]) break;
      h[cell] = v;
      fill(k + 1);
    }
    h[cell] = 0;
  }

  fill(0);
  return found;
}

void main() {
  test('3,000 seeded decks show views that fit exactly one model', () {
    var fallbacks = 0;
    for (final tier in IsometricBuilderTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = IsometricBuilderDeck(seed: seed * 1601, tier: tier);
        final repeat = IsometricBuilderDeck(seed: seed * 1601, tier: tier);
        fallbacks += deck.fallbacks;
        expect(deck.puzzles, hasLength(tier.rounds));
        expect(
          deck.puzzles.map((p) => p.target.join()).toSet(),
          hasLength(tier.rounds),
        );
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.target, repeat.puzzles[index].target);
          expect(puzzle.target.reduce((a, b) => a > b ? a : b), tier.layers);
          expect(models(tier.side, tier.layers, puzzle.target), [
            puzzle.target.join(','),
          ]);
        }
      }
    }
    expect(fallbacks, 0);
  });

  test('fallback models and the practice model are uniquely determined', () {
    for (final tier in IsometricBuilderTier.values) {
      for (final heights in IsometricBuilderDeck.fallback[tier]!) {
        expect(models(tier.side, tier.layers, heights), [heights.join(',')]);
        expect(BlockViews.of(tier.side, heights).count(), 1);
      }
    }
    final practice = IsometricBuilderDeck.practice().puzzles.single;
    expect(models(2, 2, practice.target), ['1,0,2,1']);
  });

  test('a build with the same footprint but other heights is rejected', () {
    final run = IsometricBuilderRun(IsometricBuilderDeck.practice());
    for (final cell in [0, 2, 3]) {
      expect(run.apply(IsometricBuilderRun.cellAction(cell)), isTrue);
    }
    expect(run.apply(IsometricBuilderRun.layerAction(2)), isTrue);
    expect(run.apply(IsometricBuilderRun.cellAction(3)), isTrue);
    expect(run.mismatched, (top: false, front: true, right: false));
    expect(run.apply(IsometricBuilderRun.checkAction), isTrue);
    expect(run.correct, isFalse);
    expect(run.points, 0);

    final again = IsometricBuilderRun(IsometricBuilderDeck.practice());
    for (final cell in [0, 2, 3]) {
      again.apply(IsometricBuilderRun.cellAction(cell));
    }
    again.apply(IsometricBuilderRun.layerAction(2));
    again.apply(IsometricBuilderRun.cellAction(2));
    expect(again.mismatched, (top: false, front: false, right: false));
    again.apply(IsometricBuilderRun.checkAction);
    expect(again.correct, isTrue);
    expect(again.points, 100);
  });
}

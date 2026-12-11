import 'package:cognivia/games/speed/symbol_sprint_rules.dart';
import 'package:flutter_test/flutter_test.dart';

String cells(Iterable<(int, int)> points) {
  final list = points.toList();
  final top = list.map((p) => p.$1).reduce((a, b) => a < b ? a : b);
  final left = list.map((p) => p.$2).reduce((a, b) => a < b ? a : b);
  return (list.map((p) => '${p.$1 - top},${p.$2 - left}').toList()..sort())
      .join(' ');
}

/// All rotations and reflections, computed with explicit matrices.
Set<String> family(GridShape shape) => {
  for (final (a, b, c, d) in const [
    (1, 0, 0, 1),
    (0, -1, 1, 0),
    (-1, 0, 0, -1),
    (0, 1, -1, 0),
    (-1, 0, 0, 1),
    (1, 0, 0, -1),
    (0, 1, 1, 0),
    (0, -1, -1, 0),
  ])
    cells(shape.cells.map((p) => (a * p.$1 + b * p.$2, c * p.$1 + d * p.$2))),
};

void main() {
  test('3,000 seeded decks balance exact matches against near misses', () {
    for (final tier in SymbolSprintTier.values) {
      var nearMisses = 0;
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = SymbolSprintDeck(seed: seed * 701, tier: tier);
        final repeat = SymbolSprintDeck(seed: seed * 701, tier: tier);
        expect(deck.blocks, hasLength(tier.blocks));
        for (final (index, block) in deck.blocks.indexed) {
          expect(block, hasLength(tier.items));
          final targets = block.first.targets;
          expect(targets, hasLength(tier.targets));
          final targetCells = {for (final t in targets) cells(t.cells)};
          expect(targetCells, hasLength(tier.targets));
          for (final target in targets) {
            expect(family(target), hasLength(8));
          }
          if (tier.targets == 2) {
            expect(
              family(targets[0]).intersection(family(targets[1])),
              isEmpty,
            );
          }
          var matches = 0;
          for (final (position, item) in block.indexed) {
            expect(
              item.symbol.signature,
              repeat.blocks[index][position].symbol.signature,
            );
            expect(item.targets, targets);
            final exact = targetCells.contains(cells(item.symbol.cells));
            expect(item.answerIndex, exact ? 0 : 1);
            if (exact) matches++;
            final nearMiss =
                !exact &&
                targets.any(
                  (t) => family(t).contains(cells(item.symbol.cells)),
                );
            if (nearMiss) nearMisses++;
            if (!tier.similar) expect(nearMiss, isFalse);
          }
          expect((2 * matches - tier.items).abs(), lessThanOrEqualTo(1));
        }
      }
      if (tier.similar) expect(nearMisses, greaterThan(1000));
    }
  });

  test('the practice block matches the target only exactly', () {
    final run = SymbolSprintRun(
      SymbolSprintDeck.practice(),
      TimedChoiceMode.untimed,
    );
    expect(run.applyAt(SymbolSprintRun.showAction, 0), isTrue);
    for (final (answer, at) in [(0, 300), (1, 700), (1, 1100), (0, 1500)]) {
      expect(run.applyAt(SymbolSprintRun.answerAction(answer), at), isTrue);
    }
    expect(run.points, 100);
  });
}

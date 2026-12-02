import 'package:cognivia/games/logic/knights_tour_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks contain unique boards with independently verified tours',
    () {
      for (final tier in KnightsTourTier.values) {
        final seen = <String>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = KnightsTourDeck(seed: seed, tier: tier);
          final keys = <String>{};
          for (final puzzle in deck.puzzles) {
            final path = puzzle.witness;
            final count = tier.rows * tier.columns;
            final key = '${puzzle.start}/${puzzle.open.toList()..sort()}';
            expect(keys.add(key), isTrue);
            if (!seen.add(key)) continue;
            expect(path.toSet(), unorderedEquals(puzzle.open));
            expect(path, hasLength(tier.openCells));
            expect(path, everyElement(inInclusiveRange(0, count - 1)));
            for (var index = 1; index < path.length; index++) {
              final previous = path[index - 1];
              final current = path[index];
              final width = tier.columns;
              final dy = (current ~/ width - previous ~/ width).abs();
              final dx = (current % width - previous % width).abs();
              expect(dx * dy == 2 && dx + dy == 3, isTrue);
            }
          }
          expect(keys, hasLength(tier.rounds));
        }
        expect(seen, hasLength(greaterThan(40)));
      }
    },
  );

  test(
    'rejects obstacles, revisits and wrong leaps, and retains undo effort',
    () {
      final run = KnightsTourRun(KnightsTourDeck.practice());
      final witness = run.puzzle.witness;
      expect(run.apply(KnightsTourRun.undoAction), isFalse);
      expect(run.apply(KnightsTourRun.visit(run.current)), isFalse);
      expect(run.apply(KnightsTourRun.visit(3)), isFalse);
      expect(run.apply(KnightsTourRun.visit(14)), isFalse);
      expect(run.apply(KnightsTourRun.visit(witness[1])), isTrue);
      expect(run.apply(KnightsTourRun.visit(witness.first)), isFalse);
      expect(run.apply(KnightsTourRun.undoAction), isTrue);
      expect(run.current, witness.first);
      expect(run.effort, 1);
      for (final next in witness.skip(1)) {
        expect(run.apply(KnightsTourRun.visit(next)), isTrue);
      }
      expect(run.path, witness);
      expect(run.complete, isTrue);
      expect(run.points, 94);
    },
  );

  test('an independently derived route earns full points', () {
    final run = KnightsTourRun(KnightsTourDeck.practice());
    final options = run.puzzle.open.toList()..sort();
    final path = [run.puzzle.start];
    bool search() {
      if (path.length == options.length) return true;
      final last = path.last;
      for (final cell in options) {
        final row = (cell ~/ 5 - last ~/ 5).abs();
        final column = (cell % 5 - last % 5).abs();
        if (row * column != 2 || path.contains(cell)) continue;
        path.add(cell);
        if (search()) return true;
        path.removeLast();
      }
      return false;
    }

    expect(search(), isTrue);
    for (final cell in path.skip(1)) {
      expect(run.apply(KnightsTourRun.visit(cell)), isTrue);
    }
    expect(run.points, 100);
    expect(run.complete, isTrue);
  });
}

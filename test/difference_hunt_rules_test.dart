import 'package:cognivia/games/attention/difference_hunt_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 scene decks contain exactly the promised differences', () {
    for (final tier in DifferenceHuntTier.values) {
      final observed = <String>{};
      final kinds = <GardenDetail>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = DifferenceHuntDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final puzzle in deck.puzzles) {
          expect(puzzle.before, hasLength(tier.rows * tier.columns));
          expect(puzzle.after, hasLength(puzzle.before.length));
          final inferred = <int, SceneChange>{};
          for (final (cell, original) in puzzle.before.indexed) {
            final updated = puzzle.after[cell];
            for (final tile in [original, updated]) {
              kinds.add(tile.item);
              expect(
                tile.detail,
                tile.item == GardenDetail.empty ? 0 : inInclusiveRange(1, 3),
              );
            }
            if (original == updated) continue;
            inferred[cell] = switch ((original.item, updated.item)) {
              (GardenDetail.empty, _) ||
              (_, GardenDetail.empty) => SceneChange.addOrRemove,
              (final first, final second) when first == second =>
                SceneChange.detail,
              _ => SceneChange.replace,
            };
          }
          expect(inferred, puzzle.changes);
          expect(inferred, hasLength(tier.count));
          expect(inferred.values.toSet(), tier.types.toSet());
          observed.add('${puzzle.before}/${puzzle.after}');
        }
      }
      expect(kinds, GardenDetail.values.toSet());
      expect(observed, hasLength(greaterThan(1000)));
    }
  });

  test(
    'grades exact changed areas, enforces the quota and permits revision',
    () {
      for (final (actions, points) in [
        ('14+', 100),
        ('04+', 50),
        ('02+', 0),
        ('0014+', 100),
      ]) {
        final run = DifferenceHuntRun(DifferenceHuntDeck.practice());
        expect(run.apply('+'), isFalse);
        expect(run.apply('p'), isFalse);
        for (final action in actions.split('')) {
          expect(run.apply(action), isTrue, reason: actions);
        }
        expect(run.points, points);
        expect(run.complete, isTrue);
        expect(run.apply('1'), isFalse);
      }
      final draft = DifferenceHuntRun(DifferenceHuntDeck.practice());
      expect(draft.apply('1'), isTrue);
      expect(draft.apply('4'), isTrue);
      expect(draft.apply('0'), isFalse);
      expect(draft.apply('4'), isTrue);
      expect(draft.apply('0'), isTrue);
    },
  );
}

import 'package:cognivia/games/attention/difference_hunt_rules.dart';
import 'package:cognivia/games/attention/target_counting_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks contain the requested patch types and exact visible sums',
    () {
      for (final tier in TargetCountingTier.values) {
        final possibleTotals = <int>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = TargetCountingDeck(seed: seed, tier: tier);
          final copy = TargetCountingDeck(seed: seed, tier: tier);
          expect(deck.scenes.length, tier.rounds);
          expect(
            deck.scenes.take(6).map((scene) => scene.target).toSet().length,
            6,
          );
          for (var round = 0; round < deck.scenes.length; round++) {
            final puzzle = deck.scenes[round];
            expect(puzzle.scene, copy.scenes[round].scene);
            expect(puzzle.scene.length, tier.rows * tier.columns);
            var sum = 0;
            final targetPatches = <int>[];
            final kinds = <GardenDetail>{};
            for (final patch in puzzle.scene) {
              kinds.add(patch.item);
              if (patch.item == GardenDetail.empty) {
                expect(patch.detail, 0);
              } else {
                expect(patch.detail, inInclusiveRange(1, 3));
              }
              if (patch.item == puzzle.target) {
                targetPatches.add(patch.detail);
                sum += patch.detail;
              }
            }
            expect(kinds, unorderedEquals(GardenDetail.values));
            expect(targetPatches.length, tier.patches);
            expect(targetPatches.toSet().length, greaterThan(1));
            expect(puzzle.count, sum);
            possibleTotals.add(sum);
          }
        }
        expect(possibleTotals.length, greaterThan(3));
      }
    },
  );

  test(
    'counting has separate phases and scores only an exact submitted total',
    () {
      const mode = TargetCountingMode.timed;
      final run = TargetCountingRun(TargetCountingDeck.practice(), mode);
      expect(run.apply('6'), isFalse);
      expect(run.applyAt(TargetCountingRun.showAction, 300), isTrue);
      expect(run.apply('6'), isFalse);
      run.activeMs += 2000;
      expect(run.remainingMs, 3200);
      expect(run.applyAt(TargetCountingRun.hideAction, 100), isFalse);
      expect(run.applyAt(TargetCountingRun.hideAction, 5500), isTrue);
      expect(run.apply(TargetCountingRun.submitAction), isFalse);
      expect(run.apply('0'), isTrue);
      expect(run.apply('6'), isFalse);
      expect(run.apply(TargetCountingRun.deleteAction), isTrue);
      expect(run.apply('1'), isTrue);
      expect(run.apply('6'), isTrue);
      expect(run.apply('9'), isFalse);
      expect(run.apply(TargetCountingRun.deleteAction), isTrue);
      expect(run.apply(TargetCountingRun.deleteAction), isTrue);
      expect(run.apply('6'), isTrue);
      expect(run.apply(TargetCountingRun.submitAction), isTrue);
      expect(run.points, 100);
      expect(run.complete, isTrue);
      expect(run.apply(TargetCountingRun.advanceAction), isFalse);
      expect(run.apply(TargetCountingRun.submitAction), isFalse);
    },
  );
}

import 'package:cognivia/games/attention/ignore_noise_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 shuffled schedules balance every direction and condition', () {
    for (final tier in IgnoreNoiseTier.values) {
      final distinctOrders = <String>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = IgnoreNoiseDeck(seed: seed, tier: tier);
        final duplicate = IgnoreNoiseDeck(seed: seed, tier: tier);
        final signatures = <String>[];
        final counts = <(NoiseDirection, bool), int>{};
        for (final (index, cue) in deck.cues.indexed) {
          final arrows = cue.arrows.toList();
          final center = tier.flankersPerSide;
          expect(arrows.length, center * 2 + 1);
          expect(arrows[center], cue.target);
          final flanks = [...arrows]..removeAt(center);
          expect(flanks.toSet().length, 1);
          expect(flanks.first == arrows[center], cue.aligned);
          if (!cue.aligned) {
            const opposite = {
              NoiseDirection.left: NoiseDirection.right,
              NoiseDirection.right: NoiseDirection.left,
              NoiseDirection.up: NoiseDirection.down,
              NoiseDirection.down: NoiseDirection.up,
            };
            expect(flanks.first, opposite[arrows[center]]);
          }
          final condition = (arrows[center], flanks.first == arrows[center]);
          counts.update(condition, (value) => value + 1, ifAbsent: () => 1);
          expect(arrows, duplicate.cues[index].arrows);
          signatures.add('${arrows[center].name}${condition.$2}');
        }
        expect(deck.cues.length, tier.rounds);
        expect(counts.length, tier.directions.length * 2);
        expect(counts.values, everyElement(tier.repetitions));
        distinctOrders.add(signatures.join('/'));
      }
      expect(distinctOrders.length, greaterThan(100));
    }
  });

  test(
    'exact deadline separates valid responses, timeouts and split results',
    () {
      final run = IgnoreNoiseRun(
        IgnoreNoiseDeck.practice(),
        IgnoreNoiseMode.timed,
      );
      const show = IgnoreNoiseRun.showAction;
      const timeout = IgnoreNoiseRun.timeoutAction;
      const advance = IgnoreNoiseRun.advanceAction;
      expect(run.applyAt('L', 0), isFalse);
      expect(run.applyAt(show, 90), isTrue);
      expect(run.applyAt(timeout, 4489), isFalse);
      expect(run.applyAt('U', 4489), isFalse);
      expect(run.applyAt('L', 4489), isTrue);
      expect(run.correct, isTrue);
      expect(run.selected, NoiseDirection.left);
      expect(run.applyAt(advance, 4489), isTrue);
      expect(run.applyAt(show, 5000), isTrue);
      run.activeMs = 5200;
      expect(run.remainingMs, 4200);
      expect(run.applyAt('R', 9400), isFalse);
      expect(run.applyAt(timeout, 9400), isTrue);
      expect(run.apply(advance), isFalse);
      expect(run.complete, isTrue);
      expect((run.alignedHits, run.opposedHits, run.timeouts), (1, 0, 1));
      expect(run.points, 50);
    },
  );
}

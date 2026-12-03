import 'package:cognivia/games/math/prime_hunter_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks agree with a sieve and have their promised density and factor options',
    () {
      final sieve = List.filled(PrimeHunterTier.advanced.ceiling + 1, true);
      sieve[0] = sieve[1] = false;
      for (var base = 2; base * base < sieve.length; base++) {
        if (!sieve[base]) continue;
        for (var n = base * base; n < sieve.length; n += base) {
          sieve[n] = false;
        }
      }
      for (final tier in PrimeHunterTier.values) {
        final observedDensity = <int>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = PrimeHunterDeck(seed: seed, tier: tier);
          final repeat = PrimeHunterDeck(seed: seed, tier: tier);
          expect(deck.panels, hasLength(tier.rounds));
          expect(
            deck.panels.map((panel) => panel.composite).toSet(),
            hasLength(tier.rounds),
          );
          for (final (index, panel) in deck.panels.indexed) {
            expect(panel.values, repeat.panels[index].values);
            expect(panel.factors, repeat.panels[index].factors);
            expect(panel.values.toSet(), hasLength(tier.cards));
            expect(
              panel.values.every(
                (value) => value >= 1 && value <= tier.ceiling,
              ),
              isTrue,
            );
            expect(
              panel.values.contains(1),
              tier == PrimeHunterTier.starter && index == 0,
            );
            final exactPrimes = {
              for (final (index, value) in panel.values.indexed)
                if (sieve[value]) index,
            };
            expect(panel.primes, exactPrimes);
            observedDensity.add(exactPrimes.length);
            expect(sieve[panel.composite], isFalse);
            expect(panel.values, contains(panel.composite));
            expect(panel.factors.toSet(), hasLength(tier.factorChoices));
            final correctFactors = [
              for (final candidate in panel.factors)
                if ((panel.composite ~/ candidate) * candidate ==
                    panel.composite)
                  candidate,
            ];
            expect(correctFactors, panel.factors.where(panel.proves));
            expect(correctFactors.length, inInclusiveRange(1, 2));
            if (tier == PrimeHunterTier.advanced) {
              expect(
                [2, 3].every((factor) => panel.composite % factor != 0),
                isTrue,
              );
            }
          }
        }
        expect(observedDensity, {
          for (var d = 0; d < tier.densityChoices; d++) tier.fewestPrimes + d,
        });
      }
    },
  );

  test(
    'one is rejected, either valid factor counts, and misses and extra marks affect scoring',
    () {
      final run = PrimeHunterRun(PrimeHunterDeck.practice());
      expect(run.apply(PrimeHunterRun.cardAction(15)), isFalse);
      expect(run.apply(PrimeHunterRun.factorAction(5)), isFalse);
      for (final index in [0, 1, 3]) {
        expect(run.apply(PrimeHunterRun.cardAction(index)), isTrue);
      }
      expect(run.apply(PrimeHunterRun.factorAction(1)), isTrue);
      expect(run.apply(PrimeHunterRun.factorAction(1)), isTrue);
      expect(run.factor, isNull);
      expect(run.apply(PrimeHunterRun.factorAction(3)), isTrue);
      expect(run.apply(PrimeHunterRun.checkAction), isTrue);
      expect((run.found, run.misses, run.extra, run.proofs), (2, 1, 1, 1));
      expect(run.correct, isFalse);
      expect(run.points, 60);
      expect(run.apply(PrimeHunterRun.cardAction(5)), isFalse);
      expect(run.apply(PrimeHunterRun.advanceAction), isFalse);
      expect(run.panel.proves(3), isTrue);
      expect(run.panel.proves(7), isTrue);
      expect(run.panel.proves(21), isFalse);
      expect(run.panel.proves(1), isFalse);
    },
  );
}

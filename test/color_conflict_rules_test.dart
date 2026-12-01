import 'package:cognivia/games/attention/color_conflict_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('seeded decks balance the instructions, congruence and answers', () {
    for (final tier in ColorConflictTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = ColorConflictDeck.generate(seed: seed, tier: tier);
        final repeated = ColorConflictDeck.generate(seed: seed, tier: tier);
        expect(deck.prompts, repeated.prompts);
        expect(deck.prompts.length, tier.rounds);
        for (final rule in ColorConflictRule.values) {
          final prompts = deck.prompts.where((prompt) => prompt.rule == rule);
          expect(prompts.length * 2, tier.rounds);
          expect(
            prompts.where((prompt) => prompt.ink != prompt.word).length,
            tier.conflictsPerRule,
          );
          final counts = [
            for (final ink in deck.palette)
              prompts.where((prompt) => prompt.correct == ink).length,
          ]..sort();
          expect(counts.last - counts.first, lessThanOrEqualTo(1));
          for (final prompt in prompts) {
            expect(deck.palette, containsAll({prompt.ink, prompt.word}));
            expect(
              prompt.correct,
              prompt.rule == ColorConflictRule.ink ? prompt.ink : prompt.word,
            );
          }
        }
        for (var i = 2; i < deck.prompts.length; i++) {
          expect({
            deck.prompts[i].rule,
            deck.prompts[i - 1].rule,
            deck.prompts[i - 2].rule,
          }, hasLength(2));
        }
      }
    }
  });

  test('scores accuracy and timing separately and catches deadline ties', () {
    final deck = ColorConflictDeck.generate(
      seed: 81,
      tier: ColorConflictTier.starter,
    );
    final run = ColorConflictRun(deck, timed: true);
    final deadline = deck.tier.deadline;
    expect(
      () =>
          run.submit(null, elapsed: deadline - const Duration(microseconds: 1)),
      throwsArgumentError,
    );
    expect(() => run.submit(run.prompt.correct), throwsArgumentError);
    final tie = run.submit(run.prompt.correct, elapsed: deadline);
    expect(tie.timedOut, isTrue);
    expect(tie.correct, isFalse);
    run.submit(run.prompt.correct, elapsed: const Duration(milliseconds: 240));
    run.submit(run.prompt.correct, elapsed: const Duration(milliseconds: 400));
    run.submit(
      run.prompt.correct,
      elapsed: const Duration(milliseconds: 1000),
      timingEligible: false,
    );
    while (!run.complete) {
      run.submit(
        deck.palette.firstWhere((color) => color != run.prompt.correct),
        elapsed: const Duration(milliseconds: 90),
      );
    }
    expect(run.correct, 3);
    expect(run.points, 25);
    expect(run.timeouts, 1);
    expect(run.medianCorrect, const Duration(milliseconds: 320));
    expect(() => run.submit(null, elapsed: deadline), throwsStateError);
  });

  test('self-paced mode stores accuracy without manufacturing timing', () {
    final deck = ColorConflictDeck.generate(
      seed: 12,
      tier: ColorConflictTier.advanced,
    );
    final run = ColorConflictRun(deck, timed: false);
    expect(() => run.submit(null), throwsArgumentError);
    expect(
      () => run.submit(run.prompt.correct, elapsed: Duration.zero),
      throwsArgumentError,
    );
    while (!run.complete) {
      run.submit(run.prompt.correct);
    }
    expect(run.points, 100);
    expect(run.timeouts, 0);
    expect(run.medianCorrect, isNull);
    expect(
      () => ColorConflictDeck.generate(seed: 0, tier: deck.tier),
      throwsRangeError,
    );
  });

  test(
    'monotonic clock counts active exposure and excludes paused latency',
    () {
      var now = Duration.zero;
      final clock = ColorConflictClock(() => now)..resume();
      now += const Duration(milliseconds: 430);
      clock.pause();
      now += const Duration(seconds: 8);
      expect(clock.elapsed, const Duration(milliseconds: 430));
      clock.resume();
      now += const Duration(milliseconds: 200);
      clock.resume();
      expect(clock.elapsed, const Duration(milliseconds: 630));
      clock.reset();
      now += const Duration(milliseconds: 1000);
      expect(clock.elapsed, Duration.zero);
    },
  );
}

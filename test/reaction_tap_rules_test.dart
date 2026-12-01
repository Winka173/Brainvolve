import 'package:cognivia/games/speed/reaction_tap_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'every trial has a bounded seeded foreperiod and generation replays',
    () {
      for (final tier in ReactionTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final first = ReactionPlan(seed: seed, tier: tier);
          final replay = ReactionPlan(seed: seed, tier: tier);
          final waits = <Duration>{};
          for (var trial = 0; trial < tier.rounds; trial++) {
            final delay = first.delay(trial, attempt: 0);
            expect(delay, replay.delay(trial, attempt: 0));
            expect(delay >= tier.minWait && delay <= tier.maxWait, isTrue);
            expect(first.delay(trial, attempt: 1), isNot(delay));
            waits.add(delay);
          }
          expect(waits.length, greaterThanOrEqualTo(tier.rounds - 1));
        }
      }
    },
  );

  test(
    'input is early until the frame is presented and the response clock starts',
    () {
      const wait = Duration(milliseconds: 1600);
      const window = Duration(milliseconds: 1200);
      var now = Duration.zero;
      ReactionTrial start() =>
          ReactionTrial(wait: wait, window: window, now: () => now);

      final early = start();
      now += wait - const Duration(microseconds: 1);
      expect(early.prepareSignal(), isFalse);
      expect(early.press()!.kind, ReactionOutcome.early);
      expect(early.press(), isNull);
      expect(early.presentSignal(), isFalse);

      final presentation = start();
      now += wait;
      expect(presentation.prepareSignal(), isTrue);
      expect(presentation.press()!.kind, ReactionOutcome.early);

      final response = start();
      now += wait + const Duration(milliseconds: 240);
      expect(response.prepareSignal(), isTrue);
      now += const Duration(milliseconds: 85);
      expect(response.presentSignal(), isTrue);
      now += const Duration(milliseconds: 255);
      expect(response.expire(), isNull);
      expect(response.press(), (
        kind: ReactionOutcome.hit,
        elapsed: const Duration(milliseconds: 255),
      ));
      expect(response.expire(), isNull);
    },
  );

  test(
    'deadline ties miss and an interruption cancels a trial without a score',
    () {
      var now = Duration.zero;
      const wait = Duration(seconds: 1);
      const window = Duration(milliseconds: 900);
      final trial = ReactionTrial(wait: wait, window: window, now: () => now);
      now += wait;
      expect(trial.prepareSignal(), isTrue);
      expect(trial.presentSignal(), isTrue);
      now += window;
      expect(trial.press()!.kind, ReactionOutcome.missed);

      final paused = ReactionTrial(wait: wait, window: window, now: () => now);
      now += wait;
      expect(paused.prepareSignal(), isTrue);
      expect(paused.presentSignal(), isTrue);
      expect(paused.interrupt(), isTrue);
      now += const Duration(seconds: 30);
      expect(paused.press(), isNull);
      expect(paused.expire(), isNull);
      expect(paused.phase, ReactionPhase.interrupted);
    },
  );

  test('accuracy, false starts and correct-time median remain separate', () {
    final run = ReactionRun(ReactionPlan(seed: 17, tier: ReactionTier.starter));
    run.record((
      kind: ReactionOutcome.hit,
      elapsed: const Duration(milliseconds: 240),
    ));
    run.record((
      kind: ReactionOutcome.hit,
      elapsed: const Duration(milliseconds: 400),
    ));
    run.record((kind: ReactionOutcome.early, elapsed: null));
    while (!run.complete) {
      run.record((kind: ReactionOutcome.missed, elapsed: null));
    }
    expect(run.points, 25);
    expect(run.hits, 2);
    expect(run.early, 1);
    expect(run.missed, 5);
    expect(run.median, const Duration(milliseconds: 320));
    expect(
      () => run.record((kind: ReactionOutcome.early, elapsed: null)),
      throwsStateError,
    );
  });

  test('the untimed tutorial can wait indefinitely after the cue', () {
    var now = Duration.zero;
    final trial = ReactionTrial(
      wait: const Duration(seconds: 1),
      window: null,
      now: () => now,
    );
    now += const Duration(seconds: 1);
    expect(trial.prepareSignal(), isTrue);
    expect(trial.presentSignal(), isTrue);
    now += const Duration(seconds: 12);
    expect(trial.responseRemaining, isNull);
    expect(trial.expire(), isNull);
    expect(trial.press(), (
      kind: ReactionOutcome.hit,
      elapsed: const Duration(seconds: 12),
    ));
  });
}

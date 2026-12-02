import 'package:cognivia/games/attention/attention_switch_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks strictly switch tasks and balance response side and conflict',
    () {
      for (final tier in AttentionSwitchTier.values) {
        final firstTasks = <AttentionTask>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = AttentionSwitchDeck(seed: seed, tier: tier);
          final duplicate = AttentionSwitchDeck(seed: seed, tier: tier);
          expect(deck.trials.length, tier.rounds);
          firstTasks.add(deck.trials.first.task);
          AttentionTask? previous;
          final counts = <(AttentionTask, AttentionSide), int>{};
          final conflicts = <AttentionTask, int>{};
          for (final (index, trial) in deck.trials.indexed) {
            expect(trial.task, isNot(previous));
            previous = trial.task;
            final other = duplicate.trials[index];
            expect(
              (
                trial.task,
                trial.arrow,
                trial.leftDots,
                trial.rightDots,
                trial.responseMs,
              ),
              (
                other.task,
                other.arrow,
                other.leftDots,
                other.rightDots,
                other.responseMs,
              ),
            );
            expect(trial.leftDots, inInclusiveRange(2, tier.maxDots));
            expect(trial.rightDots, inInclusiveRange(2, tier.maxDots));
            final delta = trial.leftDots - trial.rightDots;
            expect(delta.abs(), inInclusiveRange(tier.minGap, tier.maxGap));
            final dots = delta > 0 ? AttentionSide.left : AttentionSide.right;
            final answer = switch (trial.task) {
              AttentionTask.arrow => trial.arrow,
              AttentionTask.dots => dots,
            };
            expect(trial.answer, answer);
            expect(trial.responseMs, tier.responseMs);
            counts.update(
              (trial.task, answer),
              (value) => value + 1,
              ifAbsent: () => 1,
            );
            if (trial.arrow != dots) {
              conflicts.update(
                trial.task,
                (value) => value + 1,
                ifAbsent: () => 1,
              );
            }
          }
          expect(counts.length, 4);
          expect(counts.values, everyElement(tier.rounds ~/ 4));
          expect(conflicts.length, 2);
          expect(conflicts.values, everyElement(tier.rounds ~/ 4));
        }
        expect(firstTasks, AttentionTask.values.toSet());
      }
    },
  );

  test(
    'switch cue changes the answer and the exact cutoff closes the timed round',
    () {
      final run = AttentionSwitchRun(
        AttentionSwitchDeck.practice(),
        AttentionSwitchMode.timed,
      );
      const show = AttentionSwitchRun.showAction;
      const timeout = AttentionSwitchRun.timeoutAction;
      const next = AttentionSwitchRun.advanceAction;
      expect(run.applyAt('L', 100), isFalse);
      expect(run.applyAt(show, 100), isTrue);
      expect(run.applyAt(timeout, 4899), isFalse);
      expect(run.applyAt('L', 4899), isTrue);
      expect(run.correct, isTrue);
      expect(run.applyAt(next, 4900), isTrue);
      expect(run.cue.task, AttentionTask.dots);
      expect(run.applyAt(show, 5000), isTrue);
      run.activeMs = 6550;
      expect(run.remainingMs, 3250);
      expect(run.applyAt('R', 9800), isFalse);
      expect(run.applyAt(timeout, 9800), isTrue);
      expect(run.complete, isTrue);
      expect(run.chosen, isNull);
      expect(run.timedOut, isTrue);
      expect(
        (
          run.arrowHits,
          run.dotHits,
          run.conflictHits,
          run.timeouts,
          run.points,
        ),
        (1, 0, 1, 1, 50),
      );
    },
  );
}

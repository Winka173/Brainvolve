import 'package:cognivia/games/multitasking/dual_task_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'seeded schedules balance target and parity outcomes in both channels',
    () {
      for (final tier in DualTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final run = DualRun(seed: seed, tier: tier, timed: true);
          final copy = DualRun(seed: seed, tier: tier, timed: true);
          var leftYes = 0;
          var rightOdd = 0;
          for (final (index, trial) in run.trials.indexed) {
            expect(trial, copy.trials[index]);
            expect(trial.target, inInclusiveRange(0, 8));
            expect(trial.signal, inInclusiveRange(0, 8));
            expect(trial.number, inInclusiveRange(10, 99));
            leftYes += trial.target == trial.signal ? 1 : 0;
            rightOdd += trial.number.isOdd ? 1 : 0;
            expect(trial.leadMs, lessThan(tier.windowMs - 1500));
            expect(
              trial.lead,
              index.isEven
                  ? run.trials.first.lead
                  : run.trials.first.lead.other,
            );
          }
          expect(leftYes, tier.rounds ~/ 2);
          expect(rightOdd, tier.rounds ~/ 2);
        }
      }
    },
  );

  test(
    'channels overlap with separate deadlines and guard early and repeat input',
    () {
      final plan = DualRun(
        seed: 5,
        tier: DualTier.starter,
        timed: true,
      ).trials.first;
      final trial = DualTrial(plan, DualTier.starter, timed: true);
      final leading = plan.lead;
      final trailing = leading.other;
      trial.present(leading, 12);
      expect(trial.respond(trailing, 1, 100), isFalse);
      trial.present(trailing, 1000);
      final firstDeadline = 12 + DualTier.starter.windowMs;
      trial.expire(firstDeadline);
      expect(trial.attempt(leading)?.choice, isNull);
      expect(trial.attempt(trailing), isNull);
      expect(trial.respond(leading, 0, firstDeadline), isFalse);
      expect(trial.respond(trailing, 1, firstDeadline + 100), isTrue);
      expect(trial.respond(trailing, 0, firstDeadline + 120), isFalse);
      expect(trial.result == null, isFalse);
      expect(trial.attempt(trailing)?.latencyMs, firstDeadline + 100 - 1000);
    },
  );

  test(
    'pause disqualifies unfinished timing and each channel is graded independently',
    () {
      final run = DualRun(seed: 5, tier: DualTier.starter, timed: true);
      final plan = run.trials.first;
      final trial = DualTrial(plan, run.tier, timed: true);
      for (final channel in DualChannel.values) {
        trial.present(channel, 0);
      }
      trial.interrupt();
      trial.respond(
        DualChannel.spatial,
        plan.target == plan.signal ? 1 : 0,
        123,
      );
      trial.respond(DualChannel.number, plan.number.isOdd ? 0 : 1, 200);
      expect(trial.attempt(DualChannel.spatial)?.latencyMs, isNull);
      expect(run.record(trial.result!), (spatial: true, number: false));
      expect(run.stats(DualChannel.spatial).correct, 1);
      expect(run.stats(DualChannel.number).correct, 0);
      expect(run.points, 6);
      expect(
        () => run.record((
          spatial: const DualAttempt(2),
          number: const DualAttempt(0),
        )),
        throwsFormatException,
      );
      expect(run.answered, 1);
    },
  );
}

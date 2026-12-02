import 'package:cognivia/games/attention/signal_watch_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks bound the frequency, spacing, duration and decoys', () {
    for (final tier in SignalWatchTier.values) {
      final schedules = <String>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = SignalWatchDeck(seed: seed, tier: tier);
        final copy = SignalWatchDeck(seed: seed, tier: tier);
        expect(deck.streams, copy.streams);
        expect(deck.streams.length, tier.blocks);
        for (final stream in deck.streams) {
          final positions = <int>[];
          final decoys = <SignalMark>{};
          expect(stream.length, tier.length);
          for (final (index, cue) in stream.indexed) {
            final isTarget = cue.mark == SignalMark.doubleBeacon;
            final duration = isTarget ? tier.signalMs : tier.normalMs;
            expect(
              cue.durationMs,
              inInclusiveRange(duration - 200, duration + 200),
            );
            if (isTarget) {
              expect(index, inInclusiveRange(1, stream.length - 2));
              if (positions.isNotEmpty) {
                expect(index - positions.last, greaterThanOrEqualTo(3));
              }
              positions.add(index);
            } else {
              decoys.add(cue.mark);
            }
          }
          expect(positions.length, tier.signals);
          expect(decoys, SignalMark.values.skip(1).take(tier.variants).toSet());
          schedules.add(positions.join('-'));
        }
      }
      expect(schedules.length, greaterThan(30));
    }
  });

  test('one mark per cue, separate error types and F1 scoring', () {
    final run = SignalWatchRun(
      SignalWatchDeck.practice(),
      SignalWatchMode.stepped,
    );
    const mark = SignalWatchRun.markAction;
    const show = SignalWatchRun.showAction;
    const end = SignalWatchRun.endCueAction;
    expect(run.apply(mark), isFalse);
    expect(run.apply(show), isTrue);
    expect(run.apply(show), isFalse);
    expect(run.apply(mark), isTrue);
    expect(run.apply(mark), isFalse);
    expect(run.apply(end), isTrue);
    expect(run.apply(mark), isTrue);
    expect(run.apply(end), isTrue);
    expect(run.apply(end), isTrue);
    expect(run.apply(end), isTrue);
    expect(run.complete, isTrue);
    expect(run.apply(end), isFalse);
    expect(run.correct, isFalse);
    expect(run.outcomes, [
      SignalOutcome.interference,
      SignalOutcome.detected,
      SignalOutcome.ignored,
      SignalOutcome.ignored,
    ]);
    expect((run.detections, run.misses, run.falseAlarms), (1, 0, 1));
    expect(run.points, 67);
  });

  test('timed marks and transitions meet the exact cue deadline', () {
    final run = SignalWatchRun(
      SignalWatchDeck.practice(),
      SignalWatchMode.timed,
    );
    const show = SignalWatchRun.showAction;
    const mark = SignalWatchRun.markAction;
    const end = SignalWatchRun.endCueAction;
    expect(run.applyAt(show, 100), isTrue);
    expect(run.applyAt(end, 1999), isFalse);
    expect(run.applyAt(end, 2000), isTrue);
    expect(run.cue.mark, SignalMark.doubleBeacon);
    expect(run.applyAt(mark, 4400), isFalse);
    expect(run.applyAt(mark, 4399), isTrue);
    expect(run.remainingMs, 1);
    expect(run.applyAt(end, 4400), isTrue);
    expect(run.detections, 1);
    expect(run.outcomes, [SignalOutcome.ignored, SignalOutcome.detected]);
  });
}

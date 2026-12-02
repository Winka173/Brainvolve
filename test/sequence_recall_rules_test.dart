import 'package:cognivia/games/memory/sequence_recall_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('practice shows its repeated cue exactly once at each position', () {
    final run = SequenceRun(const SequenceDeck.practice());
    expect(run.round, 0);
    for (final (index, value) in [2, 4, 2].indexed) {
      expect(run.phase, SequencePhase.observe);
      expect(run.cueIndex, index);
      expect(run.currentCue, value);
      expect(run.apply(SequenceRun.nextCue), isTrue);
    }
    expect(run.phase, SequencePhase.recall);
    expect(run.apply(SequenceRun.nextCue), isFalse);
    for (final invalid in [0, SequenceDeck.maxSeed + 1]) {
      expect(
        () => SequenceDeck(seed: invalid, tier: SequenceTier.starter),
        throwsArgumentError,
      );
    }
  });

  test(
    '3,000 deterministic decks stay within the alphabet and vary by round',
    () {
      for (final tier in SequenceTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final first = SequenceDeck(seed: seed, tier: tier);
          final replay = SequenceDeck(seed: seed, tier: tier);
          expect(first.sequences, replay.sequences);
          expect(first.sequences, hasLength(tier.rounds));
          for (final (index, cues) in first.sequences.indexed) {
            expect(cues, hasLength(tier.lengthAt(index)));
            expect(
              cues.every((cue) => cue >= 1 && cue <= tier.alphabet),
              isTrue,
            );
            expect(cues.toSet().length, greaterThan(1));
            if (index > 0) expect(cues, isNot(first.sequences[index - 1]));
          }
        }
      }
    },
  );

  test('the same symbols in a different order do not receive full credit', () {
    final run = SequenceRun(SequenceDeck(seed: 23, tier: SequenceTier.starter));
    expect(run.apply('1'), isFalse);
    final sequence = run.sequence;
    for (final _ in sequence) {
      expect(run.apply(SequenceRun.nextCue), isTrue);
    }
    expect(run.phase, SequencePhase.recall);
    expect(run.apply(SequenceRun.submit), isFalse);
    final rotated = [...sequence.skip(1), sequence.first];
    for (final cue in rotated) {
      expect(run.apply('$cue'), isTrue);
    }
    expect(run.apply('1'), isFalse);
    expect(run.apply(SequenceRun.undo), isTrue);
    expect(run.apply('${rotated.last}'), isTrue);
    expect(run.apply(SequenceRun.submit), isTrue);
    expect(run.phase, SequencePhase.review);
    final matching = [
      for (final (i, cue) in sequence.indexed)
        if (rotated[i] == cue) cue,
    ].length;
    expect(run.lastCorrect, matching);
    expect(run.lastCorrect, lessThan(sequence.length));
  });

  test('perfect ordered recall scores 100 and completes once', () {
    final run = SequenceRun(
      SequenceDeck(seed: 42, tier: SequenceTier.advanced),
    );
    while (run.phase != SequencePhase.complete) {
      for (final _ in run.sequence) {
        expect(run.apply(SequenceRun.nextCue), isTrue);
      }
      for (final cue in run.sequence) {
        expect(run.apply('$cue'), isTrue);
      }
      expect(run.apply(SequenceRun.submit), isTrue);
      if (run.phase == SequencePhase.review) {
        expect(run.apply(SequenceRun.nextRound), isTrue);
      }
    }
    expect(run.points, 100);
    expect(run.perfectRounds, SequenceTier.advanced.rounds);
    expect(run.apply(SequenceRun.submit), isFalse);
  });
}

import 'package:cognivia/games/patterns/rhythm_pattern_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const slot = RhythmTapJudge.slotMs, tol = RhythmTapJudge.toleranceMs;
  // Hits on slots 0, 2 and 3 of a four-slot measure.
  const measure = 0x1 | 0x4 | 0x8;

  test('exact and tolerated taps match; outside the tolerance they miss', () {
    expect(RhythmTapJudge.matches(measure, 4, [0, 2 * slot, 3 * slot]), isTrue);
    expect(
      RhythmTapJudge.matches(measure, 4, [tol, 2 * slot - tol, 3 * slot + tol]),
      isTrue,
    );
    expect(
      RhythmTapJudge.matches(measure, 4, [0, 2 * slot + tol + 1, 3 * slot]),
      isFalse,
    );
    expect(RhythmTapJudge.matches(measure, 4, [0, 2 * slot]), isFalse);
    expect(
      RhythmTapJudge.matches(measure, 4, [0, slot, 2 * slot, 3 * slot]),
      isFalse,
    );
    expect(tol * 2, lessThan(slot), reason: 'neighbouring slots never overlap');
  });

  test('taps align to the first expected hit', () {
    // A measure starting with a rest: hits on slots 1 and 3.
    const late = 0x2 | 0x8;
    final raw = [5000, 5000 + 2 * slot];
    final aligned = RhythmTapJudge.align(late, 4, raw);
    expect(aligned, [slot, 3 * slot]);
    expect(RhythmTapJudge.matches(late, 4, aligned), isTrue);
    expect(RhythmTapJudge.align(late, 4, const []), isEmpty);
  });

  test('tapped answers score like choices and are tallied apart', () {
    final deck = RhythmPatternDeck(seed: 61, tier: RhythmPatternTier.standard);
    final run = RhythmPatternRun(deck);
    expect(run.apply(RhythmPatternRun.tapMatchAction), isTrue);
    expect(run.correct, isTrue);
    expect(run.canApply(RhythmPatternRun.tapMissAction), isFalse);
    expect(run.apply(RhythmPatternRun.advanceAction), isTrue);
    expect(run.apply(RhythmPatternRun.tapMissAction), isTrue);
    expect(run.correct, isFalse);
    expect(run.apply(RhythmPatternRun.advanceAction), isTrue);
    expect(
      run.apply(RhythmPatternRun.answerAction(run.puzzle.answerIndex)),
      isTrue,
    );
    expect((run.tapped, run.tapCorrect, run.totalCorrect), (2, 1, 2));
  });

  test('every generated answer can be tapped exactly', () {
    for (final tier in RhythmPatternTier.values) {
      for (var seed = 1; seed <= 300; seed++) {
        for (final p in RhythmPatternDeck(seed: seed, tier: tier).puzzles) {
          final taps = [
            for (var s = 0; s < p.slots; s++)
              if (hit(p.answer, s)) 1000 + s * slot,
          ];
          final aligned = RhythmTapJudge.align(p.answer, p.slots, taps);
          expect(
            RhythmTapJudge.matches(p.answer, p.slots, aligned),
            taps.isNotEmpty,
          );
        }
      }
    }
  });
}

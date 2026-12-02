import 'package:cognivia/games/memory/color_recall_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks bind distinguishable symbols to a shuffled response pad',
    () {
      for (final tier in ColorRecallTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = ColorRecallDeck(seed: seed, tier: tier);
          final again = ColorRecallDeck(seed: seed, tier: tier);
          expect(deck.rounds, hasLength(tier.rounds));
          expect(deck.cueDuration.inMilliseconds, tier.cueMs);
          expect(deck.gapDuration.inMilliseconds, tier.gapMs);
          for (final (index, round) in deck.rounds.indexed) {
            expect(round.pad.toSet().length, tier.palette);
            expect(round.pad.toSet().containsAll(round.cues), isTrue);
            expect(round.cues.toSet().length, greaterThan(1));
            expect(
              round.cues.length,
              inInclusiveRange(tier.shortest, tier.longest),
            );
            expect(round.pad, again.rounds[index].pad);
            expect(round.cues, again.rounds[index].cues);
          }
        }
      }
    },
  );

  test(
    'repeated symbols require repeated picks and each wrong position costs one hit',
    () {
      final run = ColorRecallRun(const ColorRecallDeck.practice());
      final expected = run.puzzle.cues;
      expect(expected.first, expected.last);
      expect(run.apply('0'), isFalse);
      for (final cue in expected) {
        expect(run.currentCue, cue);
        expect(run.apply(ColorRecallRun.nextCue), isTrue);
      }
      expect(run.phase, ColorRecallPhase.recall);
      expect(run.apply(ColorRecallRun.nextCue), isFalse);
      expect(run.apply(ColorRecallRun.submitAction), isFalse);
      final first = run.puzzle.pad.indexOf(expected.first).toString();
      expect(run.apply(first), isTrue);
      expect(run.apply(first), isTrue);
      expect(run.apply(ColorRecallRun.undoAction), isTrue);
      expect(run.apply(first), isTrue);
      expect(run.apply(first), isTrue);
      expect(run.apply(first), isFalse);
      expect(run.apply(ColorRecallRun.submitAction), isTrue);
      expect(run.roundHits, 2);
      expect(run.points, 67);
      expect(run.correct, isFalse);
      expect(run.complete, isTrue);
    },
  );

  test(
    'each exact pad reconstruction scores across all independently paced rounds',
    () {
      expect(
        () => ColorRecallDeck(seed: 0, tier: ColorRecallTier.starter),
        throwsRangeError,
      );
      final run = ColorRecallRun(
        ColorRecallDeck(seed: 19, tier: ColorRecallTier.advanced),
      );
      for (var index = 0; index < run.roundCount; index++) {
        for (var cue = 0; cue < run.puzzle.cues.length; cue++) {
          expect(run.apply(ColorRecallRun.nextCue), isTrue);
        }
        expect(run.apply('7'), isFalse);
        for (final token in run.puzzle.cues) {
          final slot = run.puzzle.pad.indexOf(token);
          expect(run.apply('$slot'), isTrue);
        }
        expect(run.apply(ColorRecallRun.submitAction), isTrue);
        expect(run.correct, isTrue);
        if (!run.complete) {
          expect(run.apply(ColorRecallRun.advanceAction), isTrue);
        }
      }
      expect(run.points, 100);
      expect(run.hits, run.opportunities);
    },
  );
}

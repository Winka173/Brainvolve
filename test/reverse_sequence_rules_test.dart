import 'package:cognivia/games/framework/cue_recall_run.dart';
import 'package:cognivia/games/memory/reverse_sequence_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks have exact bounded reversals and no palindrome shortcut',
    () {
      for (final tier in ReverseSequenceTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = ReverseSequenceDeck(seed: seed, tier: tier);
          final regenerated = ReverseSequenceDeck(seed: seed, tier: tier);
          expect(deck.rounds, hasLength(tier.rounds));
          expect(deck.exposureMs, tier.exposureMs);
          for (final (index, puzzle) in deck.rounds.indexed) {
            expect(puzzle.cues, regenerated.rounds[index].cues);
            expect(
              puzzle.cues.length,
              inInclusiveRange(tier.shortest, tier.longest),
            );
            expect(puzzle.pad.length, tier.pad);
            expect(puzzle.pad.toSet().containsAll(puzzle.cues), isTrue);
            expect(puzzle.cues.first, isNot(puzzle.cues.last));
          }
        }
      }
    },
  );

  test(
    'forward and reverse choices grade differently even when cues repeat',
    () {
      const deck = ReverseSequenceDeck.practice();
      final forward = ReverseSequenceRun(deck);
      final reversed = ReverseSequenceRun(deck);
      for (final run in [forward, reversed]) {
        for (var cue = 0; cue < run.puzzle.cues.length; cue++) {
          expect(run.apply(CueRecallRun.nextCue), isTrue);
        }
      }
      for (final cue in forward.puzzle.cues) {
        expect(forward.apply('${forward.puzzle.pad.indexOf(cue)}'), isTrue);
      }
      for (final cue in reversed.puzzle.cues.reversed) {
        expect(reversed.apply('${reversed.puzzle.pad.indexOf(cue)}'), isTrue);
      }
      expect(forward.apply(CueRecallRun.submitAction), isTrue);
      expect(reversed.apply(CueRecallRun.submitAction), isTrue);
      expect(forward.points, lessThan(100));
      expect(reversed.points, 100);
      expect(reversed.expectedOrder, deck.rounds.single.cues.reversed);
    },
  );
}

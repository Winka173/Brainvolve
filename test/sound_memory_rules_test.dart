import 'package:cognivia/games/framework/cue_recall_run.dart';
import 'package:cognivia/games/memory/sound_memory_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 seeded decks grade the same pitches in both presentations', () {
    for (final tier in SoundMemoryTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final visual = SoundMemoryDeck(
          seed: seed,
          tier: tier,
          mode: SoundMemoryMode.visual,
        );
        final audible = SoundMemoryDeck(
          seed: seed,
          tier: tier,
          mode: SoundMemoryMode.audio,
        );
        expect(visual.rounds, hasLength(tier.rounds));
        expect(audible.cueInterval.inMilliseconds, tier.intervalMs);
        for (final (index, round) in audible.rounds.indexed) {
          expect(round.pad, visual.rounds[index].pad);
          expect(round.cues, visual.rounds[index].cues);
          expect(round.pad.toSet().length, tier.pitchCount);
          expect(round.cues.toSet().length, greaterThan(1));
          expect(round.pad.toSet().containsAll(round.cues), isTrue);
          expect(
            round.cues.length,
            inInclusiveRange(tier.shortest, tier.longest),
          );
          for (final (cue, pitch) in round.cues.indexed) {
            final timbre = audible.timbreAt(index, cue);
            if (tier.skillTimbre != null) {
              expect(timbre, tier.skillTimbre);
            }
            expect(
              soundMemoryClip(timbre, pitch),
              'memory_${timbre.name}_${pitch.index + 1}',
            );
          }
        }
      }
    }
  });

  test(
    'successive equal pitches remain separate and misplaced pitches cost accuracy',
    () {
      final run = SoundMemoryRun(
        const SoundMemoryDeck.practice(SoundMemoryMode.audio),
      );
      final pad = run.puzzle.pad;
      final cues = run.puzzle.cues;
      expect(cues.first, cues.last);
      expect(run.apply('0'), isFalse);
      for (final tone in cues) {
        expect(run.currentCue, tone);
        expect(run.apply(CueRecallRun.nextCue), isTrue);
      }
      expect(run.phase, CueRecallPhase.recall);
      expect(run.apply(CueRecallRun.submitAction), isFalse);
      final first = pad.indexOf(cues.first).toString();
      for (var index = 0; index < 3; index++) {
        expect(run.apply(first), isTrue);
      }
      expect(run.apply(CueRecallRun.submitAction), isTrue);
      expect(run.roundHits, 2);
      expect(run.points, 67);
    },
  );
}

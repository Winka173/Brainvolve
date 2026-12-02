import 'package:cognivia/games/attention/selective_attention_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 schedules meet exact target quotas with bounded runs and jitter',
    () {
      const quotas = [6, 7, 8];
      for (final (tierIndex, tier) in SelectiveAttentionTier.values.indexed) {
        final sequences = <String>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = SelectiveAttentionDeck(seed: seed, tier: tier);
          final copy = SelectiveAttentionDeck(seed: seed, tier: tier);
          expect(deck.stimuli, copy.stimuli);
          expect(deck.target, copy.target);
          expect(deck.stimuli.length, 12 + 4 * tierIndex);
          final signal = StringBuffer();
          final distractorTypes = <(bool, bool)>{};
          var hits = 0;
          for (final (tile: tile, durationMs: duration) in deck.stimuli) {
            final sameShape = tile.shape == deck.target.shape;
            final sameTexture = tile.texture == deck.target.texture;
            if (sameShape && sameTexture) {
              hits++;
              signal.write('1');
            } else {
              distractorTypes.add((sameShape, sameTexture));
              signal.write('0');
            }
            expect(tile.shape.index, lessThan(tier.shapes));
            expect(tile.texture.index, lessThan(tier.textures));
            expect(
              duration,
              inInclusiveRange(tier.windowMs - 280, tier.windowMs + 280),
            );
          }
          expect(hits, quotas[tierIndex]);
          expect(deck.targetCount, hits);
          expect(distractorTypes, {
            (true, false),
            (false, true),
            (false, false),
          });
          expect(signal.toString(), isNot(matches(RegExp('0000|1111'))));
          sequences.add(signal.toString());
        }
        expect(sequences.length, greaterThan(300));
      }
    },
  );

  test('balanced accuracy separates the four response outcomes', () {
    final run = SelectiveAttentionRun(
      SelectiveAttentionDeck.practice(),
      SelectiveAttentionMode.untimed,
    );
    const show = SelectiveAttentionRun.showAction;
    const respond = SelectiveAttentionRun.respondAction;
    const pass = SelectiveAttentionRun.passAction;
    const advance = SelectiveAttentionRun.advanceAction;
    const choices = [respond, respond, pass, pass];
    const correct = [true, false, true, false];
    for (final (index, action) in choices.indexed) {
      expect(run.apply(action), isFalse);
      expect(run.apply(show), isTrue);
      expect(run.apply(show), isFalse);
      expect(run.apply('irrelevant'), isFalse);
      expect(run.apply(action), isTrue);
      expect(run.correct, correct[index]);
      expect(run.apply(action), isFalse);
      expect(run.apply(advance), index != choices.length - 1);
    }
    expect(run.complete, isTrue);
    expect((run.hits, run.withheld, run.falseAlarms), (1, 1, 1));
    expect(run.points, 50);
  });

  test('a timed cue cannot be skipped early or answered at the deadline', () {
    final run = SelectiveAttentionRun(
      SelectiveAttentionDeck.practice(),
      SelectiveAttentionMode.timed,
    );
    expect(run.applyAt(SelectiveAttentionRun.showAction, 1000), isTrue);
    expect(run.applyAt(SelectiveAttentionRun.passAction, 5599), isFalse);
    expect(run.applyAt(SelectiveAttentionRun.respondAction, 5600), isFalse);
    expect(run.applyAt(SelectiveAttentionRun.passAction, 980), isFalse);
    run.activeMs = 2300;
    expect(run.remainingMs, 3300);
    expect(run.applyAt(SelectiveAttentionRun.passAction, 5600), isTrue);
    expect(run.valid, isTrue);
    expect(run.pressed, isFalse);
    expect(run.correct, isFalse);
    expect(run.hits, 0);
  });
}

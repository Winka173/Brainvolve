import 'package:cognivia/games/multitasking/split_attention_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent answer: compares each zone's token with its own target only.
int expected(SplitItem item) {
  final l = item.left == item.leftTarget, r = item.right == item.rightTarget;
  if (l && r) return 3;
  if (l) return 0;
  if (r) return 1;
  return 2;
}

void main() {
  test('3,000 seeded decks have balanced, verified zone answers', () {
    for (final tier in SplitAttentionTier.values) {
      final options = tier.both ? 4 : 3;
      var lures = 0, misses = 0;
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = SplitAttentionDeck(seed: seed * 181, tier: tier);
        final repeat = SplitAttentionDeck(seed: seed * 181, tier: tier);
        expect(deck.blocks, hasLength(tier.blocks));
        for (final (b, block) in deck.blocks.indexed) {
          expect(block, hasLength(tier.items));
          final counts = List.filled(options, 0);
          for (final (i, item) in block.indexed) {
            final again = repeat.blocks[b][i];
            expect((item.left, item.right), (again.left, again.right));
            expect(item.leftTarget, block.first.leftTarget);
            expect(item.rightTarget, block.first.rightTarget);
            expect(item.leftTarget == item.rightTarget, isFalse);
            expect(item.optionCount, options);
            expect(item.answerIndex, expected(item));
            counts[item.answerIndex]++;
            if (item.left != item.leftTarget) {
              misses++;
              if (item.left == item.rightTarget) lures++;
            }
          }
          // Answers are spread evenly across the options.
          expect(
            counts.reduce((a, b) => a > b ? a : b) -
                counts.reduce((a, b) => a < b ? a : b),
            lessThanOrEqualTo(1),
          );
        }
      }
      // About a third of left-zone misses show the right zone's target.
      expect(lures / misses, inInclusiveRange(0.25, 0.42));
    }
  });

  test('timed runs score answers and timeouts separately', () {
    final deck = SplitAttentionDeck(
      seed: 61,
      tier: SplitAttentionTier.advanced,
    );
    final run = SplitAttentionRun(deck, TimedChoiceMode.timed);
    expect(run.apply(SplitAttentionRun.showAction), isTrue);
    var answered = 0;
    while (!run.complete) {
      if (run.reviewing) {
        expect(run.apply(SplitAttentionRun.advanceAction), isTrue);
        expect(run.apply(SplitAttentionRun.showAction), isTrue);
        continue;
      }
      final item = run.problem;
      final choice = answered == 0 ? (expected(item) + 1) % 4 : expected(item);
      if (answered == 1) {
        expect(run.apply(SplitAttentionRun.expireAction), isTrue);
      } else {
        expect(run.apply(SplitAttentionRun.answerAction(choice)), isTrue);
      }
      answered++;
    }
    expect(run.wrong, 1);
    expect(run.timeouts, 1);
    expect(run.correctCount, run.questionCount - 2);
  });
}

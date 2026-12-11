import 'package:cognivia/games/speed/color_rush_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 seeded decks are balanced with no run longer than two', () {
    for (final tier in ColorRushTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = ColorRushDeck(seed: seed * 977, tier: tier);
        final repeat = ColorRushDeck(seed: seed * 977, tier: tier);
        expect(deck.blocks, hasLength(tier.blocks));
        for (final (index, block) in deck.blocks.indexed) {
          expect(
            block.map((item) => '${item.category}${item.tilt}'),
            repeat.blocks[index].map((item) => '${item.category}${item.tilt}'),
          );
          expect(block, hasLength(tier.items));
          final counts = <RushCategory, int>{};
          RushCategory? last;
          var run = 0;
          for (final item in block) {
            expect(item.optionCount, tier.categories);
            expect(item.answerIndex, lessThan(tier.categories));
            expect(item.windowMs, tier.windowMs);
            expect(item.tilt, inInclusiveRange(-15, 15));
            counts[item.category] = (counts[item.category] ?? 0) + 1;
            run = item.category == last ? run + 1 : 1;
            last = item.category;
            expect(run, lessThanOrEqualTo(ColorRushDeck.maxRun));
          }
          expect(counts, hasLength(tier.categories));
          final sizes = counts.values.toList()..sort();
          expect(sizes.last - sizes.first, lessThanOrEqualTo(1));
        }
      }
    }
  });

  test('timed play enforces each window and measures responses', () {
    final deck = ColorRushDeck(seed: 61, tier: ColorRushTier.standard);
    final run = ColorRushRun(deck, TimedChoiceMode.timed);
    final window = ColorRushTier.standard.windowMs;
    expect(run.applyAt(ColorRushRun.answerAction(0), 10), isFalse);
    expect(run.applyAt(ColorRushRun.showAction, 100), isTrue);
    final first = run.problem.answerIndex;
    expect(run.applyAt(ColorRushRun.expireAction, 100 + window - 1), isFalse);
    expect(
      run.applyAt(ColorRushRun.answerAction(first), 100 + window),
      isFalse,
    );
    expect(run.applyAt(ColorRushRun.answerAction(first), 640), isTrue);
    expect(run.responses.single.responseMs, 540);
    expect(run.applyAt(ColorRushRun.answerAction(0), 600), isFalse);
    final second = run.problem;
    expect(run.applyAt(ColorRushRun.expireAction, 640 + window), isTrue);
    expect(run.responses.last, (
      answer: null,
      expected: second.answerIndex,
      responseMs: null,
    ));
    var at = 640 + window;
    while (!run.reviewing) {
      at += 300;
      final wrong = (run.problem.answerIndex + 1) % run.problem.optionCount;
      expect(run.applyAt(ColorRushRun.answerAction(wrong), at), isTrue);
    }
    expect(run.correctCount, 1);
    expect(run.timeouts, 1);
    expect(run.wrong, ColorRushTier.standard.items - 2);
    expect(run.medianMs, 540);
    expect(run.canApply(ColorRushRun.advanceAction), isTrue);
  });

  test('self-paced play never expires and medians use correct answers', () {
    final run = ColorRushRun(ColorRushDeck.practice(), TimedChoiceMode.untimed);
    expect(run.applyAt(ColorRushRun.showAction, 0), isTrue);
    expect(run.canApply(ColorRushRun.expireAction), isFalse);
    for (final (index, at) in [(0, 900), (1, 1500), (1, 2600), (0, 3000)]) {
      expect(run.applyAt(ColorRushRun.answerAction(index), at), isTrue);
    }
    expect(run.complete, isTrue);
    expect(run.points, 100);
    expect(run.medianMs, 750);
  });
}

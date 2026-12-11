import 'package:cognivia/games/multitasking/dual_arithmetic_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 seeded decks track two totals with one right choice', () {
    for (final tier in DualArithmeticTier.values) {
      var lures = 0, items = 0;
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = DualArithmeticDeck(seed: seed * 163, tier: tier);
        final repeat = DualArithmeticDeck(seed: seed * 163, tier: tier);
        expect(deck.blocks, hasLength(tier.blocks));
        for (final (b, block) in deck.blocks.indexed) {
          expect(block, hasLength(tier.items));
          // Independent running totals from the announced starts.
          final totals = [block.first.starts.$1, block.first.starts.$2];
          final turns = [0, 0];
          for (final (i, item) in block.indexed) {
            expect(item.change, repeat.blocks[b][i].change);
            expect(item.starts, block.first.starts);
            if (!tier.interleave) expect(item.stream, i % 2);
            expect(item.change, isNot(0));
            expect(item.before, totals[item.stream]);
            totals[item.stream] += item.change;
            turns[item.stream]++;
            expect(totals[item.stream], inInclusiveRange(1, 40));
            expect(item.choices, hasLength(tier.options));
            expect(item.choices.toSet(), hasLength(tier.options));
            expect(
              item.choices.where((c) => c == totals[item.stream]),
              hasLength(1),
            );
            expect(item.answerIndex, item.choices.indexOf(totals[item.stream]));
            expect(item.choices.every((c) => c >= 0), isTrue);
            items++;
            if (item.choices.contains(totals[1 - item.stream])) lures++;
          }
          expect((turns[0] - turns[1]).abs(), lessThanOrEqualTo(1));
        }
      }
      // The other stream's total is usually offered as a lure.
      expect(lures / items, greaterThan(0.6));
    }
  });

  test('timed runs record answers and timeouts separately', () {
    final deck = DualArithmeticDeck(
      seed: 61,
      tier: DualArithmeticTier.advanced,
    );
    final run = DualArithmeticRun(deck, TimedChoiceMode.timed);
    expect(run.apply(DualArithmeticRun.showAction), isTrue);
    var answered = 0;
    while (!run.complete) {
      if (run.reviewing) {
        expect(run.apply(DualArithmeticRun.advanceAction), isTrue);
        expect(run.apply(DualArithmeticRun.showAction), isTrue);
        continue;
      }
      final item = run.problem;
      if (answered == 1) {
        expect(run.apply(DualArithmeticRun.expireAction), isTrue);
      } else {
        final choice = answered == 0
            ? (item.answerIndex + 1) % item.optionCount
            : item.answerIndex;
        expect(run.apply(DualArithmeticRun.answerAction(choice)), isTrue);
      }
      answered++;
    }
    expect(run.wrong, 1);
    expect(run.timeouts, 1);
    expect(run.correctCount, run.questionCount - 2);
  });
}

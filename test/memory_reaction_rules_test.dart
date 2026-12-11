import 'package:cognivia/games/multitasking/memory_reaction_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 seeded decks ask recall about remembered symbols', () {
    for (final tier in MemoryReactionTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = MemoryReactionDeck(seed: seed * 151, tier: tier);
        final repeat = MemoryReactionDeck(seed: seed * 151, tier: tier);
        expect(deck.blocks, hasLength(tier.blocks));
        for (final (b, block) in deck.blocks.indexed) {
          expect(block, hasLength(tier.groups * (tier.reactions + 1)));
          // Independent memory: symbols seen since the last question.
          final seen = <RushCategory>[];
          final arrows = [0, 0];
          for (final (i, item) in block.indexed) {
            expect(item.answerIndex, repeat.blocks[b][i].answerIndex);
            if (!item.recall) {
              seen.add(item.symbol!);
              arrows[item.arrow!]++;
              expect(item.optionCount, 2);
              expect(item.answerIndex, item.arrow);
              continue;
            }
            expect(seen, hasLength(tier.reactions));
            expect(seen.toSet(), hasLength(seen.length));
            expect(item.lag, inInclusiveRange(tier.minLag, tier.reactions));
            expect(item.target, seen[seen.length - item.lag!]);
            expect(item.optionCount, 4);
            expect(item.answerIndex, item.target!.index);
            seen.clear();
          }
          expect((arrows[0] - arrows[1]).abs(), lessThanOrEqualTo(1));
        }
      }
    }
  });

  test('recall and reaction are tallied independently', () {
    final deck = MemoryReactionDeck(
      seed: 61,
      tier: MemoryReactionTier.advanced,
    );
    final run = MemoryReactionRun(deck, TimedChoiceMode.timed);
    expect(run.apply(MemoryReactionRun.showAction), isTrue);
    var reactions = 0, recalls = 0;
    while (!run.complete) {
      if (run.reviewing) {
        expect(run.apply(MemoryReactionRun.advanceAction), isTrue);
        expect(run.apply(MemoryReactionRun.showAction), isTrue);
        continue;
      }
      final item = run.problem;
      var choice = item.answerIndex;
      // Miss the first reaction and the first two recall questions.
      if (!item.recall && reactions++ == 0) choice = 1 - choice;
      if (item.recall && recalls++ < 2) choice = (choice + 1) % 4;
      expect(run.apply(MemoryReactionRun.answerAction(choice)), isTrue);
    }
    final react = run.tally(recall: false);
    final recall = run.tally(recall: true);
    expect(react.total, 3 * 4 * 4);
    expect(recall.total, 3 * 4);
    expect(react.correct, react.total - 1);
    expect(recall.correct, recall.total - 2);
    expect(run.correctCount, react.correct + recall.correct);
  });
}

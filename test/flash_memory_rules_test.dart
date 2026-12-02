import 'package:cognivia/games/memory/flash_memory_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks have one answer independently recoverable from every scene',
    () {
      for (final tier in FlashMemoryTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = FlashMemoryDeck(seed: seed, tier: tier);
          final repeat = FlashMemoryDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          expect(deck.exposure.inMilliseconds, tier.exposureMs);
          expect(
            deck.puzzles.map((p) => p.attribute).toSet(),
            tier.attributes.toSet(),
          );
          for (final (index, puzzle) in deck.puzzles.indexed) {
            expect(puzzle.scene, hasLength(tier.count));
            expect(
              puzzle.scene.map((item) => item.object.family).toSet(),
              hasLength(tier.count),
            );
            expect(puzzle.options.toSet(), hasLength(3));
            final expected = switch (puzzle.attribute) {
              SceneAttribute.quantity => puzzle.focus.quantity.index,
              SceneAttribute.mark => puzzle.focus.object.mark.index,
              SceneAttribute.setting => puzzle.focus.setting.index,
            };
            expect(puzzle.options[puzzle.answerIndex], expected);
            final regenerated = repeat.puzzles[index];
            expect(regenerated.options, puzzle.options);
            expect(regenerated.focus.object.id, puzzle.focus.object.id);
            expect(puzzle.options.toSet(), {0, 1, 2});
            expect(
              puzzle.scene.where(
                (item) => item.object.family == puzzle.focus.object.family,
              ),
              hasLength(1),
            );
          }
        }
      }
    },
  );

  test(
    'answer is disabled before concealment and incorrect recall earns zero',
    () {
      final run = FlashMemoryRun(FlashMemoryDeck.practice());
      expect(run.apply('0'), isFalse);
      expect(run.apply(FlashMemoryRun.hideAction), isTrue);
      expect(run.apply(FlashMemoryRun.hideAction), isFalse);
      final answer = run.puzzle.answerIndex;
      expect(run.apply('${(answer + 1) % 3}'), isTrue);
      expect(run.correct, isFalse);
      expect(run.points, 0);
      expect(run.complete, isTrue);
      expect(run.apply('$answer'), isFalse);
    },
  );
}

import 'package:cognivia/games/memory/object_recall_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks prove unique membership and the configured distractor depth',
    () {
      for (final tier in ObjectRecallTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = ObjectRecallDeck(seed: seed, tier: tier);
          final again = ObjectRecallDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final (index, puzzle) in deck.puzzles.indexed) {
            final targetIds = puzzle.targets.map((item) => item.id).toSet();
            final optionIds = puzzle.options.map((item) => item.id).toList();
            final targetFamilies = puzzle.targets
                .map((item) => item.family)
                .toSet();
            expect(targetIds, hasLength(tier.targets));
            expect(targetFamilies, hasLength(tier.targets));
            expect(optionIds.toSet(), hasLength(tier.options));
            expect(optionIds.toSet().containsAll(targetIds), isTrue);
            expect(
              puzzle.options.where(
                (item) =>
                    !targetIds.contains(item.id) &&
                    targetFamilies.contains(item.family),
              ),
              hasLength(tier.nearMatches),
            );
            expect(
              again.puzzles[index].options.map((item) => item.id),
              orderedEquals(optionIds),
            );
            expect(
              again.puzzles[index].targets.map((item) => item.id).toSet(),
              targetIds,
            );
          }
        }
      }
    },
  );

  test(
    'study closes before recognition and false positives consume a choice',
    () {
      final run = ObjectRecallRun(ObjectRecallDeck.practice());
      expect(run.phase, ObjectRecallPhase.study);
      expect(run.apply('0'), isFalse);
      expect(run.apply(ObjectRecallRun.revealAction), isFalse);
      expect(run.apply(ObjectRecallRun.hideAction), isTrue);
      expect(run.phase, ObjectRecallPhase.delay);
      expect(run.apply('0'), isFalse);
      expect(run.apply(ObjectRecallRun.hideAction), isFalse);
      expect(run.apply(ObjectRecallRun.revealAction), isTrue);
      expect(run.phase, ObjectRecallPhase.recognition);
      expect(run.apply(ObjectRecallRun.submitAction), isFalse);
      final targets = run.puzzle.targets.map((item) => item.id).toSet();
      final correct = run.puzzle.options.indexWhere(
        (item) => targets.contains(item.id),
      );
      final wrong = run.puzzle.options.indexWhere(
        (item) => !targets.contains(item.id),
      );
      final correctAction = correct.toRadixString(16);
      final wrongAction = wrong.toRadixString(16);
      expect(run.apply(correctAction), isTrue);
      expect(run.apply(correctAction), isTrue);
      expect(run.selected, isEmpty);
      expect(run.apply(correctAction), isTrue);
      expect(run.apply(wrongAction), isTrue);
      expect(run.apply(run.puzzle.options.length.toRadixString(16)), isFalse);
      expect(run.apply(ObjectRecallRun.submitAction), isTrue);
      expect(run.complete, isTrue);
      expect(run.correct, isFalse);
      expect(run.roundHits, 1);
      expect(run.points, 50);
      expect(run.apply(wrongAction), isFalse);
      expect(run.apply(ObjectRecallRun.advanceAction), isFalse);
    },
  );

  test('selecting every former object earns full credit across rounds', () {
    final run = ObjectRecallRun(
      ObjectRecallDeck(seed: 31, tier: ObjectRecallTier.advanced),
    );
    expect(
      () => ObjectRecallDeck(seed: 0, tier: ObjectRecallTier.starter),
      throwsRangeError,
    );
    for (var index = 0; index < run.roundCount; index++) {
      expect(run.apply(ObjectRecallRun.hideAction), isTrue);
      expect(run.apply(ObjectRecallRun.revealAction), isTrue);
      final targets = run.puzzle.targets.map((item) => item.id).toSet();
      int? unused;
      for (final (slot, item) in run.puzzle.options.indexed) {
        if (targets.contains(item.id)) {
          expect(run.apply(slot.toRadixString(16)), isTrue);
        } else {
          unused = slot;
        }
      }
      expect(run.apply(unused!.toRadixString(16)), isFalse);
      expect(run.apply(ObjectRecallRun.submitAction), isTrue);
      expect(run.correct, isTrue);
      if (!run.complete) {
        expect(run.apply(ObjectRecallRun.advanceAction), isTrue);
      }
    }
    expect(run.complete, isTrue);
    expect(run.points, 100);
  });
}

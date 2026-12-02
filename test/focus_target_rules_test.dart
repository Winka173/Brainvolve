import 'package:cognivia/games/attention/focus_target_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '3,000 decks contain the requested targets and plausible near matches',
    () {
      for (final tier in FocusTargetTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = FocusTargetDeck(seed: seed, tier: tier);
          final replay = FocusTargetDeck(seed: seed, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final (index, puzzle) in deck.puzzles.indexed) {
            expect(puzzle.tiles, replay.puzzles[index].tiles);
            expect(puzzle.tiles.length, tier.rows * tier.columns);
            final matching = <int>{};
            var near = 0;
            for (final (position, tile) in puzzle.tiles.indexed) {
              final differences = puzzle.cue.traits
                  .where(
                    (trait) =>
                        tile.valueAt(trait) != puzzle.reference.valueAt(trait),
                  )
                  .length;
              if (differences == 0) matching.add(position);
              if (differences == 1) near++;
            }
            expect(matching, puzzle.targets);
            expect(matching.length, puzzle.targetCount);
            expect(
              near,
              greaterThanOrEqualTo(
                (puzzle.tiles.length - puzzle.targetCount) ~/ 2,
              ),
            );
          }
        }
      }
    },
  );

  test(
    'requires an exact selection count and each false positive loses credit',
    () {
      final run = FocusTargetRun(const FocusTargetDeck.practice());
      final puzzle = run.puzzle;
      final targets = puzzle.targets.toList();
      final distractor = puzzle.tiles.indexed
          .firstWhere((entry) => !puzzle.targets.contains(entry.$1))
          .$1;
      expect(run.apply(FocusTargetRun.submit), isFalse);
      expect(run.toggle(distractor), isTrue);
      expect(run.toggle(distractor), isTrue);
      expect(run.selection, isEmpty);
      for (final position in [distractor, ...targets.skip(1)]) {
        expect(run.toggle(position), isTrue);
      }
      expect(run.toggle(targets.first), isFalse);
      expect(run.apply(FocusTargetRun.submit), isTrue);
      expect(run.complete, isTrue);
      expect(run.lastHits, targets.length - 1);
      expect(run.points, (100 * (targets.length - 1) / targets.length).round());
      expect(run.apply(FocusTargetRun.submit), isFalse);
    },
  );
}

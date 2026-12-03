import 'package:cognivia/games/spatial/paper_folding_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3,000 decks match an independent forward stack simulation', () {
    for (final tier in PaperFoldingTier.values) {
      final directions = <PaperFoldDirection>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = PaperFoldingDeck(seed: seed, tier: tier);
        final repeat = PaperFoldingDeck(seed: seed, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          final other = repeat.puzzles[index];
          expect(
            puzzle.folds.map((fold) => fold.direction),
            other.folds.map((fold) => fold.direction),
          );
          expect(puzzle.folds, hasLength(tier.folds));
          expect(puzzle.punches, other.punches);
          expect(puzzle.punches, hasLength(tier.punches));
          expect(puzzle.punches.every(puzzle.folded.contains), isTrue);
          directions.addAll(puzzle.folds.map((fold) => fold.direction));
          final holes = <PaperCell>{};
          for (var row = 0; row < tier.size; row++) {
            for (var col = 0; col < tier.size; col++) {
              var folded = (row, col);
              for (final fold in puzzle.folds) {
                final (r, c) = folded;
                if (!fold.after.contains(folded)) {
                  folded = switch (fold.direction) {
                    PaperFoldDirection.left || PaperFoldDirection.right => (
                      r,
                      fold.before.left + fold.before.right - 1 - c,
                    ),
                    PaperFoldDirection.up || PaperFoldDirection.down => (
                      fold.before.top + fold.before.bottom - 1 - r,
                      c,
                    ),
                  };
                }
                expect(fold.after.contains(folded), isTrue);
              }
              if (puzzle.punches.contains(folded)) holes.add((row, col));
            }
          }
          expect(puzzle.solution, holes);
          expect(holes, hasLength(tier.punches * (1 << tier.folds)));
        }
      }
      expect(directions, PaperFoldDirection.values.toSet());
    }
  });

  test(
    'marking survives reviewing the fold and grades misses and extra holes separately',
    () {
      final run = PaperFoldingRun(PaperFoldingDeck.practice());
      final mark = PaperFoldingRun.markAction((1, 0), 4);
      expect(run.apply(mark), isFalse);
      expect(run.apply(PaperFoldingRun.foldAction), isTrue);
      expect(run.punching, isTrue);
      expect(run.apply(PaperFoldingRun.foldAction), isTrue);
      expect(run.apply(mark), isTrue);
      expect(run.apply(PaperFoldingRun.previousFoldAction), isTrue);
      expect(run.marked, {(1, 0)});
      expect(run.apply(PaperFoldingRun.foldAction), isTrue);
      expect(run.apply(PaperFoldingRun.markAction((0, 3), 4)), isTrue);
      expect(run.apply(PaperFoldingRun.checkAction), isTrue);
      expect((run.found, run.misses, run.extras), (1, 1, 1));
      expect(run.correct, isFalse);
      expect(run.points, 33);
      expect(run.apply(mark), isFalse);
    },
  );
}

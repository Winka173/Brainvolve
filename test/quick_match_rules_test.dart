import 'package:cognivia/games/speed/quick_match_rules.dart';
import 'package:flutter_test/flutter_test.dart';

Set<MatchSymbol> _members(SymbolPair pair) => {pair.$1, pair.$2};

void main() {
  test(
    '3,000 decks have one unordered equivalent and single-symbol distractors',
    () {
      for (final tier in QuickMatchTier.values) {
        var reversed = 0;
        for (var seed = 1; seed <= 1000; seed++) {
          final primary = QuickMatchDeck(seed: seed, tier: tier);
          final replay = QuickMatchDeck(seed: seed, tier: tier);
          expect(primary.puzzles, hasLength(tier.rounds));
          for (final (round, puzzle) in primary.puzzles.indexed) {
            expect(puzzle.options, replay.puzzles[round].options);
            expect(puzzle.options.length, tier.options);
            final same = [
              for (final (index, pair) in puzzle.options.indexed)
                if (_members(pair).difference(_members(puzzle.cue)).isEmpty)
                  index,
            ];
            expect(same, [puzzle.answerIndex]);
            for (final (index, pair) in puzzle.options.indexed) {
              if (index == puzzle.answerIndex) continue;
              expect(
                _members(pair).intersection(_members(puzzle.cue)),
                hasLength(1),
              );
            }
            if (puzzle.options[puzzle.answerIndex] != puzzle.cue) reversed++;
          }
        }
        expect(reversed, greaterThan(1000));
      }
    },
  );

  test(
    'accuracy survives missing samples and median excludes wrong answers',
    () {
      final run = QuickMatchRun(
        QuickMatchDeck(seed: 26, tier: QuickMatchTier.starter),
      );
      for (var index = 0; index < run.roundCount; index++) {
        final exact = run.puzzle.answerIndex;
        final wrong = (exact + 1) % run.puzzle.options.length;
        final answer = switch (index) {
          0 => '$exact@601',
          1 => '$wrong@30',
          2 => '$exact@800',
          _ => '$exact',
        };
        expect(run.apply('$exact@60001'), isFalse);
        expect(run.apply(answer), isTrue);
        expect(run.apply(answer), isFalse);
        if (!run.complete) {
          expect(run.apply(QuickMatchRun.advanceAction), isTrue);
        }
      }
      expect(run.hits, 7);
      expect(run.points, 88);
      expect(run.samples, [601, 800]);
      expect(run.medianMs, 700);
    },
  );
}

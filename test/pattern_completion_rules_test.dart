import 'package:cognivia/games/patterns/pattern_completion_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Patches that make the wallpaper repeat a motif of at most [period] each way.
List<int> completions(PatternCompletionPuzzle puzzle) {
  final n = puzzle.size;
  return [
    for (final (index, patch) in puzzle.choices.indexed)
      if (() {
        final cells = [...puzzle.grid];
        for (var i = 0; i < 4; i++) {
          cells[(puzzle.top + i ~/ 2) * n + puzzle.left + i % 2] = patch[i];
        }
        for (var py = 1; py <= puzzle.period && py * 2 <= n; py++) {
          for (var px = 1; px <= puzzle.period && px * 2 <= n; px++) {
            var ok = true;
            for (var r = 0; r < n; r++) {
              for (var c = 0; c < n; c++) {
                if (r >= py && cells[r * n + c] != cells[(r - py) * n + c]) {
                  ok = false;
                }
                if (c >= px && cells[r * n + c] != cells[r * n + c - px]) {
                  ok = false;
                }
              }
            }
            if (ok) return true;
          }
        }
        return false;
      }())
        index,
  ];
}

void main() {
  test('3,000 seeded decks have exactly one patch that fills the gap', () {
    for (final tier in PatternCompletionTier.values) {
      final holes = <String>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = PatternCompletionDeck(seed: seed * 313, tier: tier);
        final repeat = PatternCompletionDeck(seed: seed * 313, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.grid, repeat.puzzles[index].grid);
          expect(puzzle.grid, hasLength(tier.size * tier.size));
          expect(puzzle.grid.toSet().length, lessThanOrEqualTo(tier.palette));
          expect(puzzle.choices, hasLength(tier.choices));
          expect(
            puzzle.choices.map((p) => p.join()).toSet(),
            hasLength(tier.choices),
          );
          expect(completions(puzzle), [puzzle.answerIndex]);
          holes.add('${puzzle.top},${puzzle.left}');
        }
      }
      expect(holes, hasLength((tier.size - 1) * (tier.size - 1)));
    }
  });

  test('the practice checkerboard has one fitting patch', () {
    final run = PatternCompletionRun(PatternCompletionDeck.practice());
    expect(completions(run.puzzle), [0]);
    expect(run.apply(PatternCompletionRun.answerAction(0)), isTrue);
    expect(run.correct, isTrue);
  });
}

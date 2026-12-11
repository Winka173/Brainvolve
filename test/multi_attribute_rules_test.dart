import 'package:cognivia/games/patterns/multi_attribute_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Values allowed at the gap by every period from 1 to 3 that fits the
/// visible values, computed separately from the generator.
Set<String> allowed(List<String> visible, int gap) {
  final out = <String>{};
  for (var p = 1; p <= 3; p++) {
    final byClass = <int, Set<String>>{};
    for (var i = 0; i < visible.length; i++) {
      if (i == gap) continue;
      byClass.putIfAbsent(i % p, () => {}).add(visible[i]);
    }
    if (byClass.values.any((s) => s.length > 1)) continue;
    final at = byClass[gap % p];
    out.add(at == null ? '?' : at.single);
  }
  return out;
}

void main() {
  test('3,000 seeded decks fix the hidden card from the visible ones', () {
    for (final tier in MultiAttributeTier.values) {
      final gaps = <int>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = MultiAttributeDeck(seed: seed * 263, tier: tier);
        final repeat = MultiAttributeDeck(seed: seed * 263, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.row, repeat.puzzles[index].row);
          expect(puzzle.row, hasLength(tier.length));
          if (!tier.anywhere) expect(puzzle.gap, tier.length - 1);
          gaps.add(puzzle.gap);
          final columns = [
            [for (final c in puzzle.row) '${c.shape.index}'],
            [for (final c in puzzle.row) '${c.colour.index}'],
            [for (final c in puzzle.row) '${c.count}'],
          ];
          final changing = columns.where((col) => col.toSet().length > 1);
          expect(changing, hasLength(tier.varying));
          final expected = [
            for (final col in columns) allowed(col, puzzle.gap),
          ];
          for (final (a, col) in columns.indexed) {
            expect(expected[a], {col[puzzle.gap]});
          }
          final matching = [
            for (final (i, card) in puzzle.choices.indexed)
              if (expected[0].contains('${card.shape.index}') &&
                  expected[1].contains('${card.colour.index}') &&
                  expected[2].contains('${card.count}'))
                i,
          ];
          expect(matching, [puzzle.answerIndex]);
          expect(puzzle.choices.toSet(), hasLength(tier.choices));
        }
      }
      expect(gaps, tier.anywhere ? hasLength(tier.length) : hasLength(1));
    }
  });

  test('the practice row alternates symbol and count', () {
    final run = MultiAttributeRun(MultiAttributeDeck.practice());
    expect(run.puzzle.answerIndex, 0);
    expect(run.apply(MultiAttributeRun.answerAction(0)), isTrue);
    expect(run.correct, isTrue);
  });
}

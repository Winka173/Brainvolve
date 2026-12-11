import 'package:cognivia/games/patterns/grid_transformation_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent operators on row lists.
List<List<int>> rows(ColourGrid g) => [
  for (var r = 0; r < g.size; r++)
    [for (var c = 0; c < g.size; c++) g.at(r, c)],
];

List<List<int>> op(List<List<int>> m, GridOperator o) {
  final n = m.length;
  List<int> fall(List<int> line, {required bool toEnd}) {
    final filled = line.where((v) => v >= 0).toList();
    final gap = List.filled(n - filled.length, -1);
    return toEnd ? [...gap, ...filled] : [...filled, ...gap];
  }

  switch (o) {
    case GridOperator.turnRight:
      return [
        for (var c = 0; c < n; c++) [for (var r = n - 1; r >= 0; r--) m[r][c]],
      ];
    case GridOperator.halfTurn:
      return [for (final row in m.reversed) row.reversed.toList()];
    case GridOperator.mirrorAcross:
      return [for (final row in m) row.reversed.toList()];
    case GridOperator.mirrorDown:
      return m.reversed.toList();
    case GridOperator.shiftRight:
      return [
        for (final row in m) [row.last, ...row.take(n - 1)],
      ];
    case GridOperator.shiftDown:
      return [m.last, ...m.take(n - 1)];
    case GridOperator.fallDown:
      final columns = [
        for (var c = 0; c < n; c++)
          fall([for (final row in m) row[c]], toEnd: true),
      ];
      return [
        for (var r = 0; r < n; r++) [for (final col in columns) col[r]],
      ];
    case GridOperator.fallLeft:
      return [for (final row in m) fall(row, toEnd: false)];
  }
}

String run(ColourGrid g, List<GridOperator> rule) =>
    rule.fold(rows(g), op).expand((row) => row).join(',');

void main() {
  test('3,000 seeded decks are determined by their examples', () {
    for (final tier in GridTransformationTier.values) {
      final used = <GridOperator>{};
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = GridTransformationDeck(seed: seed * 281, tier: tier);
        final repeat = GridTransformationDeck(seed: seed * 281, tier: tier);
        expect(deck.puzzles, hasLength(tier.rounds));
        for (final (index, puzzle) in deck.puzzles.indexed) {
          expect(puzzle.test.key, repeat.puzzles[index].test.key);
          expect(puzzle.rule, hasLength(tier.depth));
          used.addAll(puzzle.rule);
          for (final input in puzzle.examples) {
            expect(puzzle.output(input).key, run(input, puzzle.rule));
          }
          // Every allowed sequence that explains both examples agrees on the
          // test grid, so the answer is determined.
          final agreeing = {
            for (final candidate in sequences(tier))
              if (puzzle.examples.every(
                (input) => run(input, candidate) == run(input, puzzle.rule),
              ))
                run(puzzle.test, candidate),
          };
          expect(agreeing, {run(puzzle.test, puzzle.rule)});
          final matching = [
            for (final (i, choice) in puzzle.choices.indexed)
              if (choice.key == run(puzzle.test, puzzle.rule)) i,
          ];
          expect(matching, [puzzle.answerIndex]);
          expect(
            puzzle.choices.map((c) => c.key).toSet(),
            hasLength(tier.choices),
          );
        }
      }
      expect(used, tier.operators.toSet());
    }
  });

  test('the practice rule mirrors left to right', () {
    final run = GridTransformationRun(GridTransformationDeck.practice());
    expect(run.puzzle.answerIndex, 0);
    expect(run.apply(GridTransformationRun.answerAction(0)), isTrue);
    expect(run.correct, isTrue);
  });
}

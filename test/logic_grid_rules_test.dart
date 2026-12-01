import 'package:cognivia/games/logic/logic_grid_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '1,000 seeds per tier have a unique independently enumerated solution',
    () {
      for (final tier in LogicTier.values) {
        final permutations = enumerate(tier.count);
        final distinct = <String>{};
        for (var seed = 1; seed <= 1000; seed++) {
          final puzzle = LogicPuzzle.generate(seed: seed, tier: tier);
          final replay = LogicPuzzle.generate(seed: seed, tier: tier);
          expect(replay.clues, puzzle.clues);
          expect(puzzle.clues.toSet(), hasLength(puzzle.clues.length));
          if (tier == LogicTier.advanced) {
            expect(
              puzzle.clues.any((clue) => clue.kind == LogicClueKind.same),
              isFalse,
            );
          }
          final solutions = <(List<int>, List<int>)>[];
          for (final houses in permutations) {
            for (final pets in permutations) {
              if (puzzle.clues.every((clue) => oracle(clue, houses, pets))) {
                solutions.add((houses, pets));
              }
            }
          }
          expect(solutions, hasLength(1), reason: '$tier / seed $seed');
          final (houses, pets) = solutions.single;
          expect(puzzle.solution.houses, orderedEquals(houses));
          expect(puzzle.solution.pets, orderedEquals(pets));
          distinct.add('${houses.join()}-${pets.join()}');
        }
        expect(
          distinct.length,
          greaterThanOrEqualTo(tier.count == 3 ? 30 : 200),
        );
      }
    },
  );

  test(
    'independent score counts each correct assignment and bounds points',
    () {
      final puzzle = LogicPuzzle.generate(seed: 5, tier: LogicTier.standard);
      final answer = puzzle.solution;
      expect(puzzle.score(answer).points, 100);
      final swapped = [...answer.pets];
      final first = swapped[0];
      swapped[0] = swapped[1];
      swapped[1] = first;
      final result = puzzle.score(
        LogicPlacement(houses: answer.houses, pets: swapped),
      );
      expect(result.correctEntries, 6);
      expect(result.points, 75);
      expect(result.solved, isFalse);
      expect(
        () => LogicPlacement(houses: [0, 0, 1], pets: [0, 1, 2]),
        throwsArgumentError,
      );
      expect(
        () => puzzle.score(LogicPlacement(houses: [0, 1, 2], pets: [2, 1, 0])),
        throwsArgumentError,
      );
    },
  );

  test('invalid seeds are rejected', () {
    expect(
      () => LogicPuzzle.generate(seed: 0, tier: LogicTier.starter),
      throwsRangeError,
    );
    expect(
      () => LogicPuzzle.generate(
        seed: LogicPuzzle.maxSeed + 1,
        tier: LogicTier.advanced,
      ),
      throwsRangeError,
    );
  });
}

List<List<int>> enumerate(int count) {
  return [
    for (
      var state = 0;
      state < count * count * count * (count == 4 ? count : 1);
      state++
    )
      [
        state % count,
        state ~/ count % count,
        state ~/ (count * count) % count,
        if (count == 4) state ~/ (count * count * count) % count,
      ],
  ].where((values) => values.toSet().length == count).toList();
}

bool oracle(LogicClue clue, List<int> home, List<int> pets) {
  int houseOf(LogicItem item) {
    if (item.group == LogicGroup.house) return item.index;
    if (item.group == LogicGroup.person) return home[item.index];
    for (var person = 0; person < pets.length; person++) {
      if (pets[person] == item.index) return home[person];
    }
    throw StateError('Invalid oracle input.');
  }

  final first = houseOf(clue.left);
  final second = houseOf(clue.right);
  return switch (clue.kind) {
    LogicClueKind.same => first == second,
    LogicClueKind.different => first != second,
    LogicClueKind.before => first < second,
    LogicClueKind.beside => first + 1 == second || second + 1 == first,
  };
}

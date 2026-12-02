import 'package:cognivia/games/problem_solving/tower_hanoi_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every tier and start/target permutation has the proven minimum', () {
    for (final tier in HanoiTier.values) {
      final orientations = <(int, int)>{};
      for (var seed = 1; seed <= 40; seed++) {
        final puzzle = HanoiPuzzle(seed: seed, tier: tier);
        orientations.add((puzzle.start, puzzle.goal));
        expect(puzzle.start, isNot(puzzle.goal));
        final run = HanoiRun(puzzle);
        final solution = _solve(tier.disks, puzzle.start, puzzle.goal);
        expect(solution, hasLength((1 << tier.disks) - 1));
        for (final (from, to) in solution) {
          expect(run.apply(HanoiRun.command(from, to)), isTrue);
        }
        expect(run.complete, isTrue);
        expect(run.points, 100);
        expect(run.apply(HanoiRun.undo), isFalse);
      }
      expect(orientations, hasLength(6));
    }
  });

  test(
    'illegal moves are inert and undo restores position while charging effort',
    () {
      final puzzle = HanoiPuzzle(seed: 12, tier: HanoiTier.starter);
      final run = HanoiRun(puzzle);
      final first = 3 - puzzle.start - puzzle.goal;
      expect(run.apply(HanoiRun.undo), isFalse);
      expect(run.apply(HanoiRun.command(first, puzzle.start)), isFalse);
      expect(run.apply(HanoiRun.command(puzzle.start, first)), isTrue);
      expect(run.apply(HanoiRun.command(puzzle.start, first)), isFalse);
      expect(run.pegs[first], [1]);
      expect(run.moves, 1);
      expect(run.apply(HanoiRun.undo), isTrue);
      expect(run.pegs[first], isEmpty);
      expect(run.moves, 2);
      expect(run.undoCount, 1);
      for (final (from, to) in _solve(
        puzzle.tier.disks,
        puzzle.start,
        puzzle.goal,
      )) {
        expect(run.apply(HanoiRun.command(from, to)), isTrue);
      }
      expect(run.points, 78);
    },
  );
}

List<(int, int)> _solve(int count, int from, int to) {
  if (count == 1) return [(from, to)];
  final via = 3 - from - to;
  return [
    ..._solve(count - 1, from, via),
    (from, to),
    ..._solve(count - 1, via, to),
  ];
}

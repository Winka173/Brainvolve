import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('generator v1 replays identical position sets at each difficulty', () {
    expect(MemoryBoard.generatorVersion, 1);
    for (final tier in MemoryTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final board = MemoryBoard.generate(tier: tier, seed: seed);
        expect(
          board.targets,
          hasLength(tier.targets),
          reason: '$tier, seed $seed',
        );
        expect(
          board.targets.every((cell) => cell >= 0 && cell < board.size),
          isTrue,
        );
        final second = MemoryBoard.generate(tier: tier, seed: seed);
        expect(second.targets, unorderedEquals(board.targets));
        final recomputedAnswer = {
          for (var cell = 0; cell < board.size; cell++)
            if (board.targets.contains(cell)) cell,
        };
        expect(board.score(recomputedAnswer).points, 100);
        expect(board.score({}).points, 0);
      }
    }
  });

  test('a fixed seed records stable reference boards', () {
    expect(
      MemoryBoard.generate(tier: MemoryTier.starter, seed: 1).targets,
      unorderedEquals([4, 3, 7]),
    );
    expect(
      MemoryBoard.generate(
        tier: MemoryTier.advanced,
        seed: MemoryBoard.maxSeed,
      ).targets.length,
      7,
    );
    expect(
      () => MemoryBoard.generate(tier: MemoryTier.standard, seed: 0),
      throwsRangeError,
    );
    expect(
      () => MemoryBoard.generate(
        tier: MemoryTier.standard,
        seed: MemoryBoard.maxSeed + 1,
      ),
      throwsRangeError,
    );
  });

  test('scoring penalizes extra picks and bounds all scores', () {
    final board = MemoryBoard.generate(tier: MemoryTier.starter, seed: 1);
    final targets = board.targets.toList();
    final nonTargets = List.generate(
      board.size,
      (i) => i,
    ).where((i) => !board.targets.contains(i)).toList();
    final result = board.score({targets[0], targets[1], nonTargets[0]});
    expect(result.hits, 2);
    expect(result.falsePositives, 1);
    expect(result.points, 33);
    expect(board.score({...targets, ...nonTargets}).points, 0);
    expect(() => board.score({board.size}), throwsRangeError);
    expect(() => board.score({-1}), throwsRangeError);
  });

  test('a run totals five rounds and rejects submission after completion', () {
    final run = MemoryRun(seed: MemoryBoard.maxSeed, tier: MemoryTier.standard);
    for (var round = 0; round < MemoryRun.roundCount; round++) {
      expect(run.isComplete, isFalse);
      expect(run.completedRounds, round);
      run.submit(run.board.targets);
    }
    expect(run.isComplete, isTrue);
    expect(run.score, 500);
    expect(run.hits, 25);
    expect(run.targetCount, 25);
    expect(run.falsePositives, 0);
    expect(() => run.submit({}), throwsStateError);
  });
}

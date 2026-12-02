import 'package:cognivia/games/memory/memory_difficulty_advisor.dart';
import 'package:cognivia/games/memory/memory_grid_rules.dart';
import 'package:cognivia/games/memory/memory_session_store.dart';
import 'package:flutter_test/flutter_test.dart';

MemorySession session(
  int seed,
  MemoryTier tier, {
  bool paced = true,
  bool success = true,
  int rounds = 5,
}) {
  final run = MemoryRun(seed: seed, tier: tier);
  final selections = <Set<int>>[];
  for (var i = 0; i < rounds; i++) {
    final cells = success ? run.board.targets : <int>{};
    selections.add(cells);
    run.submit(cells);
  }
  return MemorySession(
    id: seed.toRadixString(16).padLeft(32, '0'),
    seed: seed,
    tier: tier,
    selfPaced: paced,
    rounds: selections,
  );
}

void main() {
  const advisor = MemoryDifficultyAdvisor();

  test('excellent players move up a tier with enough comparable evidence', () {
    final starter = [
      for (var i = 1; i < 4; i++) session(i, MemoryTier.starter),
    ];
    expect(advisor.recommend(starter.take(2)), isNull);
    expect(advisor.recommend(starter)?.tier, MemoryTier.standard);
    final standard = [
      for (var i = 5; i < 8; i++) session(i, MemoryTier.standard),
    ];
    expect(advisor.recommend([...standard.take(2), ...starter]), isNull);
    expect(
      advisor.recommend([...standard, ...starter])?.tier,
      MemoryTier.advanced,
    );
    expect(
      advisor.recommend([
        for (var i = 1; i < 5; i++) session(i, MemoryTier.advanced),
      ]),
      isNull,
    );
  });

  test(
    'two severe failures recover one tier without affecting starter bounds',
    () {
      final history = [
        session(10, MemoryTier.advanced, success: false),
        session(11, MemoryTier.advanced, success: false),
        session(12, MemoryTier.advanced),
      ];
      expect(advisor.recommend(history)?.tier, MemoryTier.standard);
      expect(
        advisor.recommend(history)?.reason,
        MemoryRecommendationReason.recover,
      );
      expect(
        advisor.recommend([
          session(1, MemoryTier.starter, success: false),
          session(2, MemoryTier.starter, success: false),
        ]),
        isNull,
      );
    },
  );

  test('interrupted and timed sessions never enter the recommendation', () {
    final history = [
      session(10, MemoryTier.advanced, paced: false),
      session(11, MemoryTier.starter, rounds: 4),
      session(12, MemoryTier.standard, paced: false),
      session(13, MemoryTier.starter),
      session(14, MemoryTier.starter),
    ];
    expect(advisor.recommend(history), isNull);
    expect(
      advisor.recommend([...history, session(15, MemoryTier.starter)])?.tier,
      MemoryTier.standard,
    );
  });

  test('mixed results keep the current tier until performance stabilizes', () {
    final history = [
      session(1, MemoryTier.standard),
      session(2, MemoryTier.standard, success: false),
      session(3, MemoryTier.standard),
      session(4, MemoryTier.standard),
    ];
    expect(advisor.recommend(history), isNull);
    final improvement = [
      for (var seed = 5; seed <= 10; seed++) session(seed, MemoryTier.standard),
    ];
    expect(
      advisor.recommend([...improvement, ...history])?.tier,
      MemoryTier.advanced,
    );
  });
}

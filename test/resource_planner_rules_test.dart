import 'package:cognivia/games/problem_solving/resource_planner_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent check by trying every helper for every door in turn.
List<int>? brute(PlannerPuzzle p) {
  final used = List.filled(p.helpers.length, 0);
  final plan = <int>[];
  bool go(int door) {
    if (door == p.doors.length) return true;
    for (var h = 0; h < p.helpers.length; h++) {
      if (!p.helpers[h].keys.contains(p.doors[door])) continue;
      if (used[h] == p.helpers[h].load) continue;
      used[h]++;
      plan.add(h);
      if (go(door + 1)) return true;
      plan.removeLast();
      used[h]--;
    }
    return false;
  }

  return go(0) ? plan : null;
}

void main() {
  test(
    '3,000 seeded decks are feasible, and hasty plans fail above Starter',
    () {
      for (final tier in ResourcePlannerTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = ResourcePlannerDeck(seed: seed * 233, tier: tier);
          final repeat = ResourcePlannerDeck(seed: seed * 233, tier: tier);
          expect(deck.puzzles, hasLength(tier.rounds));
          for (final (index, puzzle) in deck.puzzles.indexed) {
            expect(puzzle.doors, repeat.puzzles[index].doors);
            expect(puzzle.doors, hasLength(tier.doors));
            expect(puzzle.helpers, hasLength(tier.helpers));
            for (final h in puzzle.helpers) {
              expect(h.load, inInclusiveRange(1, tier.maxLoad));
              expect(h.keys, isNotEmpty);
            }
            final plan = brute(puzzle);
            expect(plan, isNotNull);
            expect(puzzle.meets(plan!), isTrue);
            expect(puzzle.meets(puzzle.feasible()!), isTrue);
            if (tier != ResourcePlannerTier.starter) {
              expect(puzzle.greedyWorks, isFalse);
            }
          }
        }
      }
    },
  );

  test('cycling doors to a feasible plan is graded as working', () {
    final deck = ResourcePlannerDeck(
      seed: 61,
      tier: ResourcePlannerTier.advanced,
    );
    final run = ResourcePlannerRun(deck);
    for (var round = 0; round < deck.puzzles.length; round++) {
      if (round > 0) {
        expect(run.apply(ResourcePlannerRun.advanceAction), isTrue);
      }
      expect(run.canApply(ResourcePlannerRun.checkAction), isFalse);
      final plan = brute(run.puzzle)!;
      for (final (door, helper) in plan.indexed) {
        while (run.plan[door] != helper) {
          expect(run.apply(ResourcePlannerRun.doorAction(door)), isTrue);
        }
      }
      if (round == 0) {
        // Moving one door onto a helper who is already full overloads them.
        final move = [
          for (var d = 0; d < plan.length; d++)
            for (final h in run.eligible(d))
              if (h != plan[d] && run.load(h) == run.puzzle.helpers[h].load)
                (d, h),
        ].first;
        while (run.plan[move.$1] != move.$2) {
          run.apply(ResourcePlannerRun.doorAction(move.$1));
        }
        expect(run.puzzle.meets(run.plan), isFalse);
      }
      expect(run.apply(ResourcePlannerRun.checkAction), isTrue);
      expect(run.correct, round != 0);
    }
    expect(run.points, 80);
  });

  test('the practice plan sends each door to its own helper', () {
    final run = ResourcePlannerRun(ResourcePlannerDeck.practice());
    run
      ..apply(ResourcePlannerRun.doorAction(0))
      ..apply(ResourcePlannerRun.doorAction(1))
      ..apply(ResourcePlannerRun.doorAction(1));
    expect(run.plan, [0, 1]);
    expect(run.apply(ResourcePlannerRun.checkAction), isTrue);
    expect(run.correct, isTrue);
  });
}

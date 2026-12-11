import 'package:cognivia/games/problem_solving/traffic_control_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent simulation: true when the plan never jams and clears.
bool clears(TrafficScenario s, List<bool> eastWest) {
  final q = [0, 0, 0, 0];
  for (var t = 0; t < s.ticks; t++) {
    for (var lane = 0; lane < 4; lane++) {
      q[lane] += s.arrivals[t][lane];
      if (q[lane] > s.capacity) return false;
      final green = eastWest[t] ? lane % 2 == 1 : lane % 2 == 0;
      if (green && q[lane] > 0) q[lane] -= 1;
    }
  }
  return q.every((v) => v == 0);
}

void main() {
  test('3,000 seeded decks are clearable by a small share of plans', () {
    for (final tier in TrafficControlTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = TrafficControlDeck(seed: seed * 199, tier: tier);
        final repeat = TrafficControlDeck(seed: seed * 199, tier: tier);
        expect(deck.scenarios, hasLength(tier.rounds));
        for (final (index, s) in deck.scenarios.indexed) {
          expect(s.arrivals, repeat.scenarios[index].arrivals);
          expect(s.ticks, tier.ticks);
          expect(s.arrivals.last.every((a) => a == 0), isTrue);
          final total = 1 << tier.ticks;
          final good = [
            for (var m = 0; m < total; m++)
              if (clears(s, [
                for (var t = 0; t < tier.ticks; t++) m >> t & 1 == 1,
              ]))
                m,
          ];
          expect(good, isNotEmpty);
          expect(good.length * 8, lessThanOrEqualTo(total));
          expect(s.plans.length, good.length);
        }
      }
    }
  });

  test('a clearing plan is graded right and jams can be undone', () {
    final deck = TrafficControlDeck(
      seed: 61,
      tier: TrafficControlTier.advanced,
    );
    final run = TrafficControlRun(deck);
    for (var round = 0; round < deck.scenarios.length; round++) {
      if (round > 0) {
        expect(run.apply(TrafficControlRun.advanceAction), isTrue);
      }
      if (round == 0) {
        expect(run.apply(TrafficControlRun.giveUpAction), isTrue);
        continue;
      }
      final plan = run.scenario.plans.first;
      for (final phase in plan) {
        expect(run.apply(TrafficControlRun.phaseAction(phase)), isTrue);
      }
      expect(run.correct, isTrue);
    }
    expect(run.points, 75);
  });

  test('the practice crossing needs north-south then east-west', () {
    final run = TrafficControlRun(TrafficControlDeck.practice());
    expect(run.apply(TrafficControlRun.phaseAction(Phase.eastWest)), isTrue);
    expect(run.apply(TrafficControlRun.undoAction), isTrue);
    expect(run.apply(TrafficControlRun.phaseAction(Phase.northSouth)), isTrue);
    expect(run.apply(TrafficControlRun.phaseAction(Phase.eastWest)), isTrue);
    expect(run.correct, isTrue);
  });
}

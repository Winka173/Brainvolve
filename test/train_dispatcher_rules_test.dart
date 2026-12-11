import 'package:cognivia/games/multitasking/train_dispatcher_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Switches on the way to [platform], found by walking from the root and
/// comparing the platform's binary digits, independently of the yard.
Map<int, bool> walk(int platform, int depth) {
  final out = <int, bool>{};
  var node = 0;
  for (var level = depth - 1; level >= 0; level--) {
    final right = platform >> level & 1 == 1;
    out[node] = right;
    node = 2 * node + (right ? 2 : 1);
  }
  return out;
}

/// Fewest flips over every assignment of trains to platforms.
(int, List<int>) fewest(RailYard y) {
  var best = 1 << 30;
  var plan = <int>[];
  void go(int t, Map<int, bool> on, List<int> chosen, int flips) {
    if (flips >= best) return;
    if (t == y.trains.length) {
      best = flips;
      plan = [...chosen];
      return;
    }
    for (var p = 0; p < y.platforms.length; p++) {
      if (y.platforms[p] != y.trains[t] || chosen.contains(p)) continue;
      final next = {...on};
      var cost = 0;
      for (final e in walk(p, y.depth).entries) {
        if ((next[e.key] ?? false) != e.value) cost++;
        next[e.key] = e.value;
      }
      go(t + 1, next, [...chosen, p], flips + cost);
    }
  }

  go(0, {}, [], 0);
  return (best, plan);
}

void main() {
  test('3,000 seeded decks have exact flip budgets', () {
    for (final tier in TrainDispatcherTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = TrainDispatcherDeck(seed: seed * 173, tier: tier);
        final repeat = TrainDispatcherDeck(seed: seed * 173, tier: tier);
        expect(deck.yards, hasLength(tier.rounds));
        for (final (index, y) in deck.yards.indexed) {
          expect(y.trains, repeat.yards[index].trains);
          expect(y.platforms, hasLength(1 << tier.depth));
          expect(y.trains, hasLength(tier.trains));
          for (var c = 0; c < y.platforms.length ~/ 2; c++) {
            expect(y.platforms.where((p) => p == c), hasLength(2));
            expect(y.trains.where((t) => t == c).length, lessThanOrEqualTo(2));
          }
          for (var p = 0; p < y.platforms.length; p++) {
            expect(y.path(p), walk(p, y.depth));
          }
          expect(y.budget, fewest(y).$1 + tier.slack);
        }
      }
    }
  });

  test('dispatching along an optimal plan clears the yard within budget', () {
    final deck = TrainDispatcherDeck(
      seed: 61,
      tier: TrainDispatcherTier.advanced,
    );
    final run = TrainDispatcherRun(deck);
    for (var round = 0; round < deck.yards.length; round++) {
      if (round > 0) {
        expect(run.apply(TrainDispatcherRun.advanceAction), isTrue);
      }
      final (_, plan) = fewest(run.yard);
      if (round == 0) {
        // Dispatch the first train to a platform of the wrong colour.
        final wrong = [
          for (var p = 0; p < run.yard.platforms.length; p++)
            if (run.yard.platforms[p] != run.yard.trains.first) p,
        ].first;
        for (final e in run.yard.path(wrong).entries) {
          if (run.on[e.key] != e.value) {
            run.apply(TrainDispatcherRun.flipAction(e.key));
          }
        }
        expect(run.apply(TrainDispatcherRun.dispatchAction), isTrue);
        expect(run.failed, isTrue);
        expect(run.apply(TrainDispatcherRun.giveUpAction), isTrue);
        continue;
      }
      for (final p in plan) {
        for (final e in run.yard.path(p).entries) {
          if (run.on[e.key] != e.value) {
            expect(run.apply(TrainDispatcherRun.flipAction(e.key)), isTrue);
          }
        }
        expect(run.apply(TrainDispatcherRun.dispatchAction), isTrue);
      }
      expect(run.correct, isTrue);
      expect(run.left, run.yard.budget - run.flips);
      expect(run.flips, lessThanOrEqualTo(run.yard.budget));
    }
    expect(run.points, 67);
  });

  test('the practice train needs one flip', () {
    final run = TrainDispatcherRun(TrainDispatcherDeck.practice());
    expect(run.apply(TrainDispatcherRun.flipAction(0)), isTrue);
    expect(run.canApply(TrainDispatcherRun.flipAction(0)), isFalse);
    expect(run.apply(TrainDispatcherRun.dispatchAction), isTrue);
    expect(run.correct, isTrue);
  });
}

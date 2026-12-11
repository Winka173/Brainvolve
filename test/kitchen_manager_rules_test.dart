import 'package:cognivia/games/multitasking/kitchen_manager_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent check: each station's queue sums preparation in ticket order.
bool onTime(Kitchen k, List<int> plan) {
  for (var s = 0; s < k.stations; s++) {
    var clock = 0;
    for (var i = 0; i < k.orders.length; i++) {
      if (plan[i] != s) continue;
      clock += k.orders[i].prep;
      if (clock > k.orders[i].due) return false;
    }
  }
  return true;
}

void main() {
  test('3,000 seeded decks are feasible but not by most plans', () {
    for (final tier in KitchenManagerTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = KitchenManagerDeck(seed: seed * 167, tier: tier);
        final repeat = KitchenManagerDeck(seed: seed * 167, tier: tier);
        expect(deck.kitchens, hasLength(tier.rounds));
        for (final (index, k) in deck.kitchens.indexed) {
          expect(k.orders, repeat.kitchens[index].orders);
          expect(k.orders, hasLength(tier.orders));
          expect(k.stations, tier.stations);
          for (final o in k.orders) {
            expect(o.prep, inInclusiveRange(1, 5));
          }
          expect(onTime(k, List.filled(tier.orders, 0)), isFalse);
          var good = 0, all = 0;
          for (final plan in k.plans) {
            all++;
            final mine = onTime(k, plan);
            expect(k.onTime(plan), mine);
            if (mine) good++;
          }
          expect(good, greaterThan(0));
          expect(good * 4, lessThanOrEqualTo(all));
        }
      }
    }
  });

  test('assigning a feasible plan by taps is graded on time', () {
    final deck = KitchenManagerDeck(
      seed: 61,
      tier: KitchenManagerTier.advanced,
    );
    final run = KitchenManagerRun(deck);
    for (var round = 0; round < deck.kitchens.length; round++) {
      if (round > 0) {
        expect(run.apply(KitchenManagerRun.advanceAction), isTrue);
      }
      final plan = round == 0
          ? List.filled(run.kitchen.orders.length, 0)
          : run.kitchen.plans.firstWhere((p) => onTime(run.kitchen, p));
      for (final (i, s) in plan.indexed) {
        while (run.plan[i] != s) {
          expect(run.apply(KitchenManagerRun.orderAction(i)), isTrue);
        }
      }
      expect(run.apply(KitchenManagerRun.checkAction), isTrue);
      expect(run.correct, round != 0);
    }
    expect(run.points, 75);
  });

  test('the practice moves the short order to station B', () {
    final run = KitchenManagerRun(KitchenManagerDeck.practice());
    expect(run.late, 1);
    expect(run.apply(KitchenManagerRun.orderAction(1)), isTrue);
    expect(run.late, 0);
    expect(run.apply(KitchenManagerRun.checkAction), isTrue);
    expect(run.correct, isTrue);
  });
}

import 'package:cognivia/games/problem_solving/route_optimizer_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every simple route from start to goal, as lists of places.
List<List<int>> routes(RouteMap map) {
  final out = <List<int>>[];
  void walk(List<int> path) {
    if (path.last == map.goal) {
      out.add([...path]);
      return;
    }
    for (final r in map.roads) {
      final next = r.a == path.last
          ? r.b
          : r.b == path.last
          ? r.a
          : null;
      if (next != null && !path.contains(next)) walk([...path, next]);
    }
  }

  walk([map.start]);
  return out;
}

int costOf(RouteMap map, List<int> route) {
  var total = 0;
  for (var i = 1; i < route.length; i++) {
    total += map.roads
        .firstWhere(
          (r) =>
              (r.a == route[i - 1] && r.b == route[i]) ||
              (r.b == route[i - 1] && r.a == route[i]),
        )
        .cost;
  }
  return total;
}

/// The cheapest valid route found by enumeration.
List<int> cheapest(RouteMap map) {
  final valid = [
    for (final r in routes(map))
      if (map.via == null || r.contains(map.via)) r,
  ]..sort((a, b) => costOf(map, a) - costOf(map, b));
  return valid.first;
}

void main() {
  test('3,000 seeded decks have an exact optimum found by enumeration', () {
    for (final tier in RouteOptimizerTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = RouteOptimizerDeck(seed: seed * 229, tier: tier);
        final repeat = RouteOptimizerDeck(seed: seed * 229, tier: tier);
        expect(deck.maps, hasLength(tier.rounds));
        for (final (index, map) in deck.maps.indexed) {
          expect(map.places, repeat.maps[index].places);
          expect(map.places, hasLength(tier.nodes));
          expect(map.via != null, tier.checkpoint);
          for (final r in map.roads) {
            expect(r.cost, inInclusiveRange(1, 9));
          }
          final best = cheapest(map);
          expect(map.optimum, costOf(map, best));
          expect(map.best(best), isTrue);
          if (tier == RouteOptimizerTier.standard) {
            expect(map.greedyCost, isNot(map.optimum));
          }
        }
      }
    }
  });

  test('building the cheapest route by taps is graded best', () {
    final deck = RouteOptimizerDeck(
      seed: 61,
      tier: RouteOptimizerTier.advanced,
    );
    final run = RouteOptimizerRun(deck);
    for (var round = 0; round < deck.maps.length; round++) {
      if (round > 0) {
        expect(run.apply(RouteOptimizerRun.advanceAction), isTrue);
      }
      expect(run.canApply(RouteOptimizerRun.checkAction), isFalse);
      final candidates = [
        for (final r in routes(run.map))
          if (run.map.via == null || r.contains(run.map.via)) r,
      ]..sort((a, b) => costOf(run.map, a) - costOf(run.map, b));
      // Round 0 takes a dearer valid route on purpose.
      final route = round == 0
          ? candidates.firstWhere((r) => costOf(run.map, r) > run.map.optimum)
          : candidates.first;
      for (final place in route.skip(1)) {
        expect(run.apply(RouteOptimizerRun.placeAction(place)), isTrue);
      }
      expect(run.apply(RouteOptimizerRun.checkAction), isTrue);
      expect(run.correct, round != 0);
    }
    expect(run.points, 80);
  });

  test('routes cut back and never jump between unlinked places', () {
    final run = RouteOptimizerRun(RouteOptimizerDeck.practice());
    expect(run.canApply(RouteOptimizerRun.placeAction(3)), isFalse);
    expect(run.apply(RouteOptimizerRun.placeAction(1)), isTrue);
    expect(run.apply(RouteOptimizerRun.placeAction(0)), isTrue);
    expect(run.route, [0]);
    for (final place in [2, 3]) {
      expect(run.apply(RouteOptimizerRun.placeAction(place)), isTrue);
    }
    expect(run.apply(RouteOptimizerRun.checkAction), isTrue);
    expect(run.correct, isTrue);
  });
}

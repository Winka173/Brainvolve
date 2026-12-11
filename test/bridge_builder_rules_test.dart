import 'package:cognivia/games/problem_solving/bridge_builder_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Squares a straight bridge covers between two islands, computed afresh.
Set<(int, int)> span((int, int) a, (int, int) b) => {
  if (a.$1 == b.$1)
    for (
      var c = (a.$2 < b.$2 ? a.$2 : b.$2) + 1;
      c < (a.$2 > b.$2 ? a.$2 : b.$2);
      c++
    )
      (a.$1, c)
  else
    for (
      var r = (a.$1 < b.$1 ? a.$1 : b.$1) + 1;
      r < (a.$1 > b.$1 ? a.$1 : b.$1);
      r++
    )
      (r, a.$2),
};

/// Independent backtracking solver over every line of sight.
List<int>? solve(BridgeMap map) {
  final pairs = <(int, int)>[];
  for (var i = 0; i < map.islands.length; i++) {
    for (var j = i + 1; j < map.islands.length; j++) {
      final a = map.islands[i], b = map.islands[j];
      if (a.$1 != b.$1 && a.$2 != b.$2) continue;
      final s = span(a, b);
      if (s.isEmpty || map.islands.any(s.contains)) continue;
      pairs.add((i, j));
    }
  }
  expect(pairs.length, map.links.length);
  final counts = List.filled(pairs.length, 0);
  final degree = List.filled(map.islands.length, 0);
  bool joined() {
    final seen = {0}, stack = [0];
    while (stack.isNotEmpty) {
      final i = stack.removeLast();
      for (final (k, (a, b)) in pairs.indexed) {
        if (counts[k] == 0) continue;
        final o = a == i
            ? b
            : b == i
            ? a
            : -1;
        if (o >= 0 && seen.add(o)) stack.add(o);
      }
    }
    return seen.length == map.islands.length;
  }

  bool go(int k) {
    if (k == pairs.length) {
      return [
            for (var i = 0; i < degree.length; i++) degree[i] == map.needs[i],
          ].every((v) => v) &&
          joined();
    }
    final (a, b) = pairs[k];
    for (var n = 0; n <= 2; n++) {
      if (degree[a] + n > map.needs[a] || degree[b] + n > map.needs[b]) break;
      if (n > 0) {
        final mine = span(map.islands[a], map.islands[b]);
        var clash = false;
        for (var j = 0; j < k; j++) {
          if (counts[j] > 0 &&
              span(
                map.islands[pairs[j].$1],
                map.islands[pairs[j].$2],
              ).any(mine.contains)) {
            clash = true;
          }
        }
        if (clash) break;
      }
      counts[k] = n;
      degree[a] += n;
      degree[b] += n;
      if (go(k + 1)) return true;
      degree[a] -= n;
      degree[b] -= n;
    }
    counts[k] = 0;
    return false;
  }

  return go(0) ? counts : null;
}

void main() {
  test('3,000 seeded decks are solvable under the puzzle rules', () {
    for (final tier in BridgeBuilderTier.values) {
      for (var seed = 1; seed <= 1000; seed++) {
        final deck = BridgeBuilderDeck(seed: seed * 227, tier: tier);
        final repeat = BridgeBuilderDeck(seed: seed * 227, tier: tier);
        expect(deck.maps, hasLength(tier.rounds));
        for (final (index, map) in deck.maps.indexed) {
          expect(map.islands, repeat.maps[index].islands);
          expect(map.islands, hasLength(tier.islands));
          expect(map.islands.toSet(), hasLength(tier.islands));
          for (final need in map.needs) {
            expect(need, inInclusiveRange(1, 8));
          }
          final counts = solve(map);
          expect(counts, isNotNull);
          expect(map.solves(counts!), isTrue);
        }
      }
    }
  });

  test('building a solution by taps is graded linked', () {
    final deck = BridgeBuilderDeck(seed: 61, tier: BridgeBuilderTier.advanced);
    final run = BridgeBuilderRun(deck);
    for (var round = 0; round < deck.maps.length; round++) {
      if (round > 0) {
        expect(run.apply(BridgeBuilderRun.advanceAction), isTrue);
      }
      final counts = solve(run.map)!;
      for (final (k, n) in counts.indexed) {
        for (var t = 0; t < n; t++) {
          expect(run.apply(BridgeBuilderRun.linkAction(k)), isTrue);
        }
      }
      if (round == 0) {
        // Taking one bridge away leaves its islands short.
        final k = counts.indexWhere((n) => n > 0);
        for (var t = counts[k]; t < 3; t++) {
          run.apply(BridgeBuilderRun.linkAction(k));
        }
      }
      expect(run.apply(BridgeBuilderRun.checkAction), isTrue);
      expect(run.correct, round != 0);
    }
    expect(run.points, 80);
  });

  test('a bridge cannot be built across another', () {
    final map = BridgeMap(
      3,
      const [(0, 1), (2, 1), (1, 0), (1, 2)],
      const [1, 1, 1, 1],
    );
    final run = BridgeBuilderRun(BridgeBuilderDeck.practice());
    expect(map.links, hasLength(2));
    expect(map.crosses(map.links[0], map.links[1]), isTrue);
    expect(map.solves([1, 1]), isFalse);
    expect(run.apply(BridgeBuilderRun.linkAction(0)), isTrue);
    expect(run.apply(BridgeBuilderRun.linkAction(0)), isTrue);
    expect(run.apply(BridgeBuilderRun.linkAction(1)), isTrue);
    expect(run.apply(BridgeBuilderRun.checkAction), isTrue);
    expect(run.correct, isTrue);
  });
}

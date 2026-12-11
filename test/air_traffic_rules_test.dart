import 'package:cognivia/games/multitasking/air_traffic_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Independent conflict check: builds each plane's timeline as a map from
/// tick to square, then compares every pair for shared squares and swaps.
bool safe(Airspace s, List<int> holds) {
  final lines = <Map<int, (int, int)>>[];
  for (final (i, p) in s.planes.indexed) {
    final (dr, dc) = const [(-1, 0), (0, 1), (1, 0), (0, -1)][p.heading];
    final line = <int, (int, int)>{};
    var (r, c) = p.start;
    for (var t = holds[i]; r >= 0 && c >= 0 && r < s.size && c < s.size; t++) {
      line[t] = (r, c);
      r += dr;
      c += dc;
    }
    lines.add(line);
  }
  for (var a = 0; a < lines.length; a++) {
    for (var b = a + 1; b < lines.length; b++) {
      for (final t in lines[a].keys) {
        if (lines[b][t] == lines[a][t]) return false;
        if (lines[a][t] == lines[b][t - 1] &&
            lines[b][t] == lines[a][t - 1] &&
            lines[b][t] != null &&
            lines[a][t - 1] != null) {
          return false;
        }
      }
    }
  }
  return true;
}

void main() {
  test(
    '3,000 seeded decks conflict without holds and have rare safe plans',
    () {
      for (final tier in AirTrafficTier.values) {
        for (var seed = 1; seed <= 1000; seed++) {
          final deck = AirTrafficDeck(seed: seed * 179, tier: tier);
          final repeat = AirTrafficDeck(seed: seed * 179, tier: tier);
          expect(deck.spaces, hasLength(tier.rounds));
          for (final (index, s) in deck.spaces.indexed) {
            expect(
              [for (final p in s.planes) p.start],
              [for (final p in repeat.spaces[index].planes) p.start],
            );
            expect(s.planes, hasLength(tier.planes));
            expect(safe(s, List.filled(tier.planes, 0)), isFalse);
            var good = 0, all = 0;
            for (final plan in s.plans) {
              all++;
              final mine = safe(s, plan);
              expect(s.safe(plan), mine);
              if (mine) good++;
            }
            expect(good, greaterThan(0));
            expect(good * 2, lessThanOrEqualTo(all));
          }
        }
      }
    },
  );

  test('setting a safe plan by taps is graded clear', () {
    final deck = AirTrafficDeck(seed: 61, tier: AirTrafficTier.advanced);
    final run = AirTrafficRun(deck);
    for (var round = 0; round < deck.spaces.length; round++) {
      if (round > 0) expect(run.apply(AirTrafficRun.advanceAction), isTrue);
      final plan = round == 0
          ? List.filled(run.space.planes.length, 0)
          : run.space.plans.firstWhere((p) => safe(run.space, p));
      for (final (i, h) in plan.indexed) {
        while (run.holds[i] != h) {
          expect(run.apply(AirTrafficRun.holdAction(i)), isTrue);
        }
      }
      expect(run.apply(AirTrafficRun.checkAction), isTrue);
      expect(run.correct, round != 0);
    }
    expect(run.points, 75);
  });

  test('the practice crossing clears when B holds one tick', () {
    final run = AirTrafficRun(AirTrafficDeck.practice());
    expect(run.conflict?.tick, 1);
    expect(run.apply(AirTrafficRun.holdAction(1)), isTrue);
    expect(run.conflict, isNull);
    expect(run.apply(AirTrafficRun.checkAction), isTrue);
    expect(run.correct, isTrue);
  });
}

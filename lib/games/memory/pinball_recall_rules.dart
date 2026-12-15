import '../framework/seeded_random.dart';
import '../math/quick_choice.dart';

/// Pinball Recall: bumpers show on the board for a moment, then hide. A
/// ball rolls in from the edge and bounces off each bumper; pick where it
/// leaves the board.
enum PinballRecallTier {
  starter(5, 4, 2, 6, 3000),
  standard(6, 5, 3, 7, 3000),
  advanced(6, 7, 4, 8, 2500);

  const PinballRecallTier(
    this.size,
    this.bumpers,
    this.minimumBounces,
    this.rounds,
    this.showMs,
  );

  final int size;
  final int bumpers;
  final int minimumBounces;
  final int rounds;
  final int showMs;
}

/// Edges: 0 top, 1 right, 2 bottom, 3 left; an edge point is
/// `edge * 10 + index` (column for top/bottom, row for left/right).
typedef PinballPath = ({int exit, int bounces, List<int> cells});

/// Rolls a ball in from [entry]; bumpers map cell -> 0 for '/' and 1 for
/// '\'. Returns the exit edge point, the number of bounces and the cells
/// visited.
PinballPath rollBall(int n, int entry, Map<int, int> bumpers) {
  final edge = entry ~/ 10, index = entry % 10;
  var (r, c) = switch (edge) {
    0 => (0, index),
    1 => (index, n - 1),
    2 => (n - 1, index),
    _ => (index, 0),
  };
  var (dr, dc) = switch (edge) {
    0 => (1, 0),
    1 => (0, -1),
    2 => (-1, 0),
    _ => (0, 1),
  };
  var bounces = 0;
  final cells = <int>[];
  for (var steps = 0; steps < 4 * n * n; steps++) {
    final cell = r * n + c;
    cells.add(cell);
    final b = bumpers[cell];
    if (b != null) {
      bounces++;
      // '/' turns down<->left and up<->right; '\' turns down<->right.
      (dr, dc) = b == 0 ? (-dc, -dr) : (dc, dr);
    }
    final nr = r + dr, nc = c + dc;
    if (nr < 0) return (exit: 0 * 10 + c, bounces: bounces, cells: cells);
    if (nc >= n) return (exit: 1 * 10 + r, bounces: bounces, cells: cells);
    if (nr >= n) return (exit: 2 * 10 + c, bounces: bounces, cells: cells);
    if (nc < 0) return (exit: 3 * 10 + r, bounces: bounces, cells: cells);
    r = nr;
    c = nc;
  }
  throw StateError('Ball did not leave the board.');
}

final class PinballRecallDeck {
  PinballRecallDeck({required int seed, required this.tier})
    : questions = _generate(seed, tier);

  PinballRecallDeck.practice()
    : tier = PinballRecallTier.starter,
      questions = List.unmodifiable([
        _make(SeededRandom(4), PinballRecallTier.starter, 1),
      ]);

  static const gameId = 'MEM21';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final PinballRecallTier tier;
  final List<QuickQuestion> questions;

  static List<QuickQuestion> _generate(int seed, PinballRecallTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++)
        _make(random, tier, tier.minimumBounces),
    ]);
  }

  /// Data: size, show time, entry, then bumpers as `cell * 2 + kind`.
  /// Options are edge points; one is the real exit.
  static QuickQuestion _make(
    SeededRandom random,
    PinballRecallTier tier,
    int minimumBounces,
  ) {
    final n = tier.size;
    while (true) {
      final cells = List.generate(n * n, (i) => i);
      random.shuffle(cells);
      final bumpers = {
        for (final c in cells.take(tier.bumpers)) c: random.next(2),
      };
      final edge = random.next(4);
      final entry = edge * 10 + random.next(n);
      final path = rollBall(n, entry, bumpers);
      if (path.bounces < minimumBounces || path.exit == entry) continue;
      final points = [
        for (var e = 0; e < 4; e++)
          for (var i = 0; i < n; i++)
            if (e * 10 + i != entry && e * 10 + i != path.exit) e * 10 + i,
      ];
      random.shuffle(points);
      final options = [path.exit, ...points.take(3)]..sort();
      return QuickQuestion(
        [for (final o in options) '$o'],
        options.indexOf(path.exit),
        data: [
          n,
          tier.showMs,
          entry,
          for (final MapEntry(key: c, value: k) in bumpers.entries) c * 2 + k,
        ],
      );
    }
  }
}

typedef PinballRecallRun = QuickChoiceRun;

const pinballRecallScoreVersion = QuickChoiceRun.scoreVersion;

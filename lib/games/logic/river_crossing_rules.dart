import 'dart:collection';

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

typedef RiverState = ({int arrival, bool ferryAtArrival});
typedef RiverPair = (int, int);

enum RiverCrossingTier {
  starter(2, 3, 1, 7),
  standard(3, 5, 2, 7),
  advanced(4, 6, 2, 9);

  const RiverCrossingTier(
    this.rounds,
    this.passengers,
    this.seats,
    this.minimum,
  );

  final int rounds;
  final int passengers;
  final int seats;
  final int minimum;
}

final class RiverPuzzle {
  RiverPuzzle(this.tier, Iterable<RiverPair> incompatible)
    : incompatible = List.unmodifiable(incompatible);

  static const start = (arrival: 0, ferryAtArrival: false);

  final RiverCrossingTier tier;
  final List<RiverPair> incompatible;

  int get everyone => (1 << tier.passengers) - 1;
  int departure(RiverState position) =>
      position.ferryAtArrival ? position.arrival : everyone ^ position.arrival;

  bool won(RiverState position) =>
      position.arrival == everyone && position.ferryAtArrival;

  bool has(int bank, int passenger) => bank & (1 << passenger) != 0;

  RiverPair? risk(RiverState position, int cargo) {
    final unsupervised = departure(position) & ~cargo;
    return incompatible
        .where(
          (pair) => has(unsupervised, pair.$1) && has(unsupervised, pair.$2),
        )
        .firstOrNull;
  }

  RiverState? cross(RiverState position, int cargo) {
    if (cargo < 0 ||
        cargo & departure(position) != cargo ||
        _size(cargo) > tier.seats ||
        risk(position, cargo) != null) {
      return null;
    }
    return (
      arrival: position.arrival ^ cargo,
      ferryAtArrival: !position.ferryAtArrival,
    );
  }

  int? shortest([RiverState position = start]) {
    final frontier = Queue<(RiverState, int)>()..add((position, 0));
    final visited = {position};
    final loads = [
      0,
      for (var first = 0; first < tier.passengers; first++) ...[
        1 << first,
        if (tier.seats == 2)
          for (var second = first + 1; second < tier.passengers; second++)
            (1 << first) | (1 << second),
      ],
    ];
    while (frontier.isNotEmpty) {
      final (current, steps) = frontier.removeFirst();
      if (won(current)) return steps;
      for (final cargo in loads) {
        final next = cross(current, cargo);
        if (next != null && visited.add(next)) frontier.add((next, steps + 1));
      }
    }
    return null;
  }

  static int _size(int mask) {
    var count = 0;
    for (var bits = mask; bits > 0; bits &= bits - 1) {
      count++;
    }
    return count;
  }
}

final class RiverCrossingDeck {
  RiverCrossingDeck({required int seed, required RiverCrossingTier tier})
    : puzzles = _generate(seed, tier);

  RiverCrossingDeck.practice()
    : puzzles = List.unmodifiable([
        RiverPuzzle(RiverCrossingTier.starter, [(0, 1), (1, 2)]),
      ]);

  static const gameId = 'LOG16';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<RiverPuzzle> puzzles;

  // Each graph is solvable at the advertised minimum. Names are permuted per
  // round, and duplicate constraint sets are removed within a session.
  static const _layouts = {
    RiverCrossingTier.starter: [
      [(0, 1), (1, 2)],
    ],
    RiverCrossingTier.standard: [
      [(0, 3), (0, 4), (1, 2), (2, 4)],
      [(0, 4), (1, 3), (1, 4), (2, 3), (2, 4)],
      [(0, 3), (1, 3), (1, 4), (2, 3), (3, 4)],
    ],
    RiverCrossingTier.advanced: [
      [(0, 4), (0, 5), (1, 5), (2, 5), (3, 4), (4, 5)],
      [(0, 1), (0, 2), (0, 3), (0, 4), (2, 4), (4, 5)],
      [(0, 1), (1, 2), (1, 4), (1, 5), (3, 4), (4, 5)],
      [(0, 5), (1, 2), (1, 5), (2, 3), (2, 4), (2, 5), (4, 5)],
    ],
  };

  static final _variants = {
    for (final tier in RiverCrossingTier.values) tier: _buildVariants(tier),
  };

  static List<RiverPuzzle> _generate(int seed, RiverCrossingTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final choices = _variants[tier]!.toList();
    SeededRandom(seed).shuffle(choices);
    return List.unmodifiable(
      choices.take(tier.rounds).map((pairs) => RiverPuzzle(tier, pairs)),
    );
  }

  static List<List<RiverPair>> _buildVariants(RiverCrossingTier tier) {
    final variants = <String, List<RiverPair>>{};
    for (final permutation in _permutations(
      List.generate(tier.passengers, (i) => i),
    )) {
      for (final layout in _layouts[tier]!) {
        final pairs =
            layout.map((pair) {
              final a = permutation[pair.$1];
              final b = permutation[pair.$2];
              return a < b ? (a, b) : (b, a);
            }).toList()..sort(
              (a, b) => (a.$1 * tier.passengers + a.$2).compareTo(
                b.$1 * tier.passengers + b.$2,
              ),
            );
        variants.putIfAbsent(pairs.join(), () => pairs);
      }
    }
    return List.unmodifiable(variants.values);
  }

  static Iterable<List<int>> _permutations(List<int> remaining) sync* {
    if (remaining.isEmpty) {
      yield const [];
    } else {
      for (final index in Iterable.generate(remaining.length)) {
        final rest = remaining.toList();
        final picked = rest.removeAt(index);
        for (final suffix in _permutations(rest)) {
          yield [picked, ...suffix];
        }
      }
    }
  }
}

final class RiverCrossingRun implements RoundRun {
  RiverCrossingRun(this.deck);

  static const scoreVersion = 1;
  static const crossAction = '+';
  static const undoAction = 'u';
  static const advanceAction = ChoiceRun.advanceAction;

  final RiverCrossingDeck deck;
  final _path = [RiverPuzzle.start];
  var _cargo = 0;
  var _round = 0;
  var _effort = 0;
  var _points = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => puzzle.won(position);
  @override
  bool get correct => reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (_points / roundCount).round();

  RiverPuzzle get puzzle => deck.puzzles[round];
  RiverState get position => _path.last;
  RiverPair? get unsafePair => puzzle.risk(position, _cargo);
  int get effort => _effort;
  int get roundPoints =>
      reviewing ? (100 * puzzle.tier.minimum / effort).round() : 0;
  bool aboard(int passenger) => puzzle.has(_cargo, passenger);

  static String toggle(int passenger) => passenger.toString();

  int? _passenger(String action) {
    final index = int.tryParse(action);
    return index != null &&
            index >= 0 &&
            index < puzzle.tier.passengers &&
            toggle(index) == action
        ? index
        : null;
  }

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == crossAction) return puzzle.cross(position, _cargo) != null;
    if (action == undoAction) return _path.length > 1;
    final index = _passenger(action);
    return index != null &&
        puzzle.has(puzzle.departure(position), index) &&
        (aboard(index) || RiverPuzzle._size(_cargo) < puzzle.tier.seats);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _path
          ..clear()
          ..add(RiverPuzzle.start);
        _cargo = 0;
        _effort = 0;
      case crossAction:
        _path.add(puzzle.cross(position, _cargo)!);
        _cargo = 0;
        _effort++;
        if (reviewing) _points += roundPoints;
      case undoAction:
        _path.removeLast();
        _cargo = 0;
      default:
        _cargo ^= 1 << _passenger(action)!;
    }
    return true;
  }
}

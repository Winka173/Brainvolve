import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum OrderPuzzleTier {
  starter(4, 4, 5),
  standard(5, 5, 9),
  advanced(6, 6, 14);

  const OrderPuzzleTier(this.rounds, this.items, this.maxAccepted);

  final int rounds;
  final int items;
  final int maxAccepted;
}

typedef OrderClue = ({int before, int after});

final class OrderPuzzle {
  const OrderPuzzle._(this.start, this.clues, this.example, this.accepted);

  final List<int> start;
  final List<OrderClue> clues;
  final List<int> example;
  final int accepted;

  bool satisfies(List<int> order, OrderClue clue) =>
      order.indexOf(clue.before) < order.indexOf(clue.after);

  int matched(List<int> order) =>
      clues.where((clue) => satisfies(order, clue)).length;

  static int countAccepted(int items, Iterable<OrderClue> clues) {
    final prerequisites = List.filled(items, 0);
    for (final clue in clues) {
      prerequisites[clue.after] |= 1 << clue.before;
    }
    final possibilities = List.filled(1 << items, 0);
    possibilities[0] = 1;
    for (var mask = 0; mask < possibilities.length - 1; mask++) {
      if (possibilities[mask] == 0) continue;
      for (var item = 0; item < items; item++) {
        final bit = 1 << item;
        if ((mask & bit) == 0 &&
            (mask & prerequisites[item]) == prerequisites[item]) {
          possibilities[mask | bit] += possibilities[mask];
        }
      }
    }
    return possibilities.last;
  }
}

final class OrderPuzzleDeck {
  OrderPuzzleDeck({required int seed, required OrderPuzzleTier tier})
    : puzzles = _generate(seed, tier);

  const OrderPuzzleDeck.practice()
    : puzzles = const [
        OrderPuzzle._(
          [2, 1, 0, 3],
          [(before: 0, after: 2), (before: 1, after: 2), (before: 2, after: 3)],
          [0, 1, 2, 3],
          2,
        ),
      ];

  static const gameId = 'LOG10';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<OrderPuzzle> puzzles;

  static List<OrderPuzzle> _generate(int seed, OrderPuzzleTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List<OrderPuzzle>.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _puzzle(random, tier),
    ]);
  }

  static OrderPuzzle _puzzle(SeededRandom random, OrderPuzzleTier tier) {
    final example = List.generate(tier.items, (item) => item);
    random.shuffle(example);
    final free = random.next(tier.items - 1);
    // Keeping an adjacent pair incomparable allows two orders in every puzzle.
    final unused = [
      for (var from = 0; from < example.length - 1; from++)
        for (var to = from + 1; to < example.length; to++)
          if (from != free || to != free + 1)
            (before: example[from], after: example[to]),
    ];
    random.shuffle(unused);
    var remaining = OrderPuzzle.countAccepted(tier.items, const []);
    final clues = <OrderClue>[];
    while (remaining > tier.maxAccepted) {
      final goal = (remaining / 2).ceil();
      OrderClue? best;
      var bestCount = remaining;
      for (final candidate in unused) {
        final count = OrderPuzzle.countAccepted(tier.items, [
          ...clues,
          candidate,
        ]);
        if (count < remaining &&
            (best == null || (count - goal).abs() < (bestCount - goal).abs())) {
          best = candidate;
          bestCount = count;
        }
        if (count == goal) break;
      }
      if (best == null) {
        throw StateError('No precedence clue reduces the candidate orders.');
      }
      clues.add(best);
      unused.remove(best);
      remaining = bestCount;
    }
    for (final clue in clues.reversed.toList()) {
      final without = clues.where((item) => item != clue);
      if (OrderPuzzle.countAccepted(tier.items, without) == remaining) {
        clues.remove(clue);
      }
    }
    final start = [...example];
    random.shuffle(start);
    if (clues.every(
      (clue) => start.indexOf(clue.before) < start.indexOf(clue.after),
    )) {
      final pair = clues.first;
      final first = start.indexOf(pair.before);
      final last = start.indexOf(pair.after);
      start[first] = pair.after;
      start[last] = pair.before;
    }
    return OrderPuzzle._(
      List.unmodifiable(start),
      List.unmodifiable(clues),
      List.unmodifiable(example),
      remaining,
    );
  }
}

final class OrderPuzzleRun implements RoundRun {
  OrderPuzzleRun(this.deck) : _order = [...deck.puzzles.first.start];

  static const scoreVersion = 1;
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final OrderPuzzleDeck deck;
  final List<int> _order;
  var _round = 0;
  var _hits = 0;
  var _reviewing = false;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && roundHits == puzzle.clues.length;
  @override
  int get points => (100 * hits / opportunities).round();

  OrderPuzzle get puzzle => deck.puzzles[_round];
  List<int> get order => List.unmodifiable(_order);
  int get hits => _hits;
  int get opportunities =>
      deck.puzzles.fold(0, (sum, value) => sum + value.clues.length);
  int get roundHits => puzzle.matched(_order);

  static String move(int index, {required bool up}) =>
      String.fromCharCode((up ? 97 : 65) + index);

  (int, int)? _swap(String action) {
    if (action.length != 1) return null;
    final value = action.codeUnitAt(0);
    final up = value >= 97;
    final index = value - (up ? 97 : 65);
    final next = index + (up ? -1 : 1);
    return index >= 0 &&
            index < _order.length &&
            next >= 0 &&
            next < _order.length
        ? (index, next)
        : null;
  }

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    return action == gradeAction || _swap(action) != null;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case gradeAction:
        _hits += roundHits;
        _reviewing = true;
      case advanceAction:
        _round++;
        _reviewing = false;
        _order
          ..clear()
          ..addAll(puzzle.start);
      default:
        final (first, second) = _swap(action)!;
        final moved = _order[first];
        _order[first] = _order[second];
        _order[second] = moved;
    }
    return true;
  }
}

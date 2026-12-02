import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum NumberBalanceTier {
  starter(4, 5, 14, 1),
  standard(5, 6, 24, 2),
  advanced(6, 7, 36, 3);

  const NumberBalanceTier(this.rounds, this.tiles, this.maxTile, this.factor);
  final int rounds;
  final int tiles;
  final int maxTile;
  final int factor;
}

typedef BalancePair = ({int left, int right});

final class BalanceExpression {
  const BalanceExpression(this.base, this.coefficient);

  final int base;
  final int coefficient;

  int valueFor(int tile) => base + coefficient * tile;
}

final class NumberBalancePuzzle {
  NumberBalancePuzzle({
    required this.left,
    required this.right,
    required Iterable<int> tiles,
    required this.solution,
  }) : tiles = List.unmodifiable(tiles);

  final BalanceExpression left;
  final BalanceExpression right;
  final List<int> tiles;
  final BalancePair solution;
}

final class NumberBalanceDeck {
  NumberBalanceDeck({required int seed, required NumberBalanceTier tier})
    : puzzles = _generate(seed, tier);

  NumberBalanceDeck.practice()
    : puzzles = List.unmodifiable([
        NumberBalancePuzzle(
          left: const BalanceExpression(8, 1),
          right: const BalanceExpression(2, 2),
          tiles: const [3, 4, 5, 9, 10],
          solution: (left: 1, right: 2),
        ),
      ]);

  static const gameId = 'MAT05';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<NumberBalancePuzzle> puzzles;

  static List<NumberBalancePuzzle> _generate(int seed, NumberBalanceTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final firstSign = random.next(2);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _puzzle(random, tier, round % 2 == firstSign),
    ]);
  }

  static NumberBalancePuzzle _puzzle(
    SeededRandom random,
    NumberBalanceTier tier,
    bool alternate,
  ) {
    final candidates = List.generate(tier.maxTile, (index) => index + 1);
    random.shuffle(candidates);
    final tiles = candidates.take(tier.tiles).toList();
    final negative = tier != NumberBalanceTier.starter && alternate;
    final sign = negative ? -1 : 1;
    final a = tier.factor == 1 || alternate ? tier.factor : tier.factor - 1;
    final b = tier.factor == 1 || !alternate ? tier.factor : tier.factor - 1;
    final shifts = <int, BalancePair?>{};
    for (final (left, first) in tiles.indexed) {
      for (final (right, second) in tiles.indexed) {
        if (left == right) continue;
        final change = sign * (a * first - b * second);
        // A repeated delta proves the pair is ambiguous.
        shifts[change] = shifts.containsKey(change)
            ? null
            : (left: left, right: right);
      }
    }
    // The extreme delta from opposite endpoints is unique for same-signed slopes.
    final unique = shifts.entries
        .where((entry) => entry.value != null)
        .toList();
    final selection = unique[random.next(unique.length)];
    final base =
        10 +
        random.next(20) +
        selection.key.abs() +
        (negative ? tier.factor * tier.maxTile : 0);
    return NumberBalancePuzzle(
      left: BalanceExpression(base, a * sign),
      right: BalanceExpression(base + selection.key, b * sign),
      tiles: tiles,
      solution: selection.value!,
    );
  }
}

enum BalanceSide { left, right }

final class NumberBalanceRun implements RoundRun {
  NumberBalanceRun(this.deck);

  static const scoreVersion = 1;
  static const leftAction = 'L';
  static const rightAction = 'R';
  static const clearAction = 'x';
  static const checkAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;
  static String tileAction(int tile) => '$tile';

  final NumberBalanceDeck deck;
  var _round = 0;
  var _hits = 0;
  var _side = BalanceSide.left;
  var _reviewing = false;
  int? _left;
  int? _right;

  NumberBalancePuzzle get puzzle => deck.puzzles[round];
  BalanceSide get side => _side;
  int? get left => _left;
  int? get right => _right;
  int get hits => _hits;
  int? get leftTotal =>
      left == null ? null : puzzle.left.valueFor(puzzle.tiles[left!]);
  int? get rightTotal =>
      right == null ? null : puzzle.right.valueFor(puzzle.tiles[right!]);

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && leftTotal == rightTotal;
  @override
  int get points => (100 * hits / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    final current = side == BalanceSide.left ? left : right;
    final candidate = int.tryParse(action);
    return switch (action) {
      leftAction => side != BalanceSide.left,
      rightAction => side != BalanceSide.right,
      clearAction => current != null,
      checkAction => left != null && right != null,
      _ =>
        candidate != null &&
            candidate >= 0 &&
            candidate < puzzle.tiles.length &&
            candidate != current &&
            tileAction(candidate) == action,
    };
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _side = BalanceSide.left;
        _left = null;
        _right = null;
        _reviewing = false;
      case leftAction:
        _side = BalanceSide.left;
      case rightAction:
        _side = BalanceSide.right;
      case clearAction:
        if (side == BalanceSide.left) {
          _left = null;
        } else {
          _right = null;
        }
      case checkAction:
        _reviewing = true;
        if (correct) _hits++;
      default:
        final index = int.parse(action);
        if (side == BalanceSide.left) {
          _left = index;
          if (_right == index) _right = null;
          _side = BalanceSide.right;
        } else {
          _right = index;
          if (_left == index) _left = null;
          if (_left == null) _side = BalanceSide.left;
        }
    }
    return true;
  }
}

import '../framework/seeded_random.dart';
import '../framework/timed_choice.dart';

export '../framework/timed_choice.dart' show TimedChoiceMode, TimedChoiceRun;

enum NumberRushTier {
  starter(
    blocks: 2,
    items: 12,
    low: 1,
    high: 50,
    windowMs: 3200,
    criteria: [
      RushCriterion(CriterionKind.even),
      RushCriterion(CriterionKind.multiple, 5),
    ],
  ),
  standard(
    blocks: 3,
    items: 16,
    low: 1,
    high: 99,
    windowMs: 2800,
    criteria: [
      RushCriterion(CriterionKind.multiple, 3),
      RushCriterion(CriterionKind.multiple, 7),
      RushCriterion(CriterionKind.prime),
    ],
  ),
  advanced(
    blocks: 3,
    items: 16,
    low: 10,
    high: 199,
    windowMs: 2600,
    criteria: [
      RushCriterion(CriterionKind.prime),
      RushCriterion(CriterionKind.square),
      RushCriterion(CriterionKind.multiple, 9),
    ],
  );

  const NumberRushTier({
    required this.blocks,
    required this.items,
    required this.low,
    required this.high,
    required this.windowMs,
    required this.criteria,
  });

  final int blocks;
  final int items;
  final int low;
  final int high;
  final int windowMs;
  final List<RushCriterion> criteria;
}

enum CriterionKind { even, multiple, prime, square }

final class RushCriterion {
  const RushCriterion(this.kind, [this.value = 0]);

  final CriterionKind kind;
  final int value;

  bool holds(int n) => switch (kind) {
    CriterionKind.even => n.isEven,
    CriterionKind.multiple => n % value == 0,
    CriterionKind.prime => _prime(n),
    CriterionKind.square => _square(n),
  };

  static bool _prime(int n) {
    if (n < 2) return false;
    for (var d = 2; d * d <= n; d++) {
      if (n % d == 0) return false;
    }
    return true;
  }

  static bool _square(int n) {
    var root = 0;
    while (root * root < n) {
      root++;
    }
    return root * root == n;
  }
}

/// Four numbers, exactly one of which meets the criterion.
final class RushField implements TimedTrial {
  RushField(Iterable<int> numbers, this.criterion, this.windowMs)
    : numbers = List.unmodifiable(numbers);

  final List<int> numbers;
  final RushCriterion criterion;
  @override
  final int windowMs;

  static const size = 4;

  @override
  int get optionCount => size;
  @override
  int get answerIndex => numbers.indexWhere(criterion.holds);
}

final class NumberRushDeck {
  NumberRushDeck({required int seed, required NumberRushTier tier})
    : blocks = _generate(seed, tier);

  NumberRushDeck.practice()
    : blocks = List.unmodifiable([
        [
          for (final numbers in const [
            [7, 12, 15, 21],
            [9, 13, 5, 30],
            [44, 3, 17, 25],
          ])
            RushField(numbers, const RushCriterion(CriterionKind.even), 5000),
        ],
      ]);

  static const gameId = 'SPD08';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<List<RushField>> blocks;

  static List<List<RushField>> _generate(int seed, NumberRushTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final criteria = [...tier.criteria];
    random.shuffle(criteria);
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++)
        List<RushField>.unmodifiable(
          _block(random, tier, criteria[block % criteria.length]),
        ),
    ]);
  }

  static List<RushField> _block(
    SeededRandom random,
    NumberRushTier tier,
    RushCriterion criterion,
  ) {
    final yes = <int>[];
    final no = <int>[];
    for (var n = tier.low; n <= tier.high; n++) {
      (criterion.holds(n) ? yes : no).add(n);
    }
    return [
      for (final position in balancedOrder(random, tier.items, RushField.size))
        () {
          final field = <int>[];
          while (field.length < RushField.size - 1) {
            final value = no[random.next(no.length)];
            if (!field.contains(value)) field.add(value);
          }
          field.insert(position, yes[random.next(yes.length)]);
          return RushField(field, criterion, tier.windowMs);
        }(),
    ];
  }
}

final class NumberRushRun extends TimedChoiceRun<RushField> {
  NumberRushRun(this.deck, TimedChoiceMode mode) : super(deck.blocks, mode);

  static const scoreVersion = 1;
  static const showAction = TimedChoiceRun.showAction;
  static const expireAction = TimedChoiceRun.expireAction;
  static const advanceAction = TimedChoiceRun.advanceAction;
  static String answerAction(int index) => TimedChoiceRun.answerAction(index);

  final NumberRushDeck deck;
}

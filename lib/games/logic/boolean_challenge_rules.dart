import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum BooleanOperator { and, or, xor, implies }

sealed class BooleanExpression {
  const BooleanExpression();

  bool evaluate(int assignment);
}

final class BooleanVariable extends BooleanExpression {
  const BooleanVariable(this.index);

  final int index;

  @override
  bool evaluate(int assignment) => (assignment & (1 << index)) != 0;
}

final class BooleanNot extends BooleanExpression {
  const BooleanNot(this.child);

  final BooleanExpression child;

  @override
  bool evaluate(int assignment) => !child.evaluate(assignment);
}

final class BooleanOperation extends BooleanExpression {
  const BooleanOperation(this.operator, this.left, this.right);

  final BooleanOperator operator;
  final BooleanExpression left;
  final BooleanExpression right;

  @override
  bool evaluate(int assignment) {
    final a = left.evaluate(assignment);
    final b = right.evaluate(assignment);
    return switch (operator) {
      BooleanOperator.and => a && b,
      BooleanOperator.or => a || b,
      BooleanOperator.xor => a != b,
      BooleanOperator.implies => !a || b,
    };
  }
}

enum BooleanChallengeTier {
  starter(6, 3, [BooleanOperator.and, BooleanOperator.or]),
  standard(8, 4, [
    BooleanOperator.and,
    BooleanOperator.or,
    BooleanOperator.xor,
  ]),
  advanced(10, 5, BooleanOperator.values);

  const BooleanChallengeTier(this.rounds, this.variables, this.operators);

  final int rounds;
  final int variables;
  final List<BooleanOperator> operators;
}

final class BooleanChallengePuzzle implements ChoiceQuestion {
  const BooleanChallengePuzzle._(
    this.expression,
    this.variables,
    this.assignment,
  );

  final BooleanExpression expression;
  final int variables;
  final int assignment;

  @override
  int get optionCount => 2;
  @override
  int get answerIndex => expression.evaluate(assignment) ? 0 : 1;
}

final class BooleanChallengeDeck {
  BooleanChallengeDeck({required int seed, required BooleanChallengeTier tier})
    : puzzles = _generate(seed, tier);

  const BooleanChallengeDeck.practice()
    : puzzles = const [
        BooleanChallengePuzzle._(
          BooleanOperation(
            BooleanOperator.and,
            BooleanVariable(0),
            BooleanNot(BooleanVariable(1)),
          ),
          2,
          1,
        ),
      ];

  static const gameId = 'LOG12';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<BooleanChallengePuzzle> puzzles;

  static List<BooleanChallengePuzzle> _generate(
    int seed,
    BooleanChallengeTier tier,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final outcomes = List.generate(tier.rounds, (index) => index.isEven);
    random.shuffle(outcomes);
    return List<BooleanChallengePuzzle>.unmodifiable([
      for (final (index, expected) in outcomes.indexed)
        _puzzle(random, tier, expected, index),
    ]);
  }

  static BooleanChallengePuzzle _puzzle(
    SeededRandom random,
    BooleanChallengeTier tier,
    bool expected,
    int index,
  ) {
    final indices = List.generate(tier.variables, (index) => index);
    random.shuffle(indices);
    final split = 1 + random.next(indices.length - 1);
    final combination = BooleanOperation(
      tier.operators[index % tier.operators.length],
      _part(random, tier, indices.take(split).toList()),
      _part(random, tier, indices.skip(split).toList()),
    );
    final expression =
        tier == BooleanChallengeTier.advanced && random.next(3) == 0
        ? BooleanNot(combination)
        : combination;
    final possible = [
      for (var assignment = 0; assignment < 1 << tier.variables; assignment++)
        if (expression.evaluate(assignment) == expected) assignment,
    ];
    return BooleanChallengePuzzle._(
      expression,
      tier.variables,
      possible[random.next(possible.length)],
    );
  }

  static BooleanExpression _part(
    SeededRandom random,
    BooleanChallengeTier tier,
    List<int> indices,
  ) {
    final BooleanExpression raw;
    if (indices.length == 1) {
      raw = BooleanVariable(indices.single);
    } else {
      final split = 1 + random.next(indices.length - 1);
      raw = BooleanOperation(
        tier.operators[random.next(tier.operators.length)],
        _part(random, tier, indices.take(split).toList()),
        _part(random, tier, indices.skip(split).toList()),
      );
    }
    final frequency = tier == BooleanChallengeTier.starter ? 5 : 3;
    return random.next(frequency) == 0 ? BooleanNot(raw) : raw;
  }
}

final class BooleanChallengeRun extends ChoiceRun<BooleanChallengePuzzle> {
  BooleanChallengeRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  final BooleanChallengeDeck deck;
}

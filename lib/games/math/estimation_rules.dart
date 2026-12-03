import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'equation_builder_rules.dart' show EquationOperator;
import 'exact_fraction.dart';

enum EstimationTier {
  starter(6, 4, 2),
  standard(8, 5, 3),
  advanced(10, 6, 4);

  const EstimationTier(this.rounds, this.choices, this.operations);
  final int rounds;
  final int choices;
  final int operations;
}

final class EstimateQuestion {
  EstimateQuestion(
    this.operation,
    this.left,
    this.right,
    this.unit,
    Iterable<int> options,
  ) : options = List.unmodifiable(options);

  final EquationOperator operation;
  final int left;
  final int right;
  final int unit;
  final List<int> options;

  ExactFraction get exact {
    final (n, d) = _ratio(operation, left, right);
    return ExactFraction(n, d);
  }

  int get answerIndex {
    final (n, d) = _ratio(operation, left, right);
    var nearest = 0;
    for (var index = 1; index < options.length; index++) {
      if ((options[index] * d - n).abs() < (options[nearest] * d - n).abs()) {
        nearest = index;
      }
    }
    return nearest;
  }
}

(int, int) _ratio(EquationOperator op, int a, int b) => switch (op) {
  EquationOperator.add => (a + b, 1),
  EquationOperator.subtract => (a - b, 1),
  EquationOperator.multiply => (a * b, 1),
  EquationOperator.divide => (a, b),
};

final class EstimationDeck {
  EstimationDeck({required int seed, required EstimationTier tier})
    : questions = _generate(seed, tier);

  EstimationDeck.practice()
    : questions = List.unmodifiable([
        EstimateQuestion(EquationOperator.add, 286, 426, 100, const [
          900,
          600,
          700,
          800,
        ]),
        EstimateQuestion(EquationOperator.multiply, 47, 89, 100, const [
          4100,
          4200,
          4400,
          4300,
        ]),
      ]);

  static const gameId = 'MAT11';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<EstimateQuestion> questions;

  static List<EstimateQuestion> _generate(int seed, EstimationTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final ops = [
      for (var index = 0; index < tier.rounds; index++)
        EquationOperator.values[index % tier.operations],
    ];
    random.shuffle(ops);
    return List.unmodifiable([
      for (final (index, op) in ops.indexed) _question(random, tier, op, index),
    ]);
  }

  static EstimateQuestion _question(
    SeededRandom random,
    EstimationTier tier,
    EquationOperator op,
    int index,
  ) {
    final (left, right) = _operands(random, tier, op, index);
    final (n, d) = _ratio(op, left, right);
    final magnitude = n ~/ d;
    final unit = switch (tier) {
      EstimationTier.starter => 100,
      EstimationTier.standard => magnitude < 12000 ? 500 : 1000,
      EstimationTier.advanced => magnitude < 100000 ? 100 : 1000,
    };
    final interval = d * unit;
    final upward = 2 * (n % interval) >= interval;
    final center = (n ~/ interval + (upward ? 1 : 0)) * unit;
    final midpoint = 2 * (n % interval) == interval;
    final offsets = [
      for (var distance = 1; distance <= tier.choices - 2; distance++) ...[
        if ((!midpoint || distance != 1) && center - distance * unit > 0)
          -distance,
        distance,
      ],
    ];
    final lower = offsets.firstWhere((offset) => offset < 0);
    offsets.remove(lower);
    offsets.remove(1);
    random.shuffle(offsets);
    final options = [
      center,
      center + lower * unit,
      center + unit,
      ...offsets.take(tier.choices - 3).map((offset) => center + offset * unit),
    ];
    random.shuffle(options);
    return EstimateQuestion(op, left, right, unit, options);
  }

  static (int, int) _operands(
    SeededRandom random,
    EstimationTier tier,
    EquationOperator op,
    int index,
  ) {
    final magnitude = switch (tier) {
      EstimationTier.starter => 600,
      EstimationTier.standard => 15000,
      EstimationTier.advanced => 55000,
    };
    switch (op) {
      case EquationOperator.add || EquationOperator.subtract:
        final first = magnitude + 29 * index + random.next(29);
        final second = 205 + random.next(magnitude);
        return (
          op == EquationOperator.subtract ? first + second : first,
          second,
        );
      case EquationOperator.multiply:
        return (
          63 + 31 * index + random.next(31),
          19 + random.next(tier == EstimationTier.advanced ? 173 : 69),
        );
      case EquationOperator.divide:
        final divisor = 24 + random.next(51);
        final estimate = 11935 + 1303 * index + random.next(1303);
        return (estimate * divisor + 1 + random.next(divisor - 1), divisor);
    }
  }
}

final class EstimationRun implements RoundRun {
  EstimationRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  final EstimationDeck deck;
  var _round = 0;
  var _hits = 0;
  int? _selected;

  EstimateQuestion get question => deck.questions[round];
  int? get selected => _selected;
  int get hits => _hits;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.questions.length;
  @override
  bool get reviewing => _selected != null;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => _selected == question.answerIndex;
  @override
  int get points => (100 * hits / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    final index = int.tryParse(action);
    return index != null &&
        '$index' == action &&
        index >= 0 &&
        index < question.options.length;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (action == advanceAction) {
      _round++;
      _selected = null;
    } else {
      _selected = int.parse(action);
      if (correct) _hits++;
    }
    return true;
  }
}

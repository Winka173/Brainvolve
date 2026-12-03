import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'equation_builder_rules.dart' show EquationOperator;

enum MentalArithmeticTier {
  starter(6, 3, 16),
  standard(8, 4, 35),
  advanced(10, 5, 58);

  const MentalArithmeticTier(this.rounds, this.steps, this.maxOpening);

  final int rounds;
  final int steps;
  final int maxOpening;
}

typedef MentalStep = ({EquationOperator operation, int operand});

final class MentalChain {
  MentalChain(this.opening, Iterable<MentalStep> steps)
    : steps = List.unmodifiable(steps);

  final int opening;
  final List<MentalStep> steps;

  List<int> get totals {
    var value = opening;
    return [for (final step in steps) value = evaluate(value, step)];
  }

  int get answer => steps.fold(opening, evaluate);

  static int evaluate(int value, MentalStep step) => switch (step.operation) {
    EquationOperator.add => value + step.operand,
    EquationOperator.subtract => value - step.operand,
    EquationOperator.multiply => value * step.operand,
    EquationOperator.divide => value ~/ step.operand,
  };
}

final class MentalArithmeticDeck {
  MentalArithmeticDeck({required int seed, required MentalArithmeticTier tier})
    : tier = tier,
      chains = _generate(seed, tier);

  MentalArithmeticDeck.practice()
    : tier = MentalArithmeticTier.advanced,
      chains = List.unmodifiable([
        MentalChain(7, const [
          (operation: EquationOperator.add, operand: 5),
          (operation: EquationOperator.multiply, operand: 3),
          (operation: EquationOperator.divide, operand: 2),
        ]),
        MentalChain(-3, const [
          (operation: EquationOperator.subtract, operand: 5),
          (operation: EquationOperator.multiply, operand: 2),
          (operation: EquationOperator.add, operand: 3),
        ]),
      ]);

  static const gameId = 'MAT13';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final MentalArithmeticTier tier;
  final List<MentalChain> chains;

  static List<MentalChain> _generate(int seed, MentalArithmeticTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final parity = random.next(2);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _chain(random, tier, round, parity),
    ]);
  }

  static MentalChain _chain(
    SeededRandom random,
    MentalArithmeticTier tier,
    int round,
    int parity,
  ) {
    final signed = tier == MentalArithmeticTier.advanced && round % 2 == parity;
    final start = 7 + round + random.next(tier.maxOpening - 6 - round);
    final opening = signed ? -start : start;
    final scale = 2 + random.next(tier == MentalArithmeticTier.starter ? 3 : 5);
    if (tier == MentalArithmeticTier.starter) {
      final add = (
        operation: EquationOperator.add,
        operand: 2 + random.next(9),
      );
      final subtract = (
        operation: EquationOperator.subtract,
        operand: 1 + random.next(start - 1),
      );
      final steps = [
        add,
        subtract,
        (operation: EquationOperator.multiply, operand: scale),
      ];
      random.shuffle(steps);
      return MentalChain(opening, steps);
    }
    final divisor = 2 + random.next(4);
    final multiply = (
      operation: EquationOperator.multiply,
      operand: scale * divisor,
    );
    final divide = (operation: EquationOperator.divide, operand: divisor);
    final toward = (
      operation: signed ? EquationOperator.add : EquationOperator.subtract,
      operand: 1 + random.next(start - 1),
    );
    final away = (
      operation: signed ? EquationOperator.subtract : EquationOperator.add,
      operand: 2 + random.next(13),
    );
    final groups = [
      [multiply, divide],
      [toward],
      [away],
      if (tier == MentalArithmeticTier.advanced)
        [(operation: EquationOperator.multiply, operand: 2 + random.next(3))],
    ];
    random.shuffle(groups);
    return MentalChain(opening, groups.expand((group) => group));
  }
}

enum MentalArithmeticPhase { ready, cue, answer, review }

final class MentalArithmeticRun implements RoundRun {
  MentalArithmeticRun(this.deck);

  static const scoreVersion = 1;
  static const nextCueAction = '>';
  static const negativeAction = '~';
  static const eraseAction = 'x';
  static const checkAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final MentalArithmeticDeck deck;
  var _round = 0;
  var _index = 0;
  var _phase = MentalArithmeticPhase.ready;
  var _hits = 0;
  var _digits = '';
  var _negative = false;

  MentalChain get chain => deck.chains[round];
  MentalArithmeticPhase get phase => _phase;
  int get index => _index;
  int get hits => _hits;
  String get draft => _negative && _digits != '0' ? '−$_digits' : _digits;
  bool get allowNegative => deck.tier == MentalArithmeticTier.advanced;

  int? get submitted {
    final parsed = int.tryParse(_digits);
    return parsed != null && _negative ? -parsed : parsed;
  }

  @override
  int get round => _round;
  @override
  int get roundCount => deck.chains.length;
  @override
  bool get reviewing => phase == MentalArithmeticPhase.review;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && submitted == chain.answer;
  @override
  int get points => (100 * hits / roundCount).round();

  @override
  bool canApply(String action) => switch (phase) {
    MentalArithmeticPhase.ready ||
    MentalArithmeticPhase.cue => action == nextCueAction,
    MentalArithmeticPhase.review => action == advanceAction && !complete,
    MentalArithmeticPhase.answer => switch (action) {
      negativeAction => allowNegative,
      eraseAction => _digits.isNotEmpty || _negative,
      checkAction => _digits.isNotEmpty,
      _ =>
        action.length == 1 &&
            action.codeUnitAt(0) >= 48 &&
            action.codeUnitAt(0) <= 57 &&
            _digits.length < 4 &&
            _digits != '0',
    },
  };

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case nextCueAction:
        if (phase == MentalArithmeticPhase.ready) {
          _phase = MentalArithmeticPhase.cue;
        } else if (index + 1 == chain.steps.length) {
          _phase = MentalArithmeticPhase.answer;
        } else {
          _index++;
        }
      case advanceAction:
        _round++;
        _index = 0;
        _phase = MentalArithmeticPhase.ready;
        _digits = '';
        _negative = false;
      case negativeAction:
        _negative = !_negative;
      case eraseAction:
        if (_digits.isEmpty) {
          _negative = false;
        } else {
          _digits = _digits.substring(0, _digits.length - 1);
        }
      case checkAction:
        _phase = MentalArithmeticPhase.review;
        if (correct) _hits++;
      default:
        _digits += action;
    }
    return true;
  }
}

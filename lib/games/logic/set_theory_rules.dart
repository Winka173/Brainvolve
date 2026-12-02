import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum SetOperator { union, intersection, difference, symmetricDifference }

sealed class SetExpression {
  const SetExpression();
  int evaluate(List<int> sets, int universe);
}

final class SetReference extends SetExpression {
  const SetReference(this.index);

  final int index;

  @override
  int evaluate(List<int> sets, int universe) => sets[index];
}

final class SetComplement extends SetExpression {
  const SetComplement(this.child);

  final SetExpression child;

  @override
  int evaluate(List<int> sets, int universe) =>
      universe ^ child.evaluate(sets, universe);
}

final class SetOperation extends SetExpression {
  const SetOperation(this.operator, this.left, this.right);

  final SetOperator operator;
  final SetExpression left;
  final SetExpression right;

  @override
  int evaluate(List<int> sets, int universe) {
    final a = left.evaluate(sets, universe);
    final b = right.evaluate(sets, universe);
    return switch (operator) {
      SetOperator.union => a | b,
      SetOperator.intersection => a & b,
      SetOperator.difference => a & ~b,
      SetOperator.symmetricDifference => a ^ b,
    };
  }
}

enum SetTheoryTier {
  starter(6, 8, 2),
  standard(8, 10, 3),
  advanced(10, 12, 3);

  const SetTheoryTier(this.rounds, this.elements, this.sets);

  final int rounds;
  final int elements;
  final int sets;
}

final class SetTheoryPuzzle {
  const SetTheoryPuzzle._(this.elements, this.sets, this.expression);

  final int elements;
  final List<int> sets;
  final SetExpression expression;

  int get target => expression.evaluate(sets, (1 << elements) - 1);

  static bool has(int mask, int element) => mask & (1 << (element - 1)) != 0;

  List<int> members(int mask) => [
    for (var element = 1; element <= elements; element++)
      if (has(mask, element)) element,
  ];
}

final class SetTheoryDeck {
  SetTheoryDeck({required int seed, required SetTheoryTier tier})
    : puzzles = _generate(seed, tier);

  const SetTheoryDeck.practice()
    : puzzles = const [
        SetTheoryPuzzle._(
          8,
          [0x55, 0xc6],
          SetOperation(
            SetOperator.intersection,
            SetReference(0),
            SetReference(1),
          ),
        ),
      ];

  static const gameId = 'LOG14';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<SetTheoryPuzzle> puzzles;

  static List<SetTheoryPuzzle> _generate(int seed, SetTheoryTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final operators = tier == SetTheoryTier.advanced
        ? SetOperator.values
        : SetOperator.values.take(3).toList();
    final schedule = List.generate(
      tier.rounds,
      (index) => operators[index % operators.length],
    );
    random.shuffle(schedule);
    return List.unmodifiable([
      for (final (index, operator) in schedule.indexed)
        _puzzle(random, tier, operator, index),
    ]);
  }

  static SetTheoryPuzzle _puzzle(
    SeededRandom random,
    SetTheoryTier tier,
    SetOperator operation,
    int round,
  ) {
    final signatureCount = 1 << tier.sets;
    final signatures = List.generate(
      tier.elements,
      (slot) => slot < signatureCount ? slot : random.next(signatureCount),
    );
    random.shuffle(signatures);
    final sets = List.generate(tier.sets, (index) {
      var mask = 0;
      for (final (element, signature) in signatures.indexed) {
        if (signature & (1 << index) != 0) mask |= 1 << element;
      }
      return mask;
    });
    final names = List.generate(tier.sets, SetReference.new);
    random.shuffle(names);
    final pair = SetOperation(operation, names[0], names[1]);
    final nested = switch (tier) {
      SetTheoryTier.starter => pair,
      SetTheoryTier.standard =>
        round.isEven
            ? SetOperation(SetOperator.intersection, pair, names[2])
            : SetOperation(SetOperator.union, names[2], pair),
      SetTheoryTier.advanced => switch (round % 3) {
        0 => SetComplement(
          SetOperation(SetOperator.difference, pair, names[2]),
        ),
        1 => SetOperation(
          SetOperator.symmetricDifference,
          pair,
          SetComplement(names[2]),
        ),
        _ => SetOperation(
          SetOperator.intersection,
          SetComplement(pair),
          names[2],
        ),
      },
    };
    return SetTheoryPuzzle._(tier.elements, List.unmodifiable(sets), nested);
  }
}

final class SetTheoryRun implements RoundRun {
  SetTheoryRun(this.deck);

  static const scoreVersion = 1;
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final SetTheoryDeck deck;
  var _selected = 0;
  var _round = 0;
  var _correct = 0;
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
  bool get correct => reviewing && selected == puzzle.target;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  SetTheoryPuzzle get puzzle => deck.puzzles[_round];
  int get selected => _selected;
  int get totalCorrect => _correct;

  static String toggle(int element) => element.toRadixString(36);

  int? _element(String action) {
    final index = int.tryParse(action, radix: 36);
    return index != null &&
            index >= 1 &&
            index <= puzzle.elements &&
            toggle(index) == action
        ? index
        : null;
  }

  @override
  bool canApply(String action) => reviewing
      ? action == advanceAction && !complete
      : action == gradeAction || _element(action) != null;

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case gradeAction:
        _reviewing = true;
        if (correct) _correct++;
      case advanceAction:
        _round++;
        _selected = 0;
        _reviewing = false;
      default:
        _selected ^= 1 << (_element(action)! - 1);
    }
    return true;
  }
}

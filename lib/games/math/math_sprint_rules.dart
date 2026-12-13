import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'equation_builder_rules.dart' show EquationOperator;

enum MathSprintTier {
  starter(2, 6, 18, 7, 6200),
  standard(3, 8, 45, 12, 5100),
  advanced(3, 12, 80, 18, 4100);

  const MathSprintTier(
    this.blocks,
    this.cues,
    this.additionBound,
    this.factorBound,
    this.windowMs,
  );

  final int blocks;
  final int cues;
  final int additionBound;
  final int factorBound;
  final int windowMs;

  List<EquationOperator> get operations => this == starter
      ? EquationOperator.values.take(3).toList(growable: false)
      : EquationOperator.values;
}

enum MathSprintMode { untimed, timed }

final class SprintProblem {
  const SprintProblem(this.operation, this.left, this.right, this.windowMs);

  final EquationOperator operation;
  final int left;
  final int right;
  final int windowMs;

  int get answer => switch (operation) {
    EquationOperator.add => left + right,
    EquationOperator.subtract => left - right,
    EquationOperator.multiply => left * right,
    EquationOperator.divide => left ~/ right,
  };
}

final class MathSprintDeck {
  MathSprintDeck({required int seed, required MathSprintTier tier})
    : blocks = _generate(seed, tier);

  const MathSprintDeck.practice()
    : blocks = const [
        [
          SprintProblem(EquationOperator.add, 7, 4, 6200),
          SprintProblem(EquationOperator.subtract, 21, 8, 6200),
          SprintProblem(EquationOperator.divide, 42, 6, 6200),
        ],
      ];

  static const gameId = 'MAT08';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<List<SprintProblem>> blocks;

  static List<List<SprintProblem>> _generate(int seed, MathSprintTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final types = tier.operations;
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++)
        _block(random, tier, types),
    ]);
  }

  static List<SprintProblem> _block(
    SeededRandom random,
    MathSprintTier tier,
    List<EquationOperator> types,
  ) {
    final schedule = [
      for (var repeat = 0; repeat < tier.cues ~/ types.length; repeat++)
        ...types,
    ];
    random.shuffle(schedule);
    final used = {for (final operation in types) operation: <(int, int)>{}};
    return List.unmodifiable([
      for (final op in schedule) _problem(random, tier, op, used[op]!),
    ]);
  }

  static SprintProblem _problem(
    SeededRandom random,
    MathSprintTier tier,
    EquationOperator op,
    Set<(int, int)> used,
  ) {
    final arithmetic =
        op == EquationOperator.add || op == EquationOperator.subtract;
    final bound = arithmetic ? tier.additionBound : tier.factorBound;
    final width = bound - 1;
    final size = width * width;
    final start = random.next(size);
    for (var offset = 0; offset < size; offset++) {
      final index = (start + offset) % size;
      final a = 2 + index ~/ width;
      final b = 2 + index % width;
      final descending = (a > b ? a : b, a > b ? b : a);
      final signature = op == EquationOperator.divide ? (a, b) : descending;
      if (!used.add(signature)) continue;
      final (left, right) = switch (op) {
        EquationOperator.subtract => descending,
        EquationOperator.divide => (a * b, b),
        _ => (a, b),
      };
      return SprintProblem(op, left, right, tier.windowMs);
    }
    throw StateError('No unused arithmetic pair for the configured sprint.');
  }
}

typedef SprintReview = ({int? answer, int correct, bool timedOut});

final class MathSprintRun implements RoundRun {
  MathSprintRun(this.deck, this.mode);

  static const scoreVersion = 1;
  static const showAction = '!';
  static const eraseAction = 'x';
  static const submitAction = '+';
  static const expireAction = '~';
  static const advanceAction = ChoiceRun.advanceAction;

  final MathSprintDeck deck;
  final MathSprintMode mode;
  final _details = <SprintReview>[];
  var _round = 0;
  var _index = 0;
  var _correct = 0;
  var _timeouts = 0;
  var _wrong = 0;
  var _showing = false;
  var _reviewing = false;
  var _draft = '';
  int activeMs = 0;
  int shownAt = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.blocks.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct =>
      reviewing && _details.every((item) => item.answer == item.correct);
  @override
  int get points => (100 * correctCount / questionCount).round();

  bool get timed => mode == MathSprintMode.timed;

  /// The current problem's answer window.
  int get windowMs => problem.windowMs;
  bool get showing => _showing && !reviewing;
  List<SprintProblem> get block => deck.blocks[round];
  SprintProblem get problem => block[index];
  int get index => _index;
  String get draft => _draft;
  int get correctCount => _correct;
  int get timeouts => _timeouts;
  int get wrong => _wrong;
  int get questionCount =>
      deck.blocks.fold(0, (sum, block) => sum + block.length);
  List<SprintReview> get review => List.unmodifiable(_details);
  int get remainingMs =>
      (shownAt + problem.windowMs - activeMs).clamp(0, problem.windowMs);

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (!showing) return action == showAction;
    return switch (action) {
      expireAction => timed,
      submitAction || eraseAction => _draft.isNotEmpty,
      _ =>
        action.length == 1 &&
            action.codeUnitAt(0) >= 48 &&
            action.codeUnitAt(0) <= 57 &&
            _draft.length < 3 &&
            _draft != '0',
    };
  }

  bool applyAt(String action, int measuredMs) {
    if (measuredMs < activeMs || !canApply(action)) return false;
    if (timed && showing) {
      final expired = measuredMs >= shownAt + problem.windowMs;
      if (expired != (action == expireAction)) return false;
    }
    activeMs = measuredMs;
    return apply(action);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case showAction:
        _showing = true;
        shownAt = activeMs;
      case advanceAction:
        _round++;
        _index = 0;
        _showing = false;
        _reviewing = false;
        _details.clear();
      case eraseAction:
        _draft = _draft.substring(0, _draft.length - 1);
      case submitAction:
        _record(int.parse(_draft));
      case expireAction:
        _record(null);
      default:
        _draft += action;
    }
    return true;
  }

  void _record(int? answer) {
    final expected = problem.answer;
    if (answer == expected) {
      _correct++;
    } else if (answer == null) {
      _timeouts++;
    } else {
      _wrong++;
    }
    _details.add((answer: answer, correct: expected, timedOut: answer == null));
    _draft = '';
    if (index + 1 == block.length) {
      _reviewing = true;
    } else {
      _index++;
      shownAt = activeMs;
    }
  }
}

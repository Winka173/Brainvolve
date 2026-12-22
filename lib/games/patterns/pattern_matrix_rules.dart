import '../framework/seeded_random.dart';

enum PatternOperator { same, forward, backward, add, subtract }

enum PatternTier {
  starter(2, 6, [
    PatternOperator.same,
    PatternOperator.forward,
    PatternOperator.backward,
  ]),
  standard(3, 8, [
    PatternOperator.same,
    PatternOperator.forward,
    PatternOperator.backward,
  ]),
  advanced(3, 10, PatternOperator.values);

  const PatternTier(this.attributes, this.rounds, this.operators);

  final int attributes;
  final int rounds;
  final List<PatternOperator> operators;
}

final class PatternTile {
  const PatternTile({
    required this.symbol,
    required this.count,
    required this.mark,
  });

  final int symbol;
  final int count;
  final int mark;

  int valueAt(int index) => switch (index) {
    0 => symbol,
    1 => count,
    2 => mark,
    _ => throw RangeError.index(index, const [0, 1, 2]),
  };

  PatternTile vary(int index, int delta) => PatternTile(
    symbol: index == 0 ? (symbol + delta) % 3 : symbol,
    count: index == 1 ? (count + delta) % 3 : count,
    mark: index == 2 ? (mark + delta) % 3 : mark,
  );

  @override
  bool operator ==(Object other) =>
      other is PatternTile &&
      symbol == other.symbol &&
      count == other.count &&
      mark == other.mark;

  @override
  int get hashCode => Object.hash(symbol, count, mark);

  @override
  String toString() => '$symbol$count$mark';
}

final class PatternPuzzle {
  PatternPuzzle._(
    this.seed,
    this.tier,
    List<PatternTile> clues,
    List<PatternTile> options,
    this.answerIndex,
    this.columns,
    List<PatternOperator> operators,
  ) : clues = List.unmodifiable(clues),
      options = List.unmodifiable(options),
      operators = List.unmodifiable(operators);

  static const gameId = 'PAT01';
  static const generatorVersion = 1;
  static const optionCount = 4;
  static const maxSeed = SeededRandom.maxSeed;

  factory PatternPuzzle.generate({
    required int seed,
    required PatternTier tier,
  }) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    for (var attempt = 0; attempt < 24; attempt++) {
      final columns = random.next(2) == 0;
      final rules = [
        for (var feature = 0; feature < tier.attributes; feature++)
          tier.operators[random.next(tier.operators.length)],
      ];
      if (tier == PatternTier.advanced &&
          !rules.any(
            (rule) =>
                rule == PatternOperator.add || rule == PatternOperator.subtract,
          )) {
        continue;
      }
      final generated = [
        for (final rule in rules) _feature(rule, columns, random),
      ];
      if (generated.any((data) => data.toSet().length < 2) ||
          !_unique(generated, tier, columns)) {
        continue;
      }
      return _assemble(seed, tier, generated, rules, columns, random);
    }
    // Fixed fallbacks also have one solution when both axes are considered.
    final rules = [
      PatternOperator.forward,
      PatternOperator.backward,
      if (tier == PatternTier.standard) PatternOperator.same,
      if (tier == PatternTier.advanced) PatternOperator.add,
    ];
    final generated = [
      const [0, 1, 2, 1, 2, 0, 0, 1, 2],
      const [0, 2, 1, 1, 0, 2, 0, 2, 1],
      if (tier == PatternTier.standard) const [0, 0, 0, 1, 1, 1, 0, 0, 0],
      if (tier == PatternTier.advanced) const [1, 2, 0, 2, 2, 1, 0, 1, 1],
    ];
    assert(_unique(generated, tier, false));
    return _assemble(seed, tier, generated, rules, false, random);
  }

  static PatternPuzzle _assemble(
    int seed,
    PatternTier tier,
    List<List<int>> generated,
    List<PatternOperator> rules,
    bool columns,
    SeededRandom random,
  ) {
    final data = [
      for (var i = 0; i < 9; i++)
        PatternTile(
          symbol: generated[0][i],
          count: generated[1][i],
          mark: tier.attributes == 3 ? generated[2][i] : 0,
        ),
    ];
    final answer = data.removeLast();
    final alternatives = [
      for (var feature = 0; feature < tier.attributes; feature++)
        answer.vary(feature, 1 + random.next(2)),
    ];
    if (alternatives.length == 2) {
      alternatives.add(answer.vary(0, 1).vary(1, 1));
    }
    final options = [answer, ...alternatives];
    random.shuffle(options);
    return PatternPuzzle._(
      seed,
      tier,
      data,
      options,
      options.indexOf(answer),
      columns,
      rules,
    );
  }

  bool get usesMark => tier.attributes == 3;
  final int seed;
  final PatternTier tier;
  final List<PatternTile> clues;
  final List<PatternTile> options;
  final int answerIndex;
  final bool columns;
  final List<PatternOperator> operators;

  static List<int> _feature(
    PatternOperator rule,
    bool columns,
    SeededRandom random,
  ) {
    final matrix = [
      for (var line = 0; line < 3; line++)
        ..._line(rule, random.next(3), random.next(3)),
    ];
    if (!columns) return matrix;
    return [
      for (var cell = 0; cell < 9; cell++) matrix[(cell % 3) * 3 + cell ~/ 3],
    ];
  }

  static List<int> _line(PatternOperator rule, int first, int second) =>
      switch (rule) {
        PatternOperator.same => [first, first, first],
        PatternOperator.forward => [first, (first + 1) % 3, (first + 2) % 3],
        PatternOperator.backward => [first, (first + 2) % 3, (first + 1) % 3],
        PatternOperator.add => [first, second, (first + second) % 3],
        PatternOperator.subtract => [first, second, (first + 3 - second) % 3],
      };

  static bool _unique(
    List<List<int>> generated,
    PatternTier tier,
    bool columns,
  ) {
    final chosenOrientation = generated
        .map((data) => _answers(data, tier, columns))
        .toList();
    if (chosenOrientation.any((answers) => answers.length != 1)) return false;
    final alternate = generated
        .map((data) => _answers(data, tier, !columns))
        .toList();
    return alternate.any((answers) => answers.isEmpty) ||
        alternate.indexed.every(
          (entry) =>
              entry.$2.length == 1 &&
              entry.$2.single == generated[entry.$1].last,
        );
  }

  static Set<int> _answers(List<int> data, PatternTier tier, bool columns) {
    final answers = <int>{};
    for (final rule in tier.operators) {
      var fits = true;
      var last = 0;
      for (var offset = 0; offset < 3; offset++) {
        final line = columns ? offset : offset * 3;
        final step = columns ? 3 : 1;
        final expected = _line(rule, data[line], data[line + step]);
        last = expected[2];
        if (expected[1] != data[line + step] ||
            (offset < 2 && last != data[line + step * 2])) {
          fits = false;
          break;
        }
      }
      if (fits) answers.add(last);
    }
    return answers;
  }
}

typedef PatternResult = ({PatternPuzzle puzzle, int selection, bool correct});

final class PatternRun {
  PatternRun({required this.seed, required this.tier}) {
    RangeError.checkValueInInterval(seed, 1, PatternPuzzle.maxSeed, 'seed');
  }

  static const scoreVersion = 1;
  final int seed;
  final PatternTier tier;
  final _results = <PatternResult>[];
  PatternPuzzle? _puzzle;

  int get answered => _results.length;
  bool get complete => answered == tier.rounds;

  /// Whether each answered round was right, oldest first.
  List<bool> get marks => [for (final result in _results) result.correct];
  int get correct => _results.where((result) => result.correct).length;
  int get points => (100 * correct / tier.rounds).round();

  PatternPuzzle get puzzle {
    if (complete) throw StateError('This matrix session is complete.');
    return _puzzle ??= PatternPuzzle.generate(
      seed: (seed - 1 + answered * 104729) % PatternPuzzle.maxSeed + 1,
      tier: tier,
    );
  }

  static PatternResult grade(PatternPuzzle puzzle, int selection) {
    RangeError.checkValueInInterval(
      selection,
      0,
      puzzle.options.length - 1,
      'selection',
    );
    return (
      puzzle: puzzle,
      selection: selection,
      correct: selection == puzzle.answerIndex,
    );
  }

  PatternResult submit(int selection) {
    final result = grade(puzzle, selection);
    _results.add(result);
    _puzzle = null;
    return result;
  }
}

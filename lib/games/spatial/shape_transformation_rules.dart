import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum ShapeTransformationTier {
  starter(rounds: 8, cells: 4, operators: 1, choices: 3),
  standard(rounds: 10, cells: 5, operators: 2, choices: 4),
  advanced(rounds: 12, cells: 6, operators: 3, choices: 4);

  const ShapeTransformationTier({
    required this.rounds,
    required this.cells,
    required this.operators,
    required this.choices,
  });

  final int rounds;
  final int cells;
  final int operators;
  final int choices;
}

enum ShapeOperator { turnRight, turnLeft, halfTurn, flipAcross, flipDown }

typedef ShapeCell = (int, int);

/// A set of grid cells, compared after moving it to the top-left corner.
final class GridShape {
  GridShape(Iterable<ShapeCell> cells) : cells = _anchor(cells);

  final Set<ShapeCell> cells;

  int get rows =>
      cells.fold(0, (top, cell) => cell.$1 >= top ? cell.$1 + 1 : top);
  int get columns =>
      cells.fold(0, (top, cell) => cell.$2 >= top ? cell.$2 + 1 : top);

  String get signature =>
      (cells.map((cell) => '${cell.$1}.${cell.$2}').toList()..sort()).join(' ');

  GridShape apply(ShapeOperator operator) => GridShape(
    cells.map(
      (cell) => switch (operator) {
        ShapeOperator.turnRight => (cell.$2, -cell.$1),
        ShapeOperator.turnLeft => (-cell.$2, cell.$1),
        ShapeOperator.halfTurn => (-cell.$1, -cell.$2),
        ShapeOperator.flipAcross => (cell.$1, -cell.$2),
        ShapeOperator.flipDown => (-cell.$1, cell.$2),
      },
    ),
  );

  GridShape applyAll(Iterable<ShapeOperator> operators) =>
      operators.fold(this, (shape, operator) => shape.apply(operator));

  /// All eight rotations and reflections.
  List<GridShape> get images => [
    for (final flip in [false, true])
      for (var turns = 0; turns < 4; turns++)
        (flip ? apply(ShapeOperator.flipAcross) : this).applyAll(
          List.filled(turns, ShapeOperator.turnRight),
        ),
  ];

  bool get asymmetric =>
      images.map((image) => image.signature).toSet().length == 8;

  static Set<ShapeCell> _anchor(Iterable<ShapeCell> cells) {
    final list = cells.toList();
    final top = list.fold(
      1 << 20,
      (low, cell) => cell.$1 < low ? cell.$1 : low,
    );
    final left = list.fold(
      1 << 20,
      (low, cell) => cell.$2 < low ? cell.$2 : low,
    );
    return Set.unmodifiable({for (final (r, c) in list) (r - top, c - left)});
  }
}

final class ShapeTransformationPuzzle implements ChoiceQuestion {
  ShapeTransformationPuzzle(
    this.source,
    Iterable<ShapeOperator> operators,
    Iterable<GridShape> choices,
    this.answerIndex,
  ) : operators = List.unmodifiable(operators),
      choices = List.unmodifiable(choices);

  final GridShape source;
  final List<ShapeOperator> operators;
  final List<GridShape> choices;
  @override
  final int answerIndex;

  GridShape get result => source.applyAll(operators);

  @override
  int get optionCount => choices.length;
}

final class ShapeTransformationDeck {
  ShapeTransformationDeck({
    required int seed,
    required ShapeTransformationTier tier,
  }) : puzzles = _generate(seed, tier);

  ShapeTransformationDeck.practice()
    : puzzles = List.unmodifiable([
        _assemble(
          GridShape(const [(0, 0), (1, 0), (2, 0), (2, 1)]),
          const [ShapeOperator.turnRight],
          [
            GridShape(const [(0, 0), (0, 1), (1, 1), (2, 1)]),
            GridShape(const [(0, 2), (1, 0), (1, 1), (1, 2)]),
          ],
          0,
        ),
      ]);

  static const gameId = 'SPA14';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<ShapeTransformationPuzzle> puzzles;

  static ShapeTransformationPuzzle _assemble(
    GridShape source,
    List<ShapeOperator> operators,
    List<GridShape> distractors,
    int answerIndex,
  ) {
    final choices = [...distractors]
      ..insert(answerIndex, source.applyAll(operators));
    return ShapeTransformationPuzzle(source, operators, choices, answerIndex);
  }

  static List<ShapeTransformationPuzzle> _generate(
    int seed,
    ShapeTransformationTier tier,
  ) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static ShapeTransformationPuzzle _build(
    SeededRandom random,
    ShapeTransformationTier tier,
  ) {
    var source = _grow(random, tier.cells);
    while (!source.asymmetric) {
      source = _grow(random, tier.cells);
    }
    final operators = [
      for (var index = 0; index < tier.operators; index++)
        ShapeOperator.values[random.next(ShapeOperator.values.length)],
    ];
    final answer = source.applyAll(operators);
    final seen = {answer.signature};

    // Plausible mistakes: one step turned the wrong way or mirrored on the
    // other axis, the steps in reverse order, a missed last step.
    ShapeOperator mistake(ShapeOperator operator) => switch (operator) {
      ShapeOperator.turnRight => ShapeOperator.turnLeft,
      ShapeOperator.turnLeft => ShapeOperator.turnRight,
      ShapeOperator.halfTurn => ShapeOperator.turnRight,
      ShapeOperator.flipAcross => ShapeOperator.flipDown,
      ShapeOperator.flipDown => ShapeOperator.flipAcross,
    };
    final plausible = [
      for (var index = 0; index < operators.length; index++)
        source.applyAll([
          for (final (position, operator) in operators.indexed)
            position == index ? mistake(operator) : operator,
        ]),
      source.applyAll(operators.reversed),
      source.applyAll(operators.take(operators.length - 1)),
      source.apply(ShapeOperator.flipAcross).applyAll(operators),
    ];
    random.shuffle(plausible);
    final others = [...source.images];
    random.shuffle(others);
    final distractors = <GridShape>[];
    for (final shape in [...plausible, ...others]) {
      if (distractors.length == tier.choices - 1) break;
      if (seen.add(shape.signature)) distractors.add(shape);
    }
    return _assemble(source, operators, distractors, random.next(tier.choices));
  }

  /// A random asymmetric polyomino of [count] cells within a 4x4 frame.
  static GridShape asymmetric(SeededRandom random, int count) {
    var shape = _grow(random, count);
    while (!shape.asymmetric) {
      shape = _grow(random, count);
    }
    return shape;
  }

  static GridShape _grow(SeededRandom random, int count) {
    final cells = <ShapeCell>{(0, 0)};
    while (cells.length < count) {
      final (r, c) = cells.elementAt(random.next(cells.length));
      final (dr, dc) = const [(-1, 0), (1, 0), (0, -1), (0, 1)][random.next(4)];
      final next = (r + dr, c + dc);
      final shape = GridShape([...cells, next]);
      if (shape.rows <= 4 && shape.columns <= 4) cells.add(next);
    }
    return GridShape(cells);
  }
}

final class ShapeTransformationRun
    extends ChoiceRun<ShapeTransformationPuzzle> {
  ShapeTransformationRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final ShapeTransformationDeck deck;
}

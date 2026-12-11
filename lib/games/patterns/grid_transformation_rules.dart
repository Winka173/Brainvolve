import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum GridTransformationTier {
  starter(rounds: 8, size: 3, operators: geometric, depth: 1, choices: 3),
  standard(rounds: 10, size: 4, operators: everyOperator, depth: 1, choices: 4),
  advanced(rounds: 10, size: 4, operators: everyOperator, depth: 2, choices: 4);

  const GridTransformationTier({
    required this.rounds,
    required this.size,
    required this.operators,
    required this.depth,
    required this.choices,
  });

  final int rounds;
  final int size;
  final List<GridOperator> operators;

  /// Operators applied in sequence.
  final int depth;
  final int choices;
}

enum GridOperator {
  turnRight,
  halfTurn,
  mirrorAcross,
  mirrorDown,
  shiftRight,
  shiftDown,
  fallDown,
  fallLeft,
}

const geometric = [
  GridOperator.turnRight,
  GridOperator.halfTurn,
  GridOperator.mirrorAcross,
  GridOperator.mirrorDown,
];
const everyOperator = GridOperator.values;

/// A square grid of cells: -1 for empty, otherwise a colour index.
final class ColourGrid {
  ColourGrid(this.size, Iterable<int> cells) : cells = List.unmodifiable(cells);

  final int size;
  final List<int> cells;

  int at(int r, int c) => cells[r * size + c];
  String get key => cells.join(',');

  ColourGrid map(int Function(int r, int c) source) => ColourGrid(size, [
    for (var r = 0; r < size; r++)
      for (var c = 0; c < size; c++) source(r, c),
  ]);

  ColourGrid apply(GridOperator operator) {
    final n = size;
    return switch (operator) {
      GridOperator.turnRight => map((r, c) => at(n - 1 - c, r)),
      GridOperator.halfTurn => map((r, c) => at(n - 1 - r, n - 1 - c)),
      GridOperator.mirrorAcross => map((r, c) => at(r, n - 1 - c)),
      GridOperator.mirrorDown => map((r, c) => at(n - 1 - r, c)),
      GridOperator.shiftRight => map((r, c) => at(r, (c + n - 1) % n)),
      GridOperator.shiftDown => map((r, c) => at((r + n - 1) % n, c)),
      GridOperator.fallDown => _fall(vertical: true),
      GridOperator.fallLeft => _fall(vertical: false),
    };
  }

  /// Filled cells slide to the bottom of each column, or the left of each row,
  /// keeping their order.
  ColourGrid _fall({required bool vertical}) {
    final out = List.filled(size * size, -1);
    for (var line = 0; line < size; line++) {
      final filled = [
        for (var i = 0; i < size; i++)
          if ((vertical ? at(i, line) : at(line, i)) >= 0)
            vertical ? at(i, line) : at(line, i),
      ];
      for (final (k, value) in filled.indexed) {
        if (vertical) {
          out[(size - filled.length + k) * size + line] = value;
        } else {
          out[line * size + k] = value;
        }
      }
    }
    return ColourGrid(size, out);
  }

  ColourGrid applyAll(Iterable<GridOperator> operators) =>
      operators.fold(this, (grid, operator) => grid.apply(operator));
}

final class GridTransformationPuzzle implements ChoiceQuestion {
  GridTransformationPuzzle({
    required Iterable<GridOperator> rule,
    required Iterable<ColourGrid> examples,
    required this.test,
    required Iterable<ColourGrid> choices,
  }) : rule = List.unmodifiable(rule),
       examples = List.unmodifiable(examples),
       choices = List.unmodifiable(choices);

  /// The hidden operator sequence; the examples determine its effect.
  final List<GridOperator> rule;

  /// Example inputs; their outputs are shown beside them.
  final List<ColourGrid> examples;
  final ColourGrid test;
  final List<ColourGrid> choices;

  ColourGrid output(ColourGrid input) => input.applyAll(rule);
  ColourGrid get answer => output(test);

  @override
  int get answerIndex =>
      choices.indexWhere((choice) => choice.key == answer.key);
  @override
  int get optionCount => choices.length;
}

/// Every operator sequence a tier allows.
List<List<GridOperator>> sequences(GridTransformationTier tier) => [
  for (final first in tier.operators)
    if (tier.depth == 1)
      [first]
    else
      for (final second in tier.operators) [first, second],
];

final class GridTransformationDeck {
  GridTransformationDeck({
    required int seed,
    required GridTransformationTier tier,
  }) : puzzles = _generate(seed, tier);

  GridTransformationDeck.practice()
    : puzzles = List.unmodifiable([_practice()]);

  static const gameId = 'PAT11';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  static const examples = 2;

  final List<GridTransformationPuzzle> puzzles;

  static GridTransformationPuzzle _practice() {
    final first = ColourGrid(3, const [0, -1, -1, 1, 1, -1, -1, -1, 2]);
    final test = ColourGrid(3, const [-1, 2, 2, 0, -1, -1, -1, -1, 1]);
    const rule = [GridOperator.mirrorAcross];
    return GridTransformationPuzzle(
      rule: rule,
      examples: [first],
      test: test,
      choices: [
        test.applyAll(rule),
        test.apply(GridOperator.mirrorDown),
        test.apply(GridOperator.turnRight),
      ],
    );
  }

  static List<GridTransformationPuzzle> _generate(
    int seed,
    GridTransformationTier tier,
  ) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static ColourGrid _grid(SeededRandom random, int n) {
    while (true) {
      final grid = ColourGrid(n, [
        for (var i = 0; i < n * n; i++)
          random.next(5) < 2 ? -1 : random.next(3),
      ]);
      final filled = grid.cells.where((v) => v >= 0).length;
      if (filled >= n && filled <= n * n - n) return grid;
    }
  }

  static GridTransformationPuzzle _build(
    SeededRandom random,
    GridTransformationTier tier,
  ) {
    final all = sequences(tier);
    while (true) {
      final rule = all[random.next(all.length)];
      final inputs = [
        for (var i = 0; i < examples; i++) _grid(random, tier.size),
      ];
      final test = _grid(random, tier.size);
      final answer = test.applyAll(rule);
      // The rule must change every grid, and every sequence that agrees with
      // the examples must give the same answer.
      if (inputs.any((g) => g.applyAll(rule).key == g.key) ||
          answer.key == test.key) {
        continue;
      }
      final consistent = [
        for (final candidate in all)
          if (inputs.every(
            (g) => g.applyAll(candidate).key == g.applyAll(rule).key,
          ))
            candidate,
      ];
      if (consistent.any((c) => test.applyAll(c).key != answer.key)) continue;
      final keys = {answer.key, test.key};
      final distractors = <ColourGrid>[];
      final pool = [...all];
      random.shuffle(pool);
      for (final candidate in pool) {
        final output = test.applyAll(candidate);
        if (distractors.length < tier.choices - 1 && keys.add(output.key)) {
          distractors.add(output);
        }
      }
      if (distractors.length < tier.choices - 1) continue;
      final choices = [answer, ...distractors];
      random.shuffle(choices);
      return GridTransformationPuzzle(
        rule: rule,
        examples: inputs,
        test: test,
        choices: choices,
      );
    }
  }
}

final class GridTransformationRun extends ChoiceRun<GridTransformationPuzzle> {
  GridTransformationRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final GridTransformationDeck deck;
}

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum FractalPatternTier {
  starter(rounds: 8, scale: 2, ask: 3, emptyRule: false, choices: 3),
  standard(rounds: 10, scale: 3, ask: 2, emptyRule: false, choices: 4),
  advanced(rounds: 12, scale: 2, ask: 3, emptyRule: true, choices: 4);

  const FractalPatternTier({
    required this.rounds,
    required this.scale,
    required this.ask,
    required this.emptyRule,
    required this.choices,
  });

  final int rounds;

  /// Each cell becomes a [scale] by [scale] block at every step.
  final int scale;

  /// The iteration the player must choose.
  final int ask;

  /// Whether empty cells also grow into a motif instead of staying empty.
  final bool emptyRule;
  final int choices;
}

/// A square of filled and empty cells, row by row.
final class FractalGrid {
  FractalGrid(this.size, Iterable<bool> cells)
    : cells = List.unmodifiable(cells) {
    if (this.cells.length != size * size) throw ArgumentError.value(size);
  }

  final int size;
  final List<bool> cells;

  bool at(int row, int column) => cells[row * size + column];

  String get key => cells.map((c) => c ? '1' : '0').join();

  /// Replaces every filled cell by [filled] and every empty cell by [empty].
  FractalGrid grow(FractalGrid filled, FractalGrid empty) {
    final k = filled.size;
    final next = size * k;
    return FractalGrid(next, [
      for (var r = 0; r < next; r++)
        for (var c = 0; c < next; c++)
          (at(r ~/ k, c ~/ k) ? filled : empty).at(r % k, c % k),
    ]);
  }

  /// Every cell becomes a solid block, a plausible mistake.
  FractalGrid enlarge(int k) => FractalGrid(size * k, [
    for (var r = 0; r < size * k; r++)
      for (var c = 0; c < size * k; c++) at(r ~/ k, c ~/ k),
  ]);

  FractalGrid get turned => FractalGrid(size, [
    for (var r = 0; r < size; r++)
      for (var c = 0; c < size; c++) at(size - 1 - c, r),
  ]);

  FractalGrid flip(int index) =>
      FractalGrid(size, [...cells]..[index] = !cells[index]);

  static FractalGrid seed() => FractalGrid(1, const [true]);
  static FractalGrid blank(int k) => FractalGrid(k, List.filled(k * k, false));
}

final class FractalPatternPuzzle implements ChoiceQuestion {
  FractalPatternPuzzle({
    required this.filled,
    required this.empty,
    required this.ask,
    required this.emptyRule,
    required Iterable<FractalGrid> choices,
    required this.answerIndex,
  }) : choices = List.unmodifiable(choices);

  /// What a filled cell becomes.
  final FractalGrid filled;

  /// What an empty cell becomes; all empty unless [emptyRule].
  final FractalGrid empty;
  final int ask;
  final bool emptyRule;
  final List<FractalGrid> choices;
  @override
  final int answerIndex;

  /// Iterations 1 to [ask] - 1, shown before the question.
  List<FractalGrid> get shown {
    final steps = <FractalGrid>[];
    var grid = FractalGrid.seed();
    for (var step = 1; step < ask; step++) {
      grid = grid.grow(filled, empty);
      steps.add(grid);
    }
    return steps;
  }

  FractalGrid get answer => shown.last.grow(filled, empty);

  @override
  int get optionCount => choices.length;
}

final class FractalPatternDeck {
  FractalPatternDeck({required int seed, required FractalPatternTier tier})
    : puzzles = _generate(seed, tier);

  FractalPatternDeck.practice() : puzzles = List.unmodifiable([_practice()]);

  static const gameId = 'PAT08';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<FractalPatternPuzzle> puzzles;

  static FractalPatternPuzzle _practice() {
    final filled = FractalGrid(2, const [true, false, true, true]);
    final empty = FractalGrid.blank(2);
    final answer = filled.grow(filled, empty);
    return FractalPatternPuzzle(
      filled: filled,
      empty: empty,
      ask: 2,
      emptyRule: false,
      choices: [answer, filled.enlarge(2), filled.turned.grow(filled, empty)],
      answerIndex: 0,
    );
  }

  static List<FractalPatternPuzzle> _generate(
    int seed,
    FractalPatternTier tier,
  ) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final used = <String>{};
    final puzzles = <FractalPatternPuzzle>[];
    while (puzzles.length < tier.rounds) {
      final puzzle = _build(random, tier);
      if (puzzle != null && used.add(puzzle.filled.key + puzzle.empty.key)) {
        puzzles.add(puzzle);
      }
    }
    return List.unmodifiable(puzzles);
  }

  static FractalGrid _motif(SeededRandom random, int k) {
    while (true) {
      final grid = FractalGrid(k, [
        for (var i = 0; i < k * k; i++) random.next(2) == 1,
      ]);
      final count = grid.cells.where((c) => c).length;
      if (count > 0 && count < k * k) return grid;
    }
  }

  static FractalPatternPuzzle? _build(
    SeededRandom random,
    FractalPatternTier tier,
  ) {
    final k = tier.scale;
    final filled = _motif(random, k);
    final empty = tier.emptyRule ? _motif(random, k) : FractalGrid.blank(k);
    if (tier.emptyRule && empty.key == filled.key) return null;
    final probe = FractalPatternPuzzle(
      filled: filled,
      empty: empty,
      ask: tier.ask,
      emptyRule: tier.emptyRule,
      choices: const [],
      answerIndex: 0,
    );
    final previous = probe.shown.last;
    final answer = probe.answer;
    final keys = {answer.key};
    final distractors = <FractalGrid>[];
    void offer(FractalGrid grid) {
      if (distractors.length < tier.choices - 1 && keys.add(grid.key)) {
        distractors.add(grid);
      }
    }

    // Plausible mistakes: blocks instead of motifs, a turned motif at the last
    // step, the empty rule ignored or swapped, and one motif cell misread.
    offer(previous.enlarge(k));
    offer(previous.grow(filled.turned, empty));
    if (tier.emptyRule) {
      offer(previous.grow(filled, FractalGrid.blank(k)));
      offer(previous.grow(empty, filled));
    }
    for (var tries = 0; tries < 8; tries++) {
      offer(previous.grow(filled.flip(random.next(k * k)), empty));
    }
    if (distractors.length < tier.choices - 1) return null;
    final choices = [answer, ...distractors];
    final order = List.generate(choices.length, (i) => i);
    random.shuffle(order);
    return FractalPatternPuzzle(
      filled: filled,
      empty: empty,
      ask: tier.ask,
      emptyRule: tier.emptyRule,
      choices: [for (final i in order) choices[i]],
      answerIndex: order.indexOf(0),
    );
  }
}

final class FractalPatternRun extends ChoiceRun<FractalPatternPuzzle> {
  FractalPatternRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final FractalPatternDeck deck;
}

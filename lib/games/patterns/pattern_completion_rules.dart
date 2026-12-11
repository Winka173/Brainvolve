import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../speed/color_rush_rules.dart' show RushCategory;

export '../speed/color_rush_rules.dart' show RushCategory;

enum PatternCompletionTier {
  starter(rounds: 8, size: 4, period: 2, palette: 2, choices: 3),
  standard(rounds: 10, size: 6, period: 3, palette: 3, choices: 4),
  advanced(rounds: 12, size: 6, period: 3, palette: 4, choices: 4);

  const PatternCompletionTier({
    required this.rounds,
    required this.size,
    required this.period,
    required this.palette,
    required this.choices,
  });

  final int rounds;

  /// Width and height of the wallpaper.
  final int size;

  /// Largest motif width or height the stated grammar allows.
  final int period;
  final int palette;
  final int choices;
}

/// A 2x2 patch read row by row: top left, top right, bottom left, bottom right.
typedef Patch = List<RushCategory>;

/// A wallpaper that repeats one motif across and down, with a 2x2 hole.
final class PatternCompletionPuzzle implements ChoiceQuestion {
  PatternCompletionPuzzle(
    this.size,
    Iterable<RushCategory> grid,
    this.top,
    this.left,
    Iterable<Patch> choices,
    this.period,
  ) : grid = List.unmodifiable(grid),
      choices = List.unmodifiable(choices.map(List<RushCategory>.unmodifiable));

  final int size;

  /// The complete wallpaper, row by row; the hole is hidden on screen.
  final List<RushCategory> grid;
  final int top;
  final int left;
  final List<Patch> choices;
  final int period;

  static const hole = 2;

  bool inHole(int row, int column) =>
      row >= top && row < top + hole && column >= left && column < left + hole;

  Patch get answer => [
    for (var r = 0; r < hole; r++)
      for (var c = 0; c < hole; c++) grid[(top + r) * size + left + c],
  ];

  List<RushCategory> filled(Patch patch) {
    final cells = [...grid];
    for (var r = 0; r < hole; r++) {
      for (var c = 0; c < hole; c++) {
        cells[(top + r) * size + left + c] = patch[r * hole + c];
      }
    }
    return cells;
  }

  /// Whether the cells repeat one motif of at most [period] across and down,
  /// shown at least twice in each direction.
  static bool fits(List<RushCategory> cells, int size, int period) {
    for (var py = 1; py <= period && 2 * py <= size; py++) {
      for (var px = 1; px <= period && 2 * px <= size; px++) {
        var ok = true;
        for (var r = 0; r < size && ok; r++) {
          for (var c = 0; c < size && ok; c++) {
            ok = cells[r * size + c] == cells[(r % py) * size + c % px];
          }
        }
        if (ok) return true;
      }
    }
    return false;
  }

  List<int> get valid => [
    for (final (index, patch) in choices.indexed)
      if (fits(filled(patch), size, period)) index,
  ];

  @override
  int get answerIndex => choices.indexWhere(
    (patch) =>
        [for (var i = 0; i < 4; i++) patch[i] == answer[i]].every((s) => s),
  );
  @override
  int get optionCount => choices.length;
}

final class PatternCompletionDeck {
  PatternCompletionDeck({
    required int seed,
    required PatternCompletionTier tier,
  }) : puzzles = _generate(seed, tier);

  PatternCompletionDeck.practice()
    : puzzles = List.unmodifiable([
        () {
          const a = RushCategory.amberCircle;
          const b = RushCategory.blueSquare;
          return PatternCompletionPuzzle(
            4,
            [
              for (var r = 0; r < 4; r++)
                for (var c = 0; c < 4; c++) (r + c).isEven ? a : b,
            ],
            1,
            1,
            const [
              [a, b, b, a],
              [b, a, a, b],
              [a, a, b, b],
            ],
            2,
          );
        }(),
      ]);

  static const gameId = 'PAT06';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<PatternCompletionPuzzle> puzzles;

  static List<PatternCompletionPuzzle> _generate(
    int seed,
    PatternCompletionTier tier,
  ) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static PatternCompletionPuzzle _build(
    SeededRandom random,
    PatternCompletionTier tier,
  ) {
    final n = tier.size;
    final palette = [...RushCategory.values];
    random.shuffle(palette);
    final colours = palette.take(tier.palette).toList();
    while (true) {
      final py = 2 + random.next(tier.period - 1);
      final px = 2 + random.next(tier.period - 1);
      final motif = [
        for (var i = 0; i < py * px; i++) colours[random.next(colours.length)],
      ];
      if (motif.toSet().length < 2) continue;
      final grid = [
        for (var r = 0; r < n; r++)
          for (var c = 0; c < n; c++) motif[(r % py) * px + c % px],
      ];
      final top = random.next(n - 1);
      final left = random.next(n - 1);
      final probe = PatternCompletionPuzzle(
        n,
        grid,
        top,
        left,
        const [],
        tier.period,
      );
      final answer = probe.answer;
      final keys = {answer.join()};
      final distractors = <Patch>[];
      for (
        var tries = 0;
        tries < 40 && distractors.length < tier.choices - 1;
        tries++
      ) {
        final patch = [...answer];
        final cell = random.next(4);
        final options = [
          for (final c in colours)
            if (c != patch[cell]) c,
        ];
        patch[cell] = options[random.next(options.length)];
        if (random.next(2) == 0) {
          // Sometimes swap two cells instead, a mirrored or shifted reading.
          final other = (cell + 1 + random.next(3)) % 4;
          final swapped = [...answer];
          final value = swapped[cell];
          swapped[cell] = swapped[other];
          swapped[other] = value;
          if (keys.add(swapped.join())) distractors.add(swapped);
          continue;
        }
        if (keys.add(patch.join())) distractors.add(patch);
      }
      if (distractors.length < tier.choices - 1) continue;
      final choices = [answer, ...distractors.take(tier.choices - 1)];
      random.shuffle(choices);
      final puzzle = PatternCompletionPuzzle(
        n,
        grid,
        top,
        left,
        choices,
        tier.period,
      );
      if (puzzle.valid.length == 1 &&
          puzzle.valid.single == puzzle.answerIndex) {
        return puzzle;
      }
    }
  }
}

final class PatternCompletionRun extends ChoiceRun<PatternCompletionPuzzle> {
  PatternCompletionRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final PatternCompletionDeck deck;
}

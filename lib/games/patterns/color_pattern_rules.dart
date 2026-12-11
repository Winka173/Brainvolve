import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../speed/color_rush_rules.dart' show RushCategory;

export '../speed/color_rush_rules.dart' show RushCategory;

enum ColorPatternTier {
  starter(rounds: 8, length: 8, units: [2], palette: 3, choices: 3),
  standard(rounds: 10, length: 9, units: [2, 3], palette: 4, choices: 4),
  advanced(rounds: 12, length: 12, units: [3, 4], palette: 4, choices: 4);

  const ColorPatternTier({
    required this.rounds,
    required this.length,
    required this.units,
    required this.palette,
    required this.choices,
  });

  final int rounds;
  final int length;

  /// Lengths of the repeating group the row is built from.
  final List<int> units;
  final int palette;
  final int choices;

  int get maxUnit => units.reduce((a, b) => a > b ? a : b);
}

/// A row that repeats one group of tokens, with one token hidden.
///
/// The stated grammar is: the row repeats a group of at most [maxUnit]
/// tokens, and shows that group at least twice.
final class ColorPatternPuzzle implements ChoiceQuestion {
  ColorPatternPuzzle(
    Iterable<RushCategory> row,
    this.blank,
    Iterable<RushCategory> choices,
    this.maxUnit,
  ) : row = List.unmodifiable(row),
      choices = List.unmodifiable(choices);

  final List<RushCategory> row;
  final int blank;
  final List<RushCategory> choices;
  final int maxUnit;

  RushCategory get answer => row[blank];

  /// Choices that complete the row within the grammar.
  List<int> get valid => [
    for (final (index, choice) in choices.indexed)
      if (fits([...row]..[blank] = choice, maxUnit)) index,
  ];

  static bool fits(List<RushCategory> row, int maxUnit) {
    for (
      var period = 1;
      period <= maxUnit && 2 * period <= row.length;
      period++
    ) {
      var periodic = true;
      for (var index = period; index < row.length && periodic; index++) {
        periodic = row[index] == row[index - period];
      }
      if (periodic) return true;
    }
    return false;
  }

  @override
  int get answerIndex => choices.indexOf(answer);
  @override
  int get optionCount => choices.length;
}

final class ColorPatternDeck {
  ColorPatternDeck({required int seed, required ColorPatternTier tier})
    : puzzles = _generate(seed, tier);

  ColorPatternDeck.practice()
    : puzzles = List.unmodifiable([
        ColorPatternPuzzle(
          const [
            RushCategory.amberCircle,
            RushCategory.blueSquare,
            RushCategory.amberCircle,
            RushCategory.blueSquare,
            RushCategory.amberCircle,
            RushCategory.blueSquare,
          ],
          3,
          const [
            RushCategory.amberCircle,
            RushCategory.blueSquare,
            RushCategory.greenTriangle,
          ],
          2,
        ),
      ]);

  static const gameId = 'PAT03';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<ColorPatternPuzzle> puzzles;

  static List<ColorPatternPuzzle> _generate(int seed, ColorPatternTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static ColorPatternPuzzle _build(SeededRandom random, ColorPatternTier tier) {
    final palette = [...RushCategory.values];
    random.shuffle(palette);
    final colours = palette.take(tier.palette).toList();
    while (true) {
      final size = tier.units[random.next(tier.units.length)];
      final unit = [
        for (var index = 0; index < size; index++)
          colours[random.next(colours.length)],
      ];
      // The group must use two tokens and must not itself repeat a shorter group.
      if (unit.toSet().length < 2) continue;
      var primitive = true;
      for (var period = 1; period < size; period++) {
        if (size % period == 0 &&
            List.generate(
              size,
              (i) => unit[i] == unit[i % period],
            ).every((same) => same)) {
          primitive = false;
        }
      }
      if (!primitive) continue;
      final row = [
        for (var index = 0; index < tier.length; index++) unit[index % size],
      ];
      final blank = random.next(row.length);
      final others = [
        for (final colour in RushCategory.values)
          if (colour != row[blank]) colour,
      ];
      random.shuffle(others);
      final choices = [row[blank], ...others.take(tier.choices - 1)];
      random.shuffle(choices);
      final puzzle = ColorPatternPuzzle(row, blank, choices, tier.maxUnit);
      if (puzzle.valid.length == 1) return puzzle;
    }
  }
}

final class ColorPatternRun extends ChoiceRun<ColorPatternPuzzle> {
  ColorPatternRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final ColorPatternDeck deck;
}

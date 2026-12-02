import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum VisualSearchTier {
  starter(tiles: 9, columns: 3, rounds: 6, nearDistractors: 0),
  standard(tiles: 16, columns: 4, rounds: 8, nearDistractors: 8),
  advanced(tiles: 20, columns: 5, rounds: 10, nearDistractors: 19);

  const VisualSearchTier({
    required this.tiles,
    required this.columns,
    required this.rounds,
    required this.nearDistractors,
  });

  final int tiles;
  final int columns;
  final int rounds;
  final int nearDistractors;
}

final class VisualSearchPuzzle implements ChoiceQuestion {
  const VisualSearchPuzzle._({
    required this.reference,
    required this.options,
    required this.answerIndex,
    required this.columns,
  });

  static const glyphColumns = 3;
  static const glyphRows = 4;
  static const glyphCells = glyphColumns * glyphRows;
  static const practice = VisualSearchPuzzle._(
    reference: 0x1b4,
    options: [0x19c, 0x1b4, 0x1b2],
    answerIndex: 1,
    columns: 3,
  );

  final int reference;
  final List<int> options;
  @override
  final int answerIndex;
  final int columns;

  @override
  int get optionCount => options.length;

  static List<int> markedPositions(int mask) => [
    for (var index = 0; index < glyphCells; index++)
      if (mask & (1 << index) != 0) index,
  ];

  static VisualSearchPuzzle _build(SeededRandom random, VisualSearchTier tier) {
    final positions = List.generate(glyphCells, (index) => 1 << index);
    random.shuffle(positions);
    final marked = positions.take(5).toList();
    final empty = positions.skip(5).toList();
    final reference = marked.fold(0, (mask, bit) => mask | bit);
    final near = <int>[
      if (tier.nearDistractors > 0)
        for (final a in marked)
          for (final b in empty) reference ^ a ^ b,
    ];
    random.shuffle(near);
    final farCount = tier.tiles - tier.nearDistractors - 1;
    final far = <int>[
      if (farCount > 0)
        for (var i = 0; i < marked.length - 1; i++)
          for (var j = i + 1; j < marked.length; j++)
            for (var a = 0; a < empty.length - 1; a++)
              for (var b = a + 1; b < empty.length; b++)
                reference ^ marked[i] ^ marked[j] ^ empty[a] ^ empty[b],
    ];
    random.shuffle(far);
    final options = [
      reference,
      ...near.take(tier.nearDistractors),
      ...far.take(farCount),
    ];
    random.shuffle(options);
    return VisualSearchPuzzle._(
      reference: reference,
      options: List.unmodifiable(options),
      answerIndex: options.indexOf(reference),
      columns: tier.columns,
    );
  }
}

final class VisualSearchDeck {
  VisualSearchDeck({required int seed, required VisualSearchTier tier})
    : puzzles = _generate(seed, tier);
  const VisualSearchDeck.practice()
    : puzzles = const [VisualSearchPuzzle.practice];

  static const gameId = 'ATT03';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<VisualSearchPuzzle> puzzles;

  static List<VisualSearchPuzzle> _generate(int seed, VisualSearchTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable(
      List.generate(
        tier.rounds,
        (_) => VisualSearchPuzzle._build(random, tier),
      ),
    );
  }
}

final class VisualSearchRun extends ChoiceRun<VisualSearchPuzzle> {
  VisualSearchRun(this.deck) : super(deck.puzzles);

  final VisualSearchDeck deck;
  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
}

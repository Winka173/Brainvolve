import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../patterns/pattern_matrix_rules.dart';

enum OddTrait { shape, quantity, fill }

enum OddOneOutTier {
  starter(traits: 2, tiles: 4, rounds: 6),
  standard(traits: 3, tiles: 5, rounds: 8),
  advanced(traits: 3, tiles: 7, rounds: 10);

  const OddOneOutTier({
    required this.traits,
    required this.tiles,
    required this.rounds,
  });

  final int traits;
  final int tiles;
  final int rounds;
}

final class OddOneOutPuzzle implements ChoiceQuestion {
  const OddOneOutPuzzle._({
    required this.trait,
    required this.tiles,
    required this.answerIndex,
    required this.traits,
  });

  static const practice = OddOneOutPuzzle._(
    trait: OddTrait.shape,
    tiles: [
      PatternTile(symbol: 0, count: 0, mark: 0),
      PatternTile(symbol: 0, count: 1, mark: 0),
      PatternTile(symbol: 1, count: 1, mark: 0),
      PatternTile(symbol: 0, count: 2, mark: 0),
    ],
    answerIndex: 2,
    traits: 2,
  );

  final OddTrait trait;
  final List<PatternTile> tiles;
  final int traits;
  @override
  final int answerIndex;

  @override
  int get optionCount => tiles.length;

  bool get usesFill => traits == 3;

  static OddOneOutPuzzle _generate(
    SeededRandom random,
    OddOneOutTier tier,
    OddTrait trait,
  ) {
    final common = random.next(3);
    final different = (common + 1 + random.next(2)) % 3;
    int column = 0;
    final attributes = [
      for (var index = 0; index < 3; index++)
        if (index == trait.index)
          [...List.filled(tier.tiles - 1, common), different]
        else if (index < tier.traits)
          _distractorValues(random, tier.tiles, column++)
        else
          List.filled(tier.tiles, 0),
    ];
    final tiles = [
      for (var index = 0; index < tier.tiles; index++)
        PatternTile(
          symbol: attributes[0][index],
          count: attributes[1][index],
          mark: attributes[2][index],
        ),
    ];
    random.shuffle(tiles);
    return OddOneOutPuzzle._(
      trait: trait,
      traits: tier.traits,
      tiles: List.unmodifiable(tiles),
      answerIndex: tiles.indexWhere(
        (tile) => tile.valueAt(trait.index) == different,
      ),
    );
  }

  static List<int> _distractorValues(
    SeededRandom random,
    int count,
    int column,
  ) {
    final values = [0, 1, 2];
    random.shuffle(values);
    // Balance each irrelevant trait while keeping distractor combinations distinct.
    return [
      for (var index = 0; index < count; index++)
        values[(index + column * (index ~/ 3)) % 3],
    ];
  }
}

final class OddOneOutDeck {
  OddOneOutDeck({required int seed, required OddOneOutTier tier})
    : puzzles = _generate(seed, tier);

  const OddOneOutDeck.practice() : puzzles = const [OddOneOutPuzzle.practice];

  static const gameId = 'LOG04';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<OddOneOutPuzzle> puzzles;

  static List<OddOneOutPuzzle> _generate(int seed, OddOneOutTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final traits = OddTrait.values.take(tier.traits).toList();
    random.shuffle(traits);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        OddOneOutPuzzle._generate(random, tier, traits[round % traits.length]),
    ]);
  }
}

final class OddOneOutRun extends ChoiceRun<OddOneOutPuzzle> {
  OddOneOutRun(this.deck) : super(deck.puzzles);

  final OddOneOutDeck deck;
  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
}

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'pattern_matrix_rules.dart';

enum ShapeRhythm {
  alternating([0, 1]),
  cycle([0, 1, 2]),
  doubled([0, 0, 1, 1, 2, 2]),
  mirrored([0, 1, 2, 2, 1, 0]);

  const ShapeRhythm(this.phase);
  final List<int> phase;
}

enum ShapeSequenceTier {
  starter(6, 2, [ShapeRhythm.alternating, ShapeRhythm.cycle]),
  standard(8, 2, [ShapeRhythm.cycle, ShapeRhythm.doubled]),
  advanced(10, 3, [
    ShapeRhythm.cycle,
    ShapeRhythm.doubled,
    ShapeRhythm.mirrored,
  ]);

  const ShapeSequenceTier(this.rounds, this.traits, this.rules);
  final int rounds;
  final int traits;
  final List<ShapeRhythm> rules;
}

final class ShapeSequencePuzzle implements ChoiceQuestion {
  const ShapeSequencePuzzle._({
    required this.rhythm,
    required this.shown,
    required this.options,
    required this.answerIndex,
    required this.traits,
  });

  static const _a = PatternTile(symbol: 0, count: 0, mark: 0);
  static const _b = PatternTile(symbol: 1, count: 1, mark: 0);
  static const practice = ShapeSequencePuzzle._(
    rhythm: ShapeRhythm.alternating,
    shown: [_a, _b, _a, _b, _a],
    options: [
      _a,
      _b,
      PatternTile(symbol: 0, count: 1, mark: 0),
      PatternTile(symbol: 1, count: 0, mark: 0),
    ],
    answerIndex: 1,
    traits: 2,
  );

  final ShapeRhythm rhythm;
  final List<PatternTile> shown;
  final List<PatternTile> options;
  @override
  final int answerIndex;
  final int traits;

  bool get showFill => traits == 3;
  @override
  int get optionCount => options.length;

  static ShapeSequencePuzzle _generate(
    SeededRandom random,
    ShapeSequenceTier tier,
    ShapeRhythm rhythm,
  ) {
    List<int> shuffledDigits() {
      final digits = [0, 1, 2];
      random.shuffle(digits);
      return digits;
    }

    final shapes = shuffledDigits();
    final counts = shuffledDigits();
    final marks = shuffledDigits();
    final cycle = [
      for (final phase in rhythm.phase)
        PatternTile(
          symbol: shapes[phase],
          count: counts[phase],
          mark: tier.traits == 3 ? marks[phase] : 0,
        ),
    ];
    final examples = rhythm.phase.length < 6
        ? 5 + random.next(2)
        : 7 + random.next(3);
    final answer = cycle[examples % cycle.length];
    final decoys = [
      for (var trait = 0; trait < tier.traits; trait++)
        for (final shift in [1, 2]) answer.vary(trait, shift),
    ];
    random.shuffle(decoys);
    final options = [answer, ...decoys.take(3)];
    random.shuffle(options);
    return ShapeSequencePuzzle._(
      rhythm: rhythm,
      shown: List.unmodifiable(
        List.generate(examples, (index) => cycle[index % cycle.length]),
      ),
      options: List.unmodifiable(options),
      answerIndex: options.indexOf(answer),
      traits: tier.traits,
    );
  }
}

final class ShapeSequenceDeck {
  ShapeSequenceDeck({required int seed, required ShapeSequenceTier tier})
    : puzzles = _generate(seed, tier);

  const ShapeSequenceDeck.practice()
    : puzzles = const [ShapeSequencePuzzle.practice];

  static const gameId = 'PAT02';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<ShapeSequencePuzzle> puzzles;

  static List<ShapeSequencePuzzle> _generate(int seed, ShapeSequenceTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final rules = [...tier.rules];
    random.shuffle(rules);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        ShapeSequencePuzzle._generate(
          random,
          tier,
          rules[round % rules.length],
        ),
    ]);
  }
}

final class ShapeSequenceRun extends ChoiceRun<ShapeSequencePuzzle> {
  ShapeSequenceRun(this.deck) : super(deck.puzzles);

  final ShapeSequenceDeck deck;
  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
}

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum SequenceSymbol { circle, square, triangle, diamond }

typedef SymbolForm = ({SequenceSymbol shape, int turns, bool filled});

enum SymbolTransform {
  clockwise(0, 1, false),
  counterclockwise(0, 3, false),
  halfTurn(0, 2, false),
  nextShape(1, 0, false),
  previousShape(3, 0, false),
  switchFill(0, 0, true),
  nextAndClockwise(1, 1, false),
  previousAndHalf(3, 2, false),
  clockwiseAndFill(0, 1, true),
  halfAndFill(0, 2, true),
  nextAndFill(1, 0, true),
  previousAndCounter(3, 3, false),
  nextCounterAndFill(1, 3, true);

  const SymbolTransform(this.shift, this.turns, this.invert);

  final int shift;
  final int turns;
  final bool invert;

  SymbolForm apply(SymbolForm tile) => (
    shape: SequenceSymbol.values[(tile.shape.index + shift) % 4],
    turns: (tile.turns + turns) % 4,
    filled: tile.filled != invert,
  );
}

enum SymbolSequenceTier {
  starter(6, 5, 1, 4),
  standard(8, 6, 2, 4),
  advanced(10, 8, 3, 5);

  const SymbolSequenceTier(
    this.rounds,
    this.examples,
    this.period,
    this.choices,
  );

  final int rounds;
  final int examples;
  final int period;
  final int choices;

  Iterable<SymbolTransform> get operators => this == advanced
      ? SymbolTransform.values
      : SymbolTransform.values.take(6);
}

final class SymbolSequencePuzzle implements ChoiceQuestion {
  const SymbolSequencePuzzle._(
    this.shown,
    this.pattern,
    this.options,
    this.answerIndex,
  );

  final List<SymbolForm> shown;
  final List<SymbolTransform> pattern;
  final List<SymbolForm> options;
  @override
  final int answerIndex;
  @override
  int get optionCount => options.length;

  SymbolTransform get nextTransform =>
      pattern[(shown.length - 1) % pattern.length];
}

final class SymbolSequenceDeck {
  SymbolSequenceDeck({required int seed, required SymbolSequenceTier tier})
    : puzzles = _generate(seed, tier);

  const SymbolSequenceDeck.practice()
    : puzzles = const [
        SymbolSequencePuzzle._(
          [
            (shape: SequenceSymbol.triangle, turns: 0, filled: false),
            (shape: SequenceSymbol.triangle, turns: 1, filled: false),
            (shape: SequenceSymbol.triangle, turns: 2, filled: false),
            (shape: SequenceSymbol.triangle, turns: 3, filled: false),
          ],
          [SymbolTransform.clockwise],
          [
            (shape: SequenceSymbol.triangle, turns: 0, filled: false),
            (shape: SequenceSymbol.triangle, turns: 1, filled: false),
            (shape: SequenceSymbol.triangle, turns: 0, filled: true),
            (shape: SequenceSymbol.square, turns: 0, filled: false),
          ],
          0,
        ),
      ];

  static const gameId = 'LOG03';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<SymbolSequencePuzzle> puzzles;

  static List<SymbolSequencePuzzle> _generate(
    int seed,
    SymbolSequenceTier tier,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List<SymbolSequencePuzzle>.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _puzzle(random, tier),
    ]);
  }

  static SymbolSequencePuzzle _puzzle(
    SeededRandom random,
    SymbolSequenceTier tier,
  ) {
    final operators = tier.operators.toList();
    random.shuffle(operators);
    final pattern = [
      if (tier == SymbolSequenceTier.advanced)
        operators.firstWhere((operator) => operator.index >= 6),
    ];
    pattern.addAll(
      operators
          .where((operator) => !pattern.contains(operator))
          .take(tier.period - pattern.length)
          .toList(),
    );
    random.shuffle(pattern);
    final shown = <SymbolForm>[
      (
        shape: SequenceSymbol.values[random.next(4)],
        turns: random.next(4),
        filled: random.next(2) == 0,
      ),
    ];
    final examples = tier.examples + random.next(2);
    for (var transition = 0; transition < examples - 1; transition++) {
      shown.add(pattern[transition % pattern.length].apply(shown.last));
    }
    final step = (shown.length - 1) % pattern.length;
    final answer = pattern[step].apply(shown.last);
    final distractors = <SymbolForm>{
      (
        shape: answer.shape,
        turns: (answer.turns + 1) % 4,
        filled: answer.filled,
      ),
      (shape: answer.shape, turns: answer.turns, filled: !answer.filled),
      for (final (index, operator) in pattern.indexed)
        if (index != step) operator.apply(shown.last),
      for (final operator in operators) operator.apply(shown.last),
    }..remove(answer);
    final options = [answer, ...distractors.take(tier.choices - 1)];
    random.shuffle(options);
    return SymbolSequencePuzzle._(
      List.unmodifiable(shown),
      List.unmodifiable(pattern),
      List.unmodifiable(options),
      options.indexOf(answer),
    );
  }
}

final class SymbolSequenceRun extends ChoiceRun<SymbolSequencePuzzle> {
  SymbolSequenceRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  final SymbolSequenceDeck deck;
}

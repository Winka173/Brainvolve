import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum NumberRule {
  constantStep,
  constantRatio,
  alternatingSteps,
  changingStep,
  multiplyAndAdd,
  interleaved,
}

enum NumberSequenceTier {
  starter(6, [NumberRule.constantStep, NumberRule.constantRatio]),
  standard(8, [
    NumberRule.constantStep,
    NumberRule.alternatingSteps,
    NumberRule.changingStep,
    NumberRule.constantRatio,
  ]),
  advanced(10, [
    NumberRule.changingStep,
    NumberRule.multiplyAndAdd,
    NumberRule.interleaved,
    NumberRule.alternatingSteps,
  ]);

  const NumberSequenceTier(this.rounds, this.rules);

  final int rounds;
  final List<NumberRule> rules;
}

final class NumberPuzzle implements ChoiceQuestion {
  const NumberPuzzle._({
    required this.rule,
    required this.terms,
    required this.choices,
    required this.correctIndex,
    required this.base,
    required this.multiplier,
    required this.adjustment,
  });

  static const practice = NumberPuzzle._(
    rule: NumberRule.constantStep,
    terms: [3, 7, 11, 15],
    choices: [16, 19, 22, 24],
    correctIndex: 1,
    base: 15,
    multiplier: 1,
    adjustment: 4,
  );

  final NumberRule rule;
  final List<int> terms;
  final List<int> choices;
  final int correctIndex;
  final int base;
  final int multiplier;
  final int adjustment;

  int get answer => choices[correctIndex];
  @override
  int get answerIndex => correctIndex;
  @override
  int get optionCount => choices.length;

  static NumberPuzzle _build(SeededRandom random, NumberRule family) {
    final values = <int>[];
    final start = 10 + random.next(24);
    var factor = 1;
    switch (family) {
      case NumberRule.constantStep:
        final step = (2 + random.next(7)) * (random.next(2) == 0 ? -1 : 1);
        values.addAll(List.generate(5, (index) => start + step * index));
      case NumberRule.constantRatio:
        factor = 2 + random.next(2);
        values.add(2 + random.next(5));
        while (values.length < 5) {
          values.add(values.last * factor);
        }
      case NumberRule.alternatingSteps:
        final rise = 3 + random.next(7);
        final fall = -(1 + random.next(6));
        values.add(start);
        while (values.length < 7) {
          values.add(values.last + (values.length.isOdd ? rise : fall));
        }
      case NumberRule.changingStep:
        var step = 1 + random.next(5);
        final change = 2 + random.next(4);
        values.add(start);
        while (values.length < 6) {
          values.add(values.last + step);
          step += change;
        }
      case NumberRule.multiplyAndAdd:
        factor = 2 + random.next(2);
        final offset = 1 + random.next(5);
        values.add(2 + random.next(8));
        while (values.length < 5) {
          values.add(values.last * factor + offset);
        }
      case NumberRule.interleaved:
        final oddsStep = 2 + random.next(6);
        final evensStep = 1 + random.next(5);
        values.addAll([
          for (var index = 0; index < 7; index++)
            index.isEven
                ? start + index ~/ 2 * oddsStep
                : start + 20 + index ~/ 2 * evensStep,
        ]);
    }

    final solution = values.removeLast();
    final last = values.last;
    final recentStep = last - values[values.length - 2];
    final previousStep = values[values.length - 2] - values[values.length - 3];
    final alternatives = [
      last + recentStep,
      last + previousStep,
      last - recentStep,
      last * factor,
      solution + 1 + random.next(5),
      solution - 2 - random.next(5),
      solution + 8,
    ]..removeWhere((guess) => guess == solution);
    final unique = alternatives.toSet().toList();
    random.shuffle(unique);
    final choices = [solution, ...unique.take(3)];
    random.shuffle(choices);

    final base = family == NumberRule.interleaved
        ? values[values.length - 2]
        : last;
    return NumberPuzzle._(
      rule: family,
      terms: List.unmodifiable(values),
      choices: List.unmodifiable(choices),
      correctIndex: choices.indexOf(solution),
      base: base,
      multiplier: factor,
      adjustment: solution - base * factor,
    );
  }
}

final class NumberSequenceDeck {
  NumberSequenceDeck({required int seed, required NumberSequenceTier tier})
    : puzzles = _generate(seed, tier);

  const NumberSequenceDeck.practice() : puzzles = const [NumberPuzzle.practice];

  static const gameId = 'LOG02';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<NumberPuzzle> puzzles;

  static List<NumberPuzzle> _generate(int seed, NumberSequenceTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final families = [...tier.rules];
    random.shuffle(families);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        NumberPuzzle._build(random, families[round % families.length]),
    ]);
  }
}

final class NumberSequenceRun extends ChoiceRun<NumberPuzzle> {
  NumberSequenceRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  final NumberSequenceDeck deck;
}

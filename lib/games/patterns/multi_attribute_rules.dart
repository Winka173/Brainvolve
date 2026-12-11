import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../speed/color_rush_rules.dart' show RushCategory;
import '../speed/flash_compare_rules.dart' show FlashAttribute, FlashCard;

export '../speed/color_rush_rules.dart' show RushCategory;
export '../speed/flash_compare_rules.dart' show FlashAttribute, FlashCard;

enum MultiAttributeTier {
  starter(rounds: 8, length: 6, varying: 2, anywhere: false, choices: 3),
  standard(rounds: 10, length: 7, varying: 3, anywhere: false, choices: 4),
  advanced(rounds: 12, length: 8, varying: 3, anywhere: true, choices: 4);

  const MultiAttributeTier({
    required this.rounds,
    required this.length,
    required this.varying,
    required this.anywhere,
    required this.choices,
  });

  final int rounds;

  /// Cards in the row, one of them hidden.
  final int length;

  /// Attributes that change along the row; the rest stay fixed.
  final int varying;

  /// Whether the hidden card may be anywhere instead of last.
  final bool anywhere;
  final int choices;
}

/// Each attribute repeats its own cycle of at most this many values.
const maxPeriod = 3;

int valueOf(FlashCard card, FlashAttribute attribute) => switch (attribute) {
  FlashAttribute.shape => card.shape.index,
  FlashAttribute.colour => card.colour.index,
  FlashAttribute.count => card.count,
};

/// The value at [gap] implied by the visible values, or null when the
/// allowed periods disagree or leave it open.
int? implied(List<int?> values, int gap) {
  final answers = <int>{};
  for (var p = 1; p <= maxPeriod; p++) {
    final seen = <int, int>{};
    var consistent = true;
    for (final (i, v) in values.indexed) {
      if (i == gap || v == null) continue;
      final known = seen[i % p];
      if (known != null && known != v) consistent = false;
      seen[i % p] = v;
    }
    if (!consistent) continue;
    final value = seen[gap % p];
    if (value == null) return null;
    answers.add(value);
  }
  return answers.length == 1 ? answers.single : null;
}

final class MultiAttributePuzzle implements ChoiceQuestion {
  MultiAttributePuzzle(
    Iterable<FlashCard> row,
    this.gap,
    Iterable<FlashCard> choices,
  ) : row = List.unmodifiable(row),
      choices = List.unmodifiable(choices);

  /// The full row; the card at [gap] is hidden on screen.
  final List<FlashCard> row;
  final int gap;
  final List<FlashCard> choices;

  FlashCard get answer => row[gap];

  @override
  int get answerIndex => choices.indexOf(answer);
  @override
  int get optionCount => choices.length;
}

final class MultiAttributeDeck {
  MultiAttributeDeck({required int seed, required MultiAttributeTier tier})
    : puzzles = _generate(seed, tier);

  MultiAttributeDeck.practice() : puzzles = List.unmodifiable([_practice()]);

  static const gameId = 'PAT15';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<MultiAttributePuzzle> puzzles;

  static MultiAttributePuzzle _practice() {
    const amber = RushCategory.amberCircle;
    const blue = RushCategory.blueSquare;
    final row = [
      for (var i = 0; i < 5; i++)
        FlashCard(i.isEven ? amber : blue, amber, i % 2 + 1),
    ];
    return MultiAttributePuzzle(row, 4, [
      row[4],
      FlashCard(blue, amber, 1),
      FlashCard(amber, amber, 2),
    ]);
  }

  static List<MultiAttributePuzzle> _generate(
    int seed,
    MultiAttributeTier tier,
  ) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static List<int> _cycle(
    SeededRandom random,
    FlashAttribute attribute,
    int p,
  ) {
    final pool = attribute == FlashAttribute.count
        ? [for (var n = 1; n <= FlashCard.maxCount; n++) n]
        : [0, 1, 2, 3];
    random.shuffle(pool);
    return pool.take(p).toList();
  }

  static MultiAttributePuzzle _build(
    SeededRandom random,
    MultiAttributeTier tier,
  ) {
    while (true) {
      final attributes = [...FlashAttribute.values];
      random.shuffle(attributes);
      final varying = attributes.take(tier.varying).toSet();
      final cycles = {
        for (final a in FlashAttribute.values)
          a: _cycle(random, a, varying.contains(a) ? 2 + random.next(2) : 1),
      };
      // Changing attributes interact: at least two different periods.
      final periods = {for (final a in varying) cycles[a]!.length};
      if (tier.varying > 1 && periods.length < 2) continue;
      final row = [
        for (var i = 0; i < tier.length; i++)
          FlashCard(
            RushCategory.values[cycles[FlashAttribute.shape]![i %
                cycles[FlashAttribute.shape]!.length]],
            RushCategory.values[cycles[FlashAttribute.colour]![i %
                cycles[FlashAttribute.colour]!.length]],
            cycles[FlashAttribute.count]![i %
                cycles[FlashAttribute.count]!.length],
          ),
      ];
      final gap = tier.anywhere ? random.next(tier.length) : tier.length - 1;
      final answer = row[gap];
      // Every attribute must be fixed by the visible cards alone.
      final determined = FlashAttribute.values.every(
        (a) =>
            implied([for (final c in row) valueOf(c, a)], gap) ==
            valueOf(answer, a),
      );
      if (!determined) continue;
      final keys = {answer};
      final distractors = <FlashCard>[];
      final order = [...FlashAttribute.values];
      for (
        var tries = 0;
        tries < 12 && distractors.length < tier.choices - 1;
        tries++
      ) {
        random.shuffle(order);
        final a = order.first;
        final other = _cycle(
          random,
          a,
          a == FlashAttribute.count ? 3 : 4,
        ).firstWhere((v) => v != valueOf(answer, a));
        final card = switch (a) {
          FlashAttribute.shape => FlashCard(
            RushCategory.values[other],
            answer.colour,
            answer.count,
          ),
          FlashAttribute.colour => FlashCard(
            answer.shape,
            RushCategory.values[other],
            answer.count,
          ),
          FlashAttribute.count => FlashCard(answer.shape, answer.colour, other),
        };
        if (keys.add(card)) distractors.add(card);
      }
      if (distractors.length < tier.choices - 1) continue;
      final choices = [answer, ...distractors];
      random.shuffle(choices);
      return MultiAttributePuzzle(row, gap, choices);
    }
  }
}

final class MultiAttributeRun extends ChoiceRun<MultiAttributePuzzle> {
  MultiAttributeRun(this.deck) : super(deck.puzzles);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String answerAction(int index) => index.toRadixString(20);

  final MultiAttributeDeck deck;
}

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'exact_fraction.dart';

enum FractionMatchTier {
  starter(5, 6, 2, 6),
  standard(6, 8, 3, 8),
  advanced(8, 10, 3, 10);

  const FractionMatchTier(
    this.rounds,
    this.cards,
    this.matches,
    this.denominator,
  );

  final int rounds;
  final int cards;
  final int matches;
  final int denominator;
}

enum FractionNotation { fraction, mixed, decimal }

final class FractionCard {
  const FractionCard(
    this.numerator,
    this.denominator, [
    this.notation = FractionNotation.fraction,
  ]);

  final int numerator;
  final int denominator;
  final FractionNotation notation;

  ExactFraction get value => ExactFraction(numerator, denominator);

  String label({String decimalSeparator = '.'}) => switch (notation) {
    FractionNotation.fraction => '$numerator/$denominator',
    FractionNotation.mixed => _mixed(),
    FractionNotation.decimal => _decimal(decimalSeparator),
  };

  String _mixed() {
    final whole = numerator ~/ denominator;
    final remainder = numerator % denominator;
    if (remainder == 0) return '$whole';
    final part = ExactFraction(remainder, denominator);
    return whole == 0 ? '$part' : '$whole $part';
  }

  String _decimal(String separator) {
    final thousandths = numerator * 1000;
    if (thousandths % denominator != 0) {
      throw StateError('This fraction has no exact three-place decimal.');
    }
    final value = thousandths ~/ denominator;
    final whole = value ~/ 1000;
    final remainder = value % 1000;
    if (remainder == 0) return '$whole';
    final tail = remainder
        .toString()
        .padLeft(3, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    return '$whole$separator$tail';
  }
}

final class FractionMatchPanel {
  FractionMatchPanel(this.target, Iterable<FractionCard> cards)
    : cards = List.unmodifiable(cards);

  final FractionCard target;
  final List<FractionCard> cards;

  Set<int> get answers {
    final expected = target.value;
    return {
      for (final (index, card) in cards.indexed)
        if (card.value == expected) index,
    };
  }
}

final class FractionMatchDeck {
  FractionMatchDeck({required int seed, required FractionMatchTier tier})
    : panels = _generate(seed, tier);

  FractionMatchDeck.practice()
    : panels = List.unmodifiable([
        FractionMatchPanel(
          const FractionCard(3, 2, FractionNotation.mixed),
          const [
            FractionCard(6, 4),
            FractionCard(7, 4),
            FractionCard(15, 10, FractionNotation.decimal),
            FractionCard(9, 8, FractionNotation.mixed),
            FractionCard(3, 4),
            FractionCard(6, 5),
          ],
        ),
      ]);

  static const gameId = 'MAT09';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<FractionMatchPanel> panels;

  static List<FractionMatchPanel> _generate(int seed, FractionMatchTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _panel(random, tier, round.isOdd),
    ]);
  }

  static FractionMatchPanel _panel(
    SeededRandom random,
    FractionMatchTier tier,
    bool variant,
  ) {
    final advanced = tier == FractionMatchTier.advanced;
    const decimalDivisors = [2, 4, 5, 8, 10];
    final denominator = advanced
        ? decimalDivisors[random.next(decimalDivisors.length)]
        : 2 + random.next(tier.denominator - 1);
    final whole = (advanced || tier == FractionMatchTier.standard && variant)
        ? denominator
        : 0;
    final numerator = whole + 1 + random.next(denominator - 1);
    final target = FractionCard(
      numerator,
      denominator,
      advanced && variant ? FractionNotation.mixed : FractionNotation.fraction,
    );
    final valid = [
      for (
        var factor = 2;
        factor <= (advanced ? 3 : tier.matches + 1);
        factor++
      )
        FractionCard(numerator * factor, denominator * factor),
      if (advanced)
        FractionCard(numerator, denominator, FractionNotation.decimal),
    ];
    final decoys = [
      if (advanced) ...[
        FractionCard(
          2 * numerator + 1,
          2 * denominator,
          FractionNotation.mixed,
        ),
        FractionCard(
          numerator * 1000 ~/ denominator + 1,
          1000,
          FractionNotation.decimal,
        ),
      ],
      for (var factor = 2; factor <= 4; factor++) ...[
        FractionCard(numerator * factor - 1, denominator * factor),
        FractionCard(numerator * factor + 1, denominator * factor),
        FractionCard(numerator * factor, denominator * factor - 1),
        FractionCard(numerator * factor, denominator * factor + 1),
      ],
    ];
    final head = advanced ? decoys.take(2).toList() : <FractionCard>[];
    final tail = decoys.skip(head.length).toList();
    random.shuffle(tail);
    final reserved = {target.label(), ...valid.map((card) => card.label())};
    final cards = [
      ...valid,
      ...[
        for (final option in [...head, ...tail])
          if (option.value != target.value && reserved.add(option.label()))
            option,
      ].take(tier.cards - valid.length),
    ];
    random.shuffle(cards);
    return FractionMatchPanel(target, cards);
  }
}

final class FractionMatchRun implements RoundRun {
  FractionMatchRun(this.deck);

  static const scoreVersion = 1;
  static const checkAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final FractionMatchDeck deck;
  final _marked = <int>{};
  var _round = 0;
  var _hits = 0;
  var _matches = 0;
  var _misses = 0;
  var _extras = 0;
  var _reviewing = false;

  FractionMatchPanel get panel => deck.panels[round];
  Set<int> get marked => Set.unmodifiable(_marked);
  int get hits => _hits;
  int get matches => _matches;
  int get misses => _misses;
  int get extras => _extras;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.panels.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct =>
      reviewing &&
      _marked.length == panel.answers.length &&
      _marked.containsAll(panel.answers);
  @override
  int get points => (100 * hits / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return true;
    final index = int.tryParse(action);
    return index != null &&
        '$index' == action &&
        index >= 0 &&
        index < panel.cards.length;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _marked.clear();
        _reviewing = false;
      case checkAction:
        _reviewing = true;
        final solutions = panel.answers;
        _matches += _marked.intersection(solutions).length;
        _misses += solutions.difference(_marked).length;
        _extras += _marked.difference(solutions).length;
        if (correct) _hits++;
      default:
        final index = int.parse(action);
        if (!_marked.remove(index)) _marked.add(index);
    }
    return true;
  }
}

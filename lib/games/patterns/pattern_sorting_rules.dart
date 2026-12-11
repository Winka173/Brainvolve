import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../speed/color_rush_rules.dart' show RushCategory;
import '../speed/flash_compare_rules.dart' show FlashAttribute, FlashCard;

export '../speed/color_rush_rules.dart' show RushCategory;
export '../speed/flash_compare_rules.dart' show FlashAttribute, FlashCard;

enum PatternSortingTier {
  starter(rounds: 5, cards: 6, groups: 2),
  standard(rounds: 6, cards: 9, groups: 3),
  advanced(rounds: 6, cards: 12, groups: 4);

  const PatternSortingTier({
    required this.rounds,
    required this.cards,
    required this.groups,
  });

  final int rounds;
  final int cards;
  final int groups;
}

int feature(FlashCard card, FlashAttribute attribute) => switch (attribute) {
  FlashAttribute.shape => card.shape.index,
  FlashAttribute.colour => card.colour.index,
  FlashAttribute.count => card.count,
};

/// Whether [attribute] splits [cards] into exactly [groups] equal groups.
bool splits(List<FlashCard> cards, FlashAttribute attribute, int groups) {
  final sizes = <int, int>{};
  for (final card in cards) {
    sizes.update(feature(card, attribute), (n) => n + 1, ifAbsent: () => 1);
  }
  return sizes.length == groups &&
      sizes.values.every((n) => n == cards.length ~/ groups);
}

/// The partition as a canonical string: groups of card indices, sorted.
String partitionKey(List<int> labels) {
  final groups = <int, List<int>>{};
  for (final (index, label) in labels.indexed) {
    groups.putIfAbsent(label, () => []).add(index);
  }
  return (groups.values.map((g) => g.join('.')).toList()..sort()).join('|');
}

final class SortingPuzzle {
  SortingPuzzle(Iterable<FlashCard> cards, this.attribute, this.groups)
    : cards = List.unmodifiable(cards);

  final List<FlashCard> cards;

  /// The one feature that splits the cards into equal groups.
  final FlashAttribute attribute;
  final int groups;

  String get answerKey =>
      partitionKey([for (final card in cards) feature(card, attribute)]);
}

final class PatternSortingDeck {
  PatternSortingDeck({required int seed, required this.tier})
    : puzzles = _generate(seed, tier);

  PatternSortingDeck.practice()
    : tier = PatternSortingTier.starter,
      puzzles = List.unmodifiable([
        SortingPuzzle(
          const [
            FlashCard(RushCategory.amberCircle, RushCategory.blueSquare, 1),
            FlashCard(RushCategory.blueSquare, RushCategory.blueSquare, 2),
            FlashCard(RushCategory.roseDiamond, RushCategory.amberCircle, 2),
            FlashCard(RushCategory.amberCircle, RushCategory.amberCircle, 3),
          ],
          FlashAttribute.colour,
          2,
        ),
      ]);

  static const gameId = 'PAT13';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final PatternSortingTier tier;
  final List<SortingPuzzle> puzzles;

  static List<SortingPuzzle> _generate(int seed, PatternSortingTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _build(random, tier),
    ]);
  }

  static SortingPuzzle _build(SeededRandom random, PatternSortingTier tier) {
    final attributes = [
      FlashAttribute.shape,
      FlashAttribute.colour,
      if (tier.groups <= FlashCard.maxCount) FlashAttribute.count,
    ];
    while (true) {
      final attribute = attributes[random.next(attributes.length)];
      final range = attribute == FlashAttribute.count
          ? [for (var n = 1; n <= FlashCard.maxCount; n++) n]
          : [for (var i = 0; i < 4; i++) i];
      random.shuffle(range);
      final values = range.take(tier.groups).toList();
      final cards = <FlashCard>[];
      for (var i = 0; i < tier.cards; i++) {
        final value = values[i % tier.groups];
        var shape = RushCategory.values[random.next(4)];
        var colour = RushCategory.values[random.next(4)];
        var count = 1 + random.next(FlashCard.maxCount);
        switch (attribute) {
          case FlashAttribute.shape:
            shape = RushCategory.values[value];
          case FlashAttribute.colour:
            colour = RushCategory.values[value];
          case FlashAttribute.count:
            count = value;
        }
        cards.add(FlashCard(shape, colour, count));
      }
      // Cards are distinct, and no other feature splits them evenly as well.
      if (cards.toSet().length < cards.length) continue;
      if (FlashAttribute.values.any(
        (other) => other != attribute && splits(cards, other, tier.groups),
      )) {
        continue;
      }
      random.shuffle(cards);
      return SortingPuzzle(cards, attribute, tier.groups);
    }
  }
}

final class PatternSortingRun implements RoundRun {
  PatternSortingRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const clearAction = 'c';
  static const editLimit = 100;
  static const _cardBase = 0x0C00;
  static String moveAction(int card) => String.fromCharCode(_cardBase + card);

  final PatternSortingDeck deck;

  /// Group of each card: 0 for unsorted, then 1 to the number of groups.
  final _labels = <int>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  SortingPuzzle get puzzle => deck.puzzles[round];
  List<int> get labels => List.unmodifiable(_labels);
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;
  bool get allSorted => _labels.every((label) => label > 0);

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct =>
      reviewing && allSorted && partitionKey(_labels) == puzzle.answerKey;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return allSorted || exhausted;
    if (exhausted || action.length != 1) return false;
    if (action == clearAction) return _labels.any((label) => label > 0);
    final card = action.codeUnitAt(0) - _cardBase;
    return card >= 0 && card < _labels.length;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
      case checkAction:
        _reviewing = true;
        if (correct) _totalCorrect++;
      case clearAction:
        _edits++;
        _labels.fillRange(0, _labels.length, 0);
      default:
        _edits++;
        final card = action.codeUnitAt(0) - _cardBase;
        _labels[card] = _labels[card] % puzzle.groups + 1;
    }
    return true;
  }

  void _reset() {
    _labels
      ..clear()
      ..addAll(List.filled(puzzle.cards.length, 0));
    _edits = 0;
  }
}

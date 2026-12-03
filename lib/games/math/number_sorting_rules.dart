import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'exact_fraction.dart';

enum NumberSortingTier {
  starter(5, 5),
  standard(6, 7),
  advanced(8, 9);

  const NumberSortingTier(this.rounds, this.cards);
  final int rounds;
  final int cards;
}

enum SortedNotation { integer, fraction, decimal }

final class SortValue {
  const SortValue(this.numerator, this.denominator, this.notation);

  final int numerator;
  final int denominator;
  final SortedNotation notation;

  ExactFraction get exact => ExactFraction(numerator, denominator);

  String label(String separator) {
    final magnitude = numerator.abs();
    final sign = numerator < 0 ? '−' : '';
    return switch (notation) {
      SortedNotation.integer => '$sign$magnitude',
      SortedNotation.fraction => '$sign$magnitude/$denominator',
      SortedNotation.decimal =>
        '$sign${magnitude ~/ denominator}$separator'
            '${(magnitude % denominator).toString().padLeft(denominator.toString().length - 1, '0')}',
    };
  }

  int compareValue(SortValue other) =>
      (numerator * other.denominator).compareTo(other.numerator * denominator);
}

final class NumberSortingDeck {
  NumberSortingDeck({required int seed, required NumberSortingTier tier})
    : boards = _generate(seed, tier);

  const NumberSortingDeck.practice()
    : boards = const [
        [
          SortValue(6, 10, SortedNotation.decimal),
          SortValue(50, 100, SortedNotation.decimal),
          SortValue(-1, 1, SortedNotation.integer),
          SortValue(1, 2, SortedNotation.fraction),
          SortValue(-25, 100, SortedNotation.decimal),
        ],
      ];

  static const gameId = 'MAT14';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  final List<List<SortValue>> boards;

  static List<List<SortValue>> _generate(int seed, NumberSortingTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _board(random, tier),
    ]);
  }

  static List<SortValue> _board(SeededRandom random, NumberSortingTier tier) {
    final tail = 21 + random.next(24);
    final close = 2 * (10 + random.next(21)) + 1;
    final cards = switch (tier) {
      NumberSortingTier.starter => [
        SortValue(2 + random.next(4), 8, SortedNotation.fraction),
        SortValue(7 + random.next(3), 12, SortedNotation.fraction),
        SortValue(1 + random.next(2), 9, SortedNotation.fraction),
        const SortValue(0, 1, SortedNotation.integer),
        const SortValue(1, 1, SortedNotation.integer),
      ],
      NumberSortingTier.standard => [
        SortValue(close, 100, SortedNotation.decimal),
        SortValue(close, 100, SortedNotation.fraction),
        SortValue(close - 1, 100, SortedNotation.decimal),
        SortValue(close + 2, 100, SortedNotation.fraction),
        SortValue(tail, 10, SortedNotation.decimal),
        const SortValue(0, 1, SortedNotation.integer),
        const SortValue(2, 1, SortedNotation.integer),
      ],
      NumberSortingTier.advanced => [
        SortValue(-5 * close, 1000, SortedNotation.decimal),
        SortValue(-close, 200, SortedNotation.fraction),
        SortValue(-5 * close - 1, 1000, SortedNotation.decimal),
        SortValue(-5 * close + 1, 1000, SortedNotation.decimal),
        SortValue(-tail, 10, SortedNotation.decimal),
        SortValue(tail, 10, SortedNotation.decimal),
        SortValue(2 + random.next(4), 9, SortedNotation.fraction),
        const SortValue(-1, 1, SortedNotation.integer),
        const SortValue(0, 1, SortedNotation.integer),
      ],
    };
    random.shuffle(cards);
    if (_inversions(cards) == 0) {
      final first = cards.first;
      cards[0] = cards.last;
      cards[cards.length - 1] = first;
    }
    return List.unmodifiable(cards);
  }
}

int _inversions(List<SortValue> values) {
  var count = 0;
  for (var a = 0; a < values.length - 1; a++) {
    for (var b = a + 1; b < values.length; b++) {
      if (values[a].compareValue(values[b]) > 0) count++;
    }
  }
  return count;
}

final class NumberSortingRun implements RoundRun {
  NumberSortingRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const checkAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;
  static const _moveBase = 0x0100;
  static const _capacity = 10;
  static String moveAction(int from, int to) =>
      String.fromCharCode(_moveBase + from * _capacity + to);

  final NumberSortingDeck deck;
  late List<int> _order;
  var _round = 0;
  var _hits = 0;
  var _reviewing = false;

  List<SortValue> get board => deck.boards[round];
  List<int> get order => List.unmodifiable(_order);
  List<SortValue> get orderedValues => [
    for (final index in _order) board[index],
  ];
  int get inversions => _inversions(orderedValues);
  int get hits => _hits;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.boards.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && inversions == 0;
  @override
  int get points => (100 * hits / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return true;
    if (action.length != 1) return false;
    final code = action.codeUnitAt(0) - _moveBase;
    if (code < 0) return false;
    final from = code ~/ _capacity;
    final to = code % _capacity;
    return from != to && from < _order.length && to < _order.length;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reset();
      case checkAction:
        _reviewing = true;
        if (correct) _hits++;
      default:
        final code = action.codeUnitAt(0) - _moveBase;
        final value = _order.removeAt(code ~/ _capacity);
        _order.insert(code % _capacity, value);
    }
    return true;
  }

  void _reset() {
    _order = List.generate(board.length, (index) => index);
    _reviewing = false;
  }
}

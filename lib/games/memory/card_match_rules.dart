import '../framework/seeded_random.dart';

enum CardMatchTier {
  starter(pairs: 6, columns: 3),
  standard(pairs: 8, columns: 4),
  advanced(pairs: 10, columns: 4);

  const CardMatchTier({required this.pairs, required this.columns});

  final int pairs;
  final int columns;
}

enum CardSymbol {
  anchor,
  bolt,
  book,
  brush,
  cloud,
  diamond,
  bird,
  fish,
  flower,
  key,
  leaf,
  moon,
  mountain,
  plane,
  star,
  umbrella,
}

final class CardMatchDeck {
  CardMatchDeck({required int seed, required CardMatchTier tier})
    : columns = tier.columns,
      cards = _generate(seed, tier.pairs);

  const CardMatchDeck.practice()
    : columns = 2,
      cards = const [
        CardSymbol.star,
        CardSymbol.leaf,
        CardSymbol.leaf,
        CardSymbol.star,
      ];

  static const gameId = 'MEM03';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final int columns;
  final List<CardSymbol> cards;

  int get pairs => cards.length ~/ 2;

  static List<CardSymbol> _generate(int seed, int pairs) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final symbols = [...CardSymbol.values];
    random.shuffle(symbols);
    final cards = <CardSymbol>[
      for (final symbol in symbols.take(pairs)) ...[symbol, symbol],
    ];
    random.shuffle(cards);
    return List.unmodifiable(cards);
  }
}

final class CardMatchRun {
  CardMatchRun(this.deck);

  static const scoreVersion = 1;
  static const maxAttempts = 120;
  static const advanceAction = '-';

  final CardMatchDeck deck;
  final _matched = <int>{};
  int? _first;
  int? _second;
  int _attempts = 0;

  int? get first => _first;
  int? get second => _second;
  int get attempts => _attempts;
  int get pairsMatched => _matched.length ~/ 2;
  bool get matchedLast => _second != null && _matched.contains(_second);
  bool get complete => pairsMatched == deck.pairs || attempts == maxAttempts;
  bool get reviewing => _second != null;

  int get points => attempts == 0
      ? 0
      : (100 * pairsMatched * pairsMatched / (deck.pairs * attempts)).round();

  bool isMatched(int card) => _matched.contains(card);
  bool isRevealed(int card) =>
      card == first || card == second || isMatched(card);

  bool canFlip(int card) =>
      !complete &&
      !reviewing &&
      card >= 0 &&
      card < deck.cards.length &&
      !isRevealed(card);

  bool flip(int card) {
    if (!canFlip(card)) return false;
    if (_first case final previous?) {
      _second = card;
      _attempts++;
      if (deck.cards[previous] == deck.cards[card]) {
        _matched.addAll([previous, card]);
      }
    } else {
      _first = card;
    }
    return true;
  }

  bool continuePlaying() {
    if (!reviewing || complete) return false;
    _first = null;
    _second = null;
    return true;
  }

  bool apply(String action) {
    if (action == advanceAction) return continuePlaying();
    final card = int.tryParse(action, radix: 20);
    return action.length == 1 &&
        card != null &&
        card.toRadixString(20) == action &&
        flip(card);
  }
}

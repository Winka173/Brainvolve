import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'language_choice.dart';
import 'sentence_order_content.dart';

export 'language_choice.dart' show ContentLanguage;

enum SentenceOrderTier {
  starter(rounds: 6),
  standard(rounds: 8),
  advanced(rounds: 10);

  const SentenceOrderTier({required this.rounds});

  final int rounds;
}

/// One sentence: its fragments and every accepted order of them.
final class SentenceItem {
  SentenceItem(Iterable<List<String>> orders)
    : orders = List.unmodifiable(orders.map(List<String>.unmodifiable));

  final List<List<String>> orders;

  List<String> get fragments => orders.first;

  bool accepts(List<String> sequence) => orders.any(
    (order) =>
        order.length == sequence.length &&
        [
          for (var i = 0; i < order.length; i++) order[i] == sequence[i],
        ].every((same) => same),
  );
}

List<SentenceItem> parseSentences(String source) => [
  for (final line in source.split('\n'))
    if (line.trim().isNotEmpty)
      SentenceItem([
        for (final order in line.split('||'))
          [for (final part in order.split('/')) part.trim()],
      ]),
];

final sentences = {
  ContentLanguage.english: parseSentences(englishSentences),
  ContentLanguage.vietnamese: parseSentences(vietnameseSentences),
};

/// A sentence to rebuild and the fragments in the order they are offered.
final class OrderPuzzle {
  OrderPuzzle(this.item, Iterable<String> shuffled)
    : shuffled = List.unmodifiable(shuffled);

  final SentenceItem item;
  final List<String> shuffled;
}

final class SentenceOrderDeck {
  SentenceOrderDeck({required this.seed, required this.tier}) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
  }

  static const gameId = 'LAN06';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final int seed;
  final SentenceOrderTier tier;

  /// Puzzles for [language]; offered fragments are never already in an
  /// accepted order.
  List<OrderPuzzle> build(ContentLanguage language) {
    final random = SeededRandom(seed);
    final items = sentences[language]!;
    final order = [for (var i = 0; i < items.length; i++) i];
    random.shuffle(order);
    return [
      for (final i in order.take(tier.rounds))
        () {
          final item = items[i];
          final shuffled = [...item.fragments];
          do {
            random.shuffle(shuffled);
          } while (item.accepts(shuffled));
          return OrderPuzzle(item, shuffled);
        }(),
    ];
  }

  static List<OrderPuzzle> practice(ContentLanguage language) {
    final item = sentences[language]!.first;
    return [OrderPuzzle(item, item.fragments.reversed)];
  }
}

final class SentenceOrderRun implements RoundRun {
  SentenceOrderRun(SentenceOrderDeck this.deck)
    : _build = deck.build,
      _rounds = deck.tier.rounds;

  SentenceOrderRun.practice()
    : deck = null,
      _build = SentenceOrderDeck.practice,
      _rounds = 1;

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const undoAction = 'z';
  static const editLimit = 40;
  static const _pieceBase = 0x0C00;
  static String pieceAction(int index) =>
      String.fromCharCode(_pieceBase + index);

  final SentenceOrderDeck? deck;
  final List<OrderPuzzle> Function(ContentLanguage) _build;
  final int _rounds;
  ContentLanguage? _language;
  List<OrderPuzzle>? _puzzles;
  final _placed = <int>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  ContentLanguage? get language => _language;
  OrderPuzzle get puzzle => _puzzles![_round];

  /// Indexes into [OrderPuzzle.shuffled], in the order placed.
  List<int> get placed => List.unmodifiable(_placed);
  List<String> get sentence => [for (final i in _placed) puzzle.shuffled[i]];
  int get totalCorrect => _totalCorrect;
  bool get exhausted => _edits >= editLimit;

  @override
  int get round => _round;
  @override
  int get roundCount => _puzzles?.length ?? _rounds;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && puzzle.item.accepts(sentence);
  @override
  bool get complete => reviewing && _round + 1 == roundCount;
  @override
  int get points => (100 * _totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (_puzzles == null) {
      return ContentLanguage.values.any((l) => l.action == action);
    }
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) {
      return _placed.length == puzzle.shuffled.length || exhausted;
    }
    if (exhausted) return false;
    if (action == undoAction) return _placed.isNotEmpty;
    if (action.length != 1) return false;
    final i = action.codeUnitAt(0) - _pieceBase;
    return i >= 0 && i < puzzle.shuffled.length && !_placed.contains(i);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (_puzzles == null) {
      _language = ContentLanguage.values.firstWhere((l) => l.action == action);
      _puzzles = _build(_language!);
      return true;
    }
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _placed.clear();
        _edits = 0;
      case checkAction:
        _reviewing = true;
        if (correct) _totalCorrect++;
      case undoAction:
        _edits++;
        _placed.removeLast();
      default:
        _edits++;
        _placed.add(action.codeUnitAt(0) - _pieceBase);
    }
    return true;
  }
}

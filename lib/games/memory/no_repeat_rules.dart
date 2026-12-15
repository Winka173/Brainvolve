import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

/// No Repeat: each turn the treasures are shuffled; open one you have not
/// opened yet. Based on the self-ordered pointing task.
enum NoRepeatTier {
  starter(4),
  standard(6),
  advanced(8);

  const NoRepeatTier(this.items);

  /// Treasures in play, and turns per run.
  final int items;
}

final class NoRepeatDeck {
  NoRepeatDeck({required int seed, required this.tier})
    : layouts = _generate(seed, tier.items);

  NoRepeatDeck.practice()
    : tier = NoRepeatTier.starter,
      layouts = List.unmodifiable([
        List<int>.unmodifiable([2, 0, 3, 1]),
        List<int>.unmodifiable([1, 3, 0, 2]),
      ]);

  static const gameId = 'MEM22';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final NoRepeatTier tier;

  /// For each turn, the treasure shown in each slot.
  final List<List<int>> layouts;

  static List<List<int>> _generate(int seed, int items) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var turn = 0; turn < items; turn++)
        () {
          final order = List.generate(items, (i) => i);
          random.shuffle(order);
          return List<int>.unmodifiable(order);
        }(),
    ]);
  }
}

/// Single-character actions: a slot digit opens that treasure, then
/// [advanceAction] moves to the next shuffle.
final class NoRepeatRun implements RoundRun {
  NoRepeatRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;

  final NoRepeatDeck deck;
  final _opened = <int>[];
  var _round = 0;
  var _right = 0;
  int? _pick;

  List<int> get layout => deck.layouts[_round];
  int? get pickedSlot => _pick;
  int get totalRight => _right;

  /// Treasures opened on earlier turns.
  Set<int> get opened => _opened.take(_round).toSet();

  @override
  int get round => _round;
  @override
  int get roundCount => deck.layouts.length;
  @override
  bool get reviewing => _pick != null;
  @override
  bool get correct => reviewing && !opened.contains(layout[_pick!]);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * _right / roundCount).round();

  @override
  bool canApply(String action) {
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing || action.length != 1) return false;
    final slot = action.codeUnitAt(0) - 48;
    return slot >= 0 && slot < layout.length;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (action == advanceAction) {
      _round++;
      _pick = null;
      return true;
    }
    _pick = action.codeUnitAt(0) - 48;
    if (correct) _right++;
    _opened.add(layout[_pick!]);
    return true;
  }
}

const noRepeatScoreVersion = NoRepeatRun.scoreVersion;

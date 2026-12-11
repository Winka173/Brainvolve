import '../framework/seeded_random.dart';
import '../framework/timed_choice.dart';

export '../framework/timed_choice.dart' show TimedChoiceMode, TimedChoiceRun;

enum DualArithmeticTier {
  starter(blocks: 2, items: 10, interleave: false, options: 3, windowMs: 5000),
  standard(blocks: 3, items: 12, interleave: true, options: 4, windowMs: 4500),
  advanced(blocks: 3, items: 14, interleave: true, options: 4, windowMs: 4000);

  const DualArithmeticTier({
    required this.blocks,
    required this.items,
    required this.interleave,
    required this.options,
    required this.windowMs,
  });

  final int blocks;
  final int items;

  /// Whether streams take turns at random instead of strictly alternating.
  final bool interleave;
  final int options;
  final int windowMs;
}

/// One step: stream [stream] (0 is A, 1 is B) changes by [change].
final class ArithmeticItem implements TimedTrial {
  const ArithmeticItem({
    required this.starts,
    required this.stream,
    required this.change,
    required this.before,
    required this.choices,
    required this.windowMs,
  });

  /// Both streams' totals at the start of the block.
  final (int, int) starts;
  final int stream;
  final int change;

  /// This stream's total before the change.
  final int before;
  final List<int> choices;
  @override
  final int windowMs;

  int get result => before + change;

  @override
  int get optionCount => choices.length;
  @override
  int get answerIndex => choices.indexOf(result);
}

final class DualArithmeticDeck {
  DualArithmeticDeck({required int seed, required DualArithmeticTier tier})
    : blocks = _generate(seed, tier);

  DualArithmeticDeck.practice()
    : blocks = List.unmodifiable([
        [
          for (final (stream, change, before, choices) in const [
            (0, 3, 10, [13, 7, 6]),
            (1, -2, 5, [3, 7, 11]),
            (0, 4, 13, [9, 17, 3]),
          ])
            ArithmeticItem(
              starts: (10, 5),
              stream: stream,
              change: change,
              before: before,
              choices: choices,
              windowMs: 6000,
            ),
        ],
      ]);

  static const gameId = 'MUL06';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<List<ArithmeticItem>> blocks;

  static List<List<ArithmeticItem>> _generate(
    int seed,
    DualArithmeticTier tier,
  ) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++)
        List<ArithmeticItem>.unmodifiable(_block(random, tier)),
    ]);
  }

  /// Streams alternate or interleave with equal turns. Distractors are the
  /// other stream's new total, the change applied the wrong way, and a near
  /// miss, so each mistake has a typical cause.
  static List<ArithmeticItem> _block(
    SeededRandom random,
    DualArithmeticTier tier,
  ) {
    final starts = (10 + random.next(11), 10 + random.next(11));
    final totals = [starts.$1, starts.$2];
    final order = tier.interleave
        ? balancedOrder(random, tier.items, 2)
        : [for (var i = 0; i < tier.items; i++) i % 2];
    final items = <ArithmeticItem>[];
    for (final stream in order) {
      final before = totals[stream];
      // Keep totals between 1 and 40 so every answer stays positive.
      final options = [
        for (var c = -9; c <= 9; c++)
          if (c != 0 && before + c >= 1 && before + c <= 40) c,
      ];
      final change = options[random.next(options.length)];
      final result = before + change;
      final other = totals[1 - stream];
      final lures = <int>{
        if (other != result) other,
        if (before - change != result && before - change >= 0) before - change,
        result + (random.next(2) == 0 ? 1 : -1),
        result + (random.next(2) == 0 ? 10 : -10),
      }..removeWhere((v) => v < 0 || v == result);
      final pool = lures.toList();
      while (pool.length < tier.options - 1) {
        final v = result + random.next(7) - 3;
        if (v >= 0 && v != result && !pool.contains(v)) pool.add(v);
      }
      final choices = [result, ...pool.take(tier.options - 1)];
      random.shuffle(choices);
      items.add(
        ArithmeticItem(
          starts: starts,
          stream: stream,
          change: change,
          before: before,
          choices: List.unmodifiable(choices),
          windowMs: tier.windowMs,
        ),
      );
      totals[stream] = result;
    }
    return items;
  }
}

final class DualArithmeticRun extends TimedChoiceRun<ArithmeticItem> {
  DualArithmeticRun(this.deck, TimedChoiceMode mode) : super(deck.blocks, mode);

  static const scoreVersion = 1;
  static const showAction = TimedChoiceRun.showAction;
  static const expireAction = TimedChoiceRun.expireAction;
  static const advanceAction = TimedChoiceRun.advanceAction;
  static String answerAction(int index) => TimedChoiceRun.answerAction(index);

  final DualArithmeticDeck deck;
}

import '../framework/seeded_random.dart';
import '../framework/timed_choice.dart';
import '../speed/color_rush_rules.dart' show RushCategory;

export '../framework/timed_choice.dart' show TimedChoiceMode, TimedChoiceRun;
export '../speed/color_rush_rules.dart' show RushCategory;

enum SignalManagerTier {
  starter(blocks: 2, items: 12, maxSignals: 1, windowMs: 3000),
  standard(blocks: 3, items: 16, maxSignals: 2, windowMs: 2600),
  advanced(blocks: 3, items: 16, maxSignals: 3, windowMs: 2300);

  const SignalManagerTier({
    required this.blocks,
    required this.items,
    required this.maxSignals,
    required this.windowMs,
  });

  final int blocks;
  final int items;

  /// Most signals shown at once.
  final int maxSignals;
  final int windowMs;
}

/// Signals shown together in three slots; the answer is the shown signal
/// that comes first in the block's priority order.
final class SignalItem implements TimedTrial {
  const SignalItem({
    required this.priority,
    required this.slots,
    required this.windowMs,
  });

  /// All four signal types, highest priority first.
  final List<RushCategory> priority;

  /// Three slots, each empty or showing a signal.
  final List<RushCategory?> slots;
  @override
  final int windowMs;

  RushCategory get winner => priority.firstWhere(slots.contains);

  @override
  int get optionCount => RushCategory.values.length;

  /// Options are the four signal types in their fixed order.
  @override
  int get answerIndex => winner.index;
}

final class SignalManagerDeck {
  SignalManagerDeck({required int seed, required SignalManagerTier tier})
    : blocks = _generate(seed, tier);

  SignalManagerDeck.practice()
    : blocks = List.unmodifiable([
        [
          for (final slots in const [
            [RushCategory.greenTriangle, null, null],
            [null, RushCategory.amberCircle, RushCategory.greenTriangle],
            [RushCategory.roseDiamond, null, RushCategory.blueSquare],
          ])
            SignalItem(
              priority: const [
                RushCategory.amberCircle,
                RushCategory.blueSquare,
                RushCategory.greenTriangle,
                RushCategory.roseDiamond,
              ],
              slots: slots,
              windowMs: 4000,
            ),
        ],
      ]);

  static const gameId = 'MUL07';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<List<SignalItem>> blocks;

  static List<List<SignalItem>> _generate(int seed, SignalManagerTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++)
        List<SignalItem>.unmodifiable(_block(random, tier)),
    ]);
  }

  /// Winners are balanced across the four types. Extra signals always rank
  /// below the winner, so the answer is decided by priority alone, and the
  /// lowest-ranked type can only win when shown by itself.
  static List<SignalItem> _block(SeededRandom random, SignalManagerTier tier) {
    final priority = [...RushCategory.values];
    random.shuffle(priority);
    final winners = balancedOrder(random, tier.items, 4);
    return [
      for (final w in winners)
        () {
          final winner = RushCategory.values[w];
          final rank = priority.indexOf(winner);
          final lower = priority.sublist(rank + 1);
          random.shuffle(lower);
          final extra = lower.take(
            random.next(tier.maxSignals).clamp(0, lower.length),
          );
          final shown = <RushCategory?>[winner, ...extra];
          while (shown.length < 3) {
            shown.add(null);
          }
          random.shuffle(shown);
          return SignalItem(
            priority: List.unmodifiable(priority),
            slots: List.unmodifiable(shown),
            windowMs: tier.windowMs,
          );
        }(),
    ];
  }
}

final class SignalManagerRun extends TimedChoiceRun<SignalItem> {
  SignalManagerRun(this.deck, TimedChoiceMode mode) : super(deck.blocks, mode);

  static const scoreVersion = 1;
  static const showAction = TimedChoiceRun.showAction;
  static const expireAction = TimedChoiceRun.expireAction;
  static const advanceAction = TimedChoiceRun.advanceAction;
  static String answerAction(int index) => TimedChoiceRun.answerAction(index);

  final SignalManagerDeck deck;
}

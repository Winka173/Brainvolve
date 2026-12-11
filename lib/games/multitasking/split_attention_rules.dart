import '../framework/seeded_random.dart';
import '../framework/timed_choice.dart';
import '../speed/color_rush_rules.dart' show RushCategory;

export '../framework/timed_choice.dart' show TimedChoiceMode, TimedChoiceRun;
export '../speed/color_rush_rules.dart' show RushCategory;

enum SplitAttentionTier {
  starter(blocks: 2, items: 12, both: false, windowMs: 3000),
  standard(blocks: 3, items: 15, both: false, windowMs: 2500),
  advanced(blocks: 3, items: 16, both: true, windowMs: 2200);

  const SplitAttentionTier({
    required this.blocks,
    required this.items,
    required this.both,
    required this.windowMs,
  });

  final int blocks;
  final int items;

  /// Whether both zones can show their target at once.
  final bool both;
  final int windowMs;
}

/// Answers in order: left zone, right zone, neither, both.
enum SplitAnswer { left, right, neither, both }

/// Each zone watches for its own target; the targets change each block.
final class SplitItem implements TimedTrial {
  const SplitItem({
    required this.leftTarget,
    required this.rightTarget,
    required this.left,
    required this.right,
    required this.optionCount,
    required this.windowMs,
  });

  final RushCategory leftTarget;
  final RushCategory rightTarget;

  /// The token shown in each zone.
  final RushCategory left;
  final RushCategory right;
  @override
  final int optionCount;
  @override
  final int windowMs;

  static SplitAnswer answerFor(bool leftHit, bool rightHit) =>
      leftHit && rightHit
      ? SplitAnswer.both
      : leftHit
      ? SplitAnswer.left
      : rightHit
      ? SplitAnswer.right
      : SplitAnswer.neither;

  SplitAnswer get answer => answerFor(left == leftTarget, right == rightTarget);

  /// Whether a zone shows the other zone's target, a tempting wrong answer.
  bool get crossLure => left == rightTarget || right == leftTarget;

  @override
  int get answerIndex => answer.index;
}

final class SplitAttentionDeck {
  SplitAttentionDeck({required int seed, required SplitAttentionTier tier})
    : blocks = _generate(seed, tier);

  SplitAttentionDeck.practice()
    : blocks = List.unmodifiable([
        [
          for (final (left, right) in const [
            (RushCategory.amberCircle, RushCategory.greenTriangle),
            (RushCategory.greenTriangle, RushCategory.blueSquare),
            (RushCategory.roseDiamond, RushCategory.greenTriangle),
          ])
            SplitItem(
              leftTarget: RushCategory.amberCircle,
              rightTarget: RushCategory.blueSquare,
              left: left,
              right: right,
              optionCount: 3,
              windowMs: 4000,
            ),
        ],
      ]);

  static const gameId = 'MUL02';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<List<SplitItem>> blocks;

  static List<List<SplitItem>> _generate(int seed, SplitAttentionTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++)
        List<SplitItem>.unmodifiable(_block(random, tier)),
    ]);
  }

  /// A block with balanced answers, where a third of the misses in each zone
  /// show the other zone's target as a lure.
  static List<SplitItem> _block(SeededRandom random, SplitAttentionTier tier) {
    final options = tier.both ? 4 : 3;
    final targets = [...RushCategory.values];
    random.shuffle(targets);
    final leftTarget = targets[0];
    final rightTarget = targets[1];
    final answers = balancedOrder(random, tier.items, options);
    RushCategory pick(RushCategory target, RushCategory lure, bool hit) {
      if (hit) return target;
      if (random.next(3) == 0) return lure;
      final others = [
        for (final c in RushCategory.values)
          if (c != target && c != lure) c,
      ];
      return others[random.next(others.length)];
    }

    return [
      for (final a in answers)
        SplitItem(
          leftTarget: leftTarget,
          rightTarget: rightTarget,
          left: pick(
            leftTarget,
            rightTarget,
            a == SplitAnswer.left.index || a == SplitAnswer.both.index,
          ),
          right: pick(
            rightTarget,
            leftTarget,
            a == SplitAnswer.right.index || a == SplitAnswer.both.index,
          ),
          optionCount: options,
          windowMs: tier.windowMs,
        ),
    ];
  }
}

final class SplitAttentionRun extends TimedChoiceRun<SplitItem> {
  SplitAttentionRun(this.deck, TimedChoiceMode mode) : super(deck.blocks, mode);

  static const scoreVersion = 1;
  static const showAction = TimedChoiceRun.showAction;
  static const expireAction = TimedChoiceRun.expireAction;
  static const advanceAction = TimedChoiceRun.advanceAction;
  static String answerAction(int index) => TimedChoiceRun.answerAction(index);

  final SplitAttentionDeck deck;
}

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

/// Tower Stack: a block slides back and forth above the tower; tap to drop
/// it. Whatever overhangs the block below is cut off, so the tower narrows
/// unless the drop lines up. Reach the target height.
enum TowerStackTier {
  starter(8, 2600),
  standard(12, 2000),
  advanced(16, 1500);

  const TowerStackTier(this.target, this.sweepMs);

  final int target;

  /// Time for the sliding block to cross the board once.
  final int sweepMs;
}

/// A block's left edge and width on a board [TowerStack.width] units wide.
typedef StackBlock = ({int left, int width});

final class TowerStackDeck {
  TowerStackDeck({required this.seed, required this.tier}) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
  }

  TowerStackDeck.practice() : seed = 1, tier = TowerStackTier.starter;

  static const gameId = 'SPA16';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  static const width = 60;
  static const startWidth = 24;

  final int seed;
  final TowerStackTier tier;

  /// Which side each new block starts sliding from (seeded).
  late final List<bool> fromLeft = () {
    final random = SeededRandom(seed);
    return List<bool>.unmodifiable([
      for (var i = 0; i < tier.target; i++) random.next(2) == 0,
    ]);
  }();
}

/// Single-character actions: a drop at left edge `x` is
/// `String.fromCharCode(48 + x)`. A drop within one unit of the block below
/// snaps to it and keeps the full width.
final class TowerStackRun implements RoundRun {
  TowerStackRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String dropAction(int left) => String.fromCharCode(48 + left);

  final TowerStackDeck deck;
  final _blocks = <StackBlock>[
    (
      left: (TowerStackDeck.width - TowerStackDeck.startWidth) ~/ 2,
      width: TowerStackDeck.startWidth,
    ),
  ];
  var _missed = false;
  var _perfect = 0;

  List<StackBlock> get blocks => List.unmodifiable(_blocks);
  StackBlock get top => _blocks.last;

  /// Blocks stacked on the base.
  int get height => _blocks.length - 1;
  int get perfectDrops => _perfect;
  bool get missed => _missed;

  /// The block now sliding: as wide as the top of the tower.
  int get nextWidth => top.width;
  bool get nextFromLeft => deck.fromLeft[height.clamp(0, deck.tier.target - 1)];

  @override
  int get round => 0;
  @override
  int get roundCount => 1;
  @override
  bool get reviewing => _missed || height >= deck.tier.target;
  @override
  bool get correct => reviewing && !_missed;
  @override
  bool get complete => reviewing;
  @override
  int get points => (100 * height / deck.tier.target).round();

  @override
  bool canApply(String action) {
    if (reviewing || action.length != 1) return false;
    final x = action.codeUnitAt(0) - 48;
    return x >= 0 && x + nextWidth <= TowerStackDeck.width;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    var x = action.codeUnitAt(0) - 48;
    final below = top;
    if ((x - below.left).abs() <= 1) {
      x = below.left;
      _perfect++;
    }
    final left = x > below.left ? x : below.left;
    final right = x + nextWidth < below.left + below.width
        ? x + nextWidth
        : below.left + below.width;
    if (right <= left) {
      _missed = true;
    } else {
      _blocks.add((left: left, width: right - left));
    }
    return true;
  }
}

const towerStackScoreVersion = TowerStackRun.scoreVersion;

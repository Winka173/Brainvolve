import '../framework/seeded_random.dart';
import '../framework/timed_choice.dart';
import '../spatial/shape_transformation_rules.dart';

export '../framework/timed_choice.dart' show TimedChoiceMode, TimedChoiceRun;
export '../spatial/shape_transformation_rules.dart' show GridShape;

enum SymbolSprintTier {
  starter(blocks: 2, items: 12, targets: 1, similar: false, windowMs: 2400),
  standard(blocks: 3, items: 16, targets: 1, similar: true, windowMs: 1900),
  advanced(blocks: 3, items: 18, targets: 2, similar: true, windowMs: 1700);

  const SymbolSprintTier({
    required this.blocks,
    required this.items,
    required this.targets,
    required this.similar,
    required this.windowMs,
  });

  final int blocks;
  final int items;

  /// Symbols that count as a match in each block.
  final int targets;

  /// Whether non-matching symbols include turned and mirrored targets.
  final bool similar;
  final int windowMs;
}

final class SymbolItem implements TimedTrial {
  SymbolItem(this.symbol, Iterable<GridShape> targets, this.windowMs)
    : targets = List.unmodifiable(targets);

  final GridShape symbol;
  final List<GridShape> targets;
  @override
  final int windowMs;

  bool get matches =>
      targets.any((target) => target.signature == symbol.signature);

  @override
  int get optionCount => 2;
  @override
  int get answerIndex => matches ? 0 : 1;
}

final class SymbolSprintDeck {
  SymbolSprintDeck({required int seed, required SymbolSprintTier tier})
    : blocks = _generate(seed, tier);

  SymbolSprintDeck.practice() : blocks = List.unmodifiable([_practice()]);

  static const gameId = 'SPD05';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  static const cells = 5;

  final List<List<SymbolItem>> blocks;

  static List<SymbolItem> _practice() {
    final target = GridShape(const [(0, 0), (1, 0), (2, 0), (2, 1), (1, 1)]);
    final other = GridShape(const [(0, 1), (1, 0), (1, 1), (1, 2), (2, 2)]);
    return List.unmodifiable([
      for (final shape in [target, other, other, target])
        SymbolItem(shape, [target], 4000),
    ]);
  }

  static List<List<SymbolItem>> _generate(int seed, SymbolSprintTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var block = 0; block < tier.blocks; block++)
        List<SymbolItem>.unmodifiable(_block(random, tier)),
    ]);
  }

  static List<SymbolItem> _block(SeededRandom random, SymbolSprintTier tier) {
    // Targets are distinct shapes, not turns of one another.
    final targets = <GridShape>[];
    final families = <String>{};
    while (targets.length < tier.targets) {
      final shape = ShapeTransformationDeck.asymmetric(random, cells);
      final family =
          (shape.images.map((image) => image.signature).toList()..sort()).first;
      if (families.add(family)) targets.add(shape);
    }
    final hits = {for (final target in targets) target.signature};
    final similar = [
      for (final target in targets)
        for (final image in target.images)
          if (!hits.contains(image.signature)) image,
    ];
    final others = <GridShape>[];
    while (others.length < 6) {
      final shape = ShapeTransformationDeck.asymmetric(random, cells);
      final family =
          (shape.images.map((image) => image.signature).toList()..sort()).first;
      if (!families.contains(family)) others.add(shape);
    }
    final items = <SymbolItem>[];
    var lastSymbol = '';
    for (final kind in balancedOrder(random, tier.items, 2)) {
      GridShape pick() {
        if (kind == 0) return targets[random.next(targets.length)];
        final pool = tier.similar && random.next(3) > 0 ? similar : others;
        return pool[random.next(pool.length)];
      }

      var symbol = pick();
      for (
        var tries = 0;
        symbol.signature == lastSymbol && tries < 8;
        tries++
      ) {
        symbol = pick();
      }
      lastSymbol = symbol.signature;
      items.add(SymbolItem(symbol, targets, tier.windowMs));
    }
    return items;
  }
}

final class SymbolSprintRun extends TimedChoiceRun<SymbolItem> {
  SymbolSprintRun(this.deck, TimedChoiceMode mode) : super(deck.blocks, mode);

  static const scoreVersion = 1;
  static const showAction = TimedChoiceRun.showAction;
  static const expireAction = TimedChoiceRun.expireAction;
  static const advanceAction = TimedChoiceRun.advanceAction;
  static String answerAction(int index) => TimedChoiceRun.answerAction(index);

  final SymbolSprintDeck deck;
}

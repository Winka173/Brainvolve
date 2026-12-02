import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../memory/memory_matrix_rules.dart';

enum VisualFilterTier {
  starter(4, 8, 3),
  standard(5, 12, 4),
  advanced(6, 15, 6);

  const VisualFilterTier(this.rounds, this.tiles, this.targets);
  final int rounds;
  final int tiles;
  final int targets;
}

enum FilterJoin { both, either, exactlyOne }

typedef FilterTile = ({MatrixShape shape, MatrixTexture texture, int quantity});

final class VisualFilterRule {
  const VisualFilterRule(this.shape, this.texture, this.join, [this.excluded]);

  final MatrixShape shape;
  final MatrixTexture texture;
  final FilterJoin join;
  final int? excluded;

  bool accepts(FilterTile tile) {
    if (tile.quantity == excluded) return false;
    final sameShape = tile.shape == shape;
    final sameTexture = tile.texture == texture;
    return switch (join) {
      FilterJoin.both => sameShape && sameTexture,
      FilterJoin.either => sameShape || sameTexture,
      FilterJoin.exactlyOne => sameShape != sameTexture,
    };
  }
}

final class FilterPanel {
  FilterPanel(this.rule, Iterable<FilterTile> tiles)
    : tiles = List.unmodifiable(tiles);

  final VisualFilterRule rule;
  final List<FilterTile> tiles;

  Set<int> get matches => {
    for (final (index, tile) in tiles.indexed)
      if (rule.accepts(tile)) index,
  };
}

final class VisualFilterDeck {
  VisualFilterDeck({required int seed, required VisualFilterTier tier})
    : panels = _generate(seed, tier);

  VisualFilterDeck.practice()
    : panels = List.unmodifiable([
        FilterPanel(
          const VisualFilterRule(
            MatrixShape.circle,
            MatrixTexture.stripes,
            FilterJoin.exactlyOne,
            3,
          ),
          const [
            (
              shape: MatrixShape.circle,
              texture: MatrixTexture.stripes,
              quantity: 1,
            ),
            (
              shape: MatrixShape.square,
              texture: MatrixTexture.stripes,
              quantity: 2,
            ),
            (
              shape: MatrixShape.circle,
              texture: MatrixTexture.dots,
              quantity: 3,
            ),
            (
              shape: MatrixShape.circle,
              texture: MatrixTexture.solid,
              quantity: 2,
            ),
            (
              shape: MatrixShape.triangle,
              texture: MatrixTexture.dots,
              quantity: 1,
            ),
            (
              shape: MatrixShape.diamond,
              texture: MatrixTexture.stripes,
              quantity: 3,
            ),
          ],
        ),
      ]);

  static const gameId = 'ATT14';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<FilterPanel> panels;

  static final _universe = [
    for (final shape in MatrixShape.values)
      for (final texture in MatrixTexture.values)
        for (var quantity = 1; quantity <= 3; quantity++)
          (shape: shape, texture: texture, quantity: quantity),
  ];

  static List<FilterPanel> _generate(int seed, VisualFilterTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final flip = random.next(2);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _panel(random, tier, flip == round % 2),
    ]);
  }

  static FilterPanel _panel(
    SeededRandom random,
    VisualFilterTier tier,
    bool either,
  ) {
    final rule = VisualFilterRule(
      MatrixShape.values[random.next(MatrixShape.values.length)],
      MatrixTexture.values[random.next(MatrixTexture.values.length)],
      tier == VisualFilterTier.starter
          ? FilterJoin.both
          : either
          ? FilterJoin.either
          : FilterJoin.exactlyOne,
      tier == VisualFilterTier.advanced ? 1 + random.next(3) : null,
    );
    final choices = _universe.toList();
    random.shuffle(choices);
    final validExamples = <int, FilterTile>{};
    final validSpare = <FilterTile>[];
    final decoyExamples = <int, FilterTile>{};
    final decoySpare = <FilterTile>[];
    for (final tile in choices) {
      final valid = rule.accepts(tile);
      final examples = valid ? validExamples : decoyExamples;
      final spare = valid ? validSpare : decoySpare;
      final attributes =
          (tile.shape == rule.shape ? 1 : 0) +
          (tile.texture == rule.texture ? 2 : 0) +
          (tile.quantity == rule.excluded ? 4 : 0);
      if (examples.containsKey(attributes)) {
        spare.add(tile);
      } else {
        examples[attributes] = tile;
      }
    }
    final tiles = [
      ...[...validExamples.values, ...validSpare].take(tier.targets),
      ...[
        ...decoyExamples.values,
        ...decoySpare,
      ].take(tier.tiles - tier.targets),
    ];
    random.shuffle(tiles);
    return FilterPanel(rule, tiles);
  }
}

final class VisualFilterRun implements RoundRun {
  VisualFilterRun(this.deck);

  static const scoreVersion = 1;
  static const checkAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;
  static String mark(int index) => index.toRadixString(36);

  final VisualFilterDeck deck;
  final _picks = <int>{};
  var _round = 0;
  var _reviewing = false;
  var _hits = 0;
  var _misses = 0;
  var _falseMarks = 0;

  FilterPanel get panel => deck.panels[round];
  Set<int> get picked => Set.unmodifiable(_picks);
  int get hits => _hits;
  int get misses => _misses;
  int get falseMarks => _falseMarks;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.panels.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct =>
      reviewing &&
      _picks.length == panel.matches.length &&
      _picks.containsAll(panel.matches);
  @override
  int get points {
    final numerator = hits * 2;
    final total = numerator + misses + falseMarks;
    return total == 0 ? 0 : (100 * numerator / total).round();
  }

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return true;
    final index = int.tryParse(action, radix: 36);
    return index != null &&
        index >= 0 &&
        index < panel.tiles.length &&
        mark(index) == action;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case checkAction:
        final matches = panel.matches;
        _hits += _picks.intersection(matches).length;
        _misses += matches.difference(_picks).length;
        _falseMarks += _picks.difference(matches).length;
        _reviewing = true;
      case advanceAction:
        _round++;
        _reviewing = false;
        _picks.clear();
      default:
        final index = int.parse(action, radix: 36);
        if (!_picks.remove(index)) _picks.add(index);
    }
    return true;
  }
}

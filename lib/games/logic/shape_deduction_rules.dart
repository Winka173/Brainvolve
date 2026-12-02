import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum ShapeTrait { shape, texture, quantity, size }

enum ShapeRelation { exactlyOne, neither, implies, equivalent }

typedef ShapeClaim = ({ShapeTrait trait, int value});

final class ShapeClue {
  const ShapeClue(this.relation, this.left, this.right);

  final ShapeRelation relation;
  final ShapeClaim left;
  final ShapeClaim right;

  bool accepts(List<int> design) {
    final first = design[left.trait.index] == left.value;
    final second = design[right.trait.index] == right.value;
    return switch (relation) {
      ShapeRelation.exactlyOne => first != second,
      ShapeRelation.neither => !first && !second,
      ShapeRelation.implies => !first || second,
      ShapeRelation.equivalent => first == second,
    };
  }
}

enum ShapeDeductionTier {
  starter(5, 3, 3, [ShapeRelation.exactlyOne, ShapeRelation.neither]),
  standard(6, 4, 3, [
    ShapeRelation.exactlyOne,
    ShapeRelation.neither,
    ShapeRelation.implies,
  ]),
  advanced(7, 4, 4, ShapeRelation.values);

  const ShapeDeductionTier(
    this.rounds,
    this.traits,
    this.options,
    this.relations,
  );

  final int rounds;
  final int traits;
  final int options;
  final List<ShapeRelation> relations;

  static final _designs = {for (final tier in values) tier: _enumerate(tier)};
  static final _clues = {
    for (final tier in values) tier: _enumerateClues(tier),
  };

  static List<List<int>> _enumerate(ShapeDeductionTier tier) {
    var count = 1;
    for (var i = 0; i < tier.traits; i++) {
      count *= tier.options;
    }
    return List.generate(count, (code) {
      var codeLeft = code;
      return List<int>.unmodifiable(
        List.generate(tier.traits, (_) {
          final value = codeLeft % tier.options;
          codeLeft ~/= tier.options;
          return value;
        }),
      );
    });
  }

  static List<ShapeClue> _enumerateClues(ShapeDeductionTier tier) => [
    for (var left = 0; left < tier.traits; left++)
      for (var right = left + 1; right < tier.traits; right++)
        for (var first = 0; first < tier.options; first++)
          for (var second = 0; second < tier.options; second++)
            for (final relation in tier.relations) ...[
              ShapeClue(
                relation,
                (trait: ShapeTrait.values[left], value: first),
                (trait: ShapeTrait.values[right], value: second),
              ),
              if (relation == ShapeRelation.implies)
                ShapeClue(
                  relation,
                  (trait: ShapeTrait.values[right], value: second),
                  (trait: ShapeTrait.values[left], value: first),
                ),
            ],
  ];
}

final class ShapeDeductionPuzzle {
  const ShapeDeductionPuzzle._(this.tier, this.clues, this.target);

  final ShapeDeductionTier tier;
  final List<ShapeClue> clues;
  final List<int> target;
}

final class ShapeDeductionDeck {
  ShapeDeductionDeck({required int seed, required ShapeDeductionTier tier})
    : puzzles = _generate(seed, tier);

  const ShapeDeductionDeck.practice()
    : puzzles = const [
        ShapeDeductionPuzzle._(
          ShapeDeductionTier.starter,
          [
            ShapeClue(
              ShapeRelation.neither,
              (trait: ShapeTrait.shape, value: 0),
              (trait: ShapeTrait.texture, value: 2),
            ),
            ShapeClue(
              ShapeRelation.neither,
              (trait: ShapeTrait.shape, value: 2),
              (trait: ShapeTrait.texture, value: 0),
            ),
            ShapeClue(
              ShapeRelation.exactlyOne,
              (trait: ShapeTrait.shape, value: 1),
              (trait: ShapeTrait.quantity, value: 1),
            ),
            ShapeClue(
              ShapeRelation.exactlyOne,
              (trait: ShapeTrait.texture, value: 1),
              (trait: ShapeTrait.quantity, value: 2),
            ),
          ],
          [1, 1, 0],
        ),
      ];

  static const gameId = 'LOG15';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<ShapeDeductionPuzzle> puzzles;

  static List<ShapeDeductionPuzzle> _generate(
    int seed,
    ShapeDeductionTier tier,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final designs = ShapeDeductionTier._designs[tier]!;
    final targets = designs.toList();
    random.shuffle(targets);
    return List.unmodifiable(
      targets
          .take(tier.rounds)
          .map((target) => _puzzle(random, tier, designs, target)),
    );
  }

  static ShapeDeductionPuzzle _puzzle(
    SeededRandom random,
    ShapeDeductionTier tier,
    List<List<int>> designs,
    List<int> target,
  ) {
    final pool = ShapeDeductionTier._clues[tier]!
        .where((clue) => clue.accepts(target))
        .toList();
    random.shuffle(pool);
    final clues = <ShapeClue>[];
    var remaining = designs;
    while (remaining.length > 1) {
      final next = _balancedClue(pool, remaining);
      clues.add(next.$1);
      pool.remove(next.$1);
      remaining = next.$2;
    }
    for (var index = clues.length - 1; index >= 0; index--) {
      final clue = clues.removeAt(index);
      final anotherSolution = designs.any(
        (design) =>
            design != target && clues.every((entry) => entry.accepts(design)),
      );
      if (anotherSolution) clues.insert(index, clue);
    }
    random.shuffle(clues);
    return ShapeDeductionPuzzle._(tier, List.unmodifiable(clues), target);
  }

  static (ShapeClue, List<List<int>>) _balancedClue(
    List<ShapeClue> pool,
    List<List<int>> designs,
  ) {
    ShapeClue? selected;
    List<List<int>>? kept;
    var closest = designs.length;
    var tested = 0;
    for (final clue in pool) {
      final survivors = designs.where(clue.accepts).toList();
      if (survivors.length == designs.length) continue;
      final gap = (2 * survivors.length - designs.length).abs();
      if (gap < closest) {
        selected = clue;
        kept = survivors;
        closest = gap;
      }
      if (++tested == 10 || gap == 0) break;
    }
    if (selected == null || kept == null) {
      throw StateError('No clue distinguishes the remaining designs.');
    }
    return (selected, kept);
  }
}

final class ShapeDeductionRun implements RoundRun {
  ShapeDeductionRun(this.deck);

  static const scoreVersion = 1;
  static const gradeAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final ShapeDeductionDeck deck;
  final _picked = List<int?>.filled(ShapeTrait.values.length, null);
  var _round = 0;
  var _hits = 0;
  var _reviewing = false;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && designHits == puzzle.tier.traits;
  @override
  int get points => (100 * _hits / (roundCount * puzzle.tier.traits)).round();

  ShapeDeductionPuzzle get puzzle => deck.puzzles[_round];
  int get hits => _hits;
  int get designHits => puzzle.target.indexed
      .where((entry) => _picked[entry.$1] == entry.$2)
      .length;

  int? getChoice(ShapeTrait trait) => _picked[trait.index];

  static String select(ShapeTrait trait, int value) =>
      (trait.index * 4 + value).toRadixString(36);

  (ShapeTrait, int)? _selection(String action) {
    final value = int.tryParse(action, radix: 36);
    if (value == null || value < 0 || value ~/ 4 >= puzzle.tier.traits) {
      return null;
    }
    final trait = ShapeTrait.values[value ~/ 4];
    final option = value % 4;
    return option < puzzle.tier.options && select(trait, option) == action
        ? (trait, option)
        : null;
  }

  @override
  bool canApply(String action) => reviewing
      ? action == advanceAction && !complete
      : action == gradeAction
      ? _picked.take(puzzle.tier.traits).every((choice) => choice != null)
      : _selection(action) != null;

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case gradeAction:
        _hits += designHits;
        _reviewing = true;
      case advanceAction:
        _round++;
        _picked.fillRange(0, _picked.length, null);
        _reviewing = false;
      default:
        final (trait, value) = _selection(action)!;
        _picked[trait.index] = value;
    }
    return true;
  }
}

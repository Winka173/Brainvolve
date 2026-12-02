import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../patterns/pattern_matrix_rules.dart';

enum FocusCue {
  shapeQuantity([0, 1]),
  shapeFill([0, 2]),
  quantityFill([1, 2]),
  allTraits([0, 1, 2]);

  const FocusCue(this.traits);

  final List<int> traits;

  bool matches(PatternTile reference, PatternTile tile) =>
      traits.every((trait) => reference.valueAt(trait) == tile.valueAt(trait));
}

enum FocusTargetTier {
  starter(3, 4, 5, 2, [FocusCue.shapeQuantity]),
  standard(4, 4, 6, 3, [FocusCue.shapeFill, FocusCue.quantityFill]),
  advanced(4, 5, 7, 4, [FocusCue.allTraits]);

  const FocusTargetTier(
    this.rows,
    this.columns,
    this.rounds,
    this.minTargets,
    this.cues,
  );

  final int rows;
  final int columns;
  final int rounds;
  final int minTargets;
  final List<FocusCue> cues;
}

final class FocusTargetPuzzle {
  const FocusTargetPuzzle._({
    required this.columns,
    required this.cue,
    required this.reference,
    required this.tiles,
    required this.targetCount,
  });

  static const practice = FocusTargetPuzzle._(
    columns: 3,
    cue: FocusCue.shapeQuantity,
    reference: PatternTile(symbol: 0, count: 1, mark: 1),
    targetCount: 2,
    tiles: [
      PatternTile(symbol: 0, count: 1, mark: 0),
      PatternTile(symbol: 1, count: 1, mark: 1),
      PatternTile(symbol: 0, count: 0, mark: 1),
      PatternTile(symbol: 2, count: 1, mark: 1),
      PatternTile(symbol: 0, count: 1, mark: 2),
      PatternTile(symbol: 0, count: 2, mark: 0),
    ],
  );

  final int columns;
  final FocusCue cue;
  final PatternTile reference;
  final List<PatternTile> tiles;
  final int targetCount;

  Set<int> get targets => {
    for (final (index, tile) in tiles.indexed)
      if (cue.matches(reference, tile)) index,
  };

  static FocusTargetPuzzle _generate(
    SeededRandom random,
    FocusTargetTier tier,
    int round,
  ) {
    final cue = tier.cues[round % tier.cues.length];
    final reference = PatternTile(
      symbol: random.next(3),
      count: random.next(3),
      mark: random.next(3),
    );
    final count = tier.minTargets + random.next(3);
    final ignored = [
      for (var index = 0; index < 3; index++)
        if (!cue.traits.contains(index)) index,
    ];

    PatternTile varyIrrelevant(PatternTile tile) {
      for (final trait in ignored) {
        tile = tile.vary(trait, random.next(3));
      }
      return tile;
    }

    final tiles = [
      for (var index = 0; index < count; index++) varyIrrelevant(reference),
    ];
    final distractors = tier.rows * tier.columns - count;
    for (var index = 0; index < distractors; index++) {
      final changed = random.next(cue.traits.length);
      var tile = reference.vary(cue.traits[changed], 1 + random.next(2));
      if (index >= distractors * 2 ~/ 3) {
        final other = (changed + 1) % cue.traits.length;
        tile = tile.vary(cue.traits[other], 1 + random.next(2));
      }
      tiles.add(varyIrrelevant(tile));
    }
    random.shuffle(tiles);
    return FocusTargetPuzzle._(
      columns: tier.columns,
      cue: cue,
      reference: reference,
      tiles: List.unmodifiable(tiles),
      targetCount: count,
    );
  }
}

final class FocusTargetDeck {
  FocusTargetDeck({required int seed, required FocusTargetTier tier})
    : puzzles = _generate(seed, tier);
  const FocusTargetDeck.practice()
    : puzzles = const [FocusTargetPuzzle.practice];

  static const gameId = 'ATT01';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<FocusTargetPuzzle> puzzles;

  static List<FocusTargetPuzzle> _generate(int seed, FocusTargetTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        FocusTargetPuzzle._generate(random, tier, round),
    ]);
  }
}

final class FocusTargetRun implements RoundRun {
  FocusTargetRun(this.deck);

  static const scoreVersion = 1;
  static const submit = '!';
  static const advance = ChoiceRun.advanceAction;
  final FocusTargetDeck deck;
  final _selection = <int>{};
  int _round = 0;
  int _hits = 0;
  int _lastHits = 0;
  bool _reviewing = false;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  int get lastHits => _lastHits;
  int get hits => _hits;
  FocusTargetPuzzle get puzzle => deck.puzzles[_round];
  Set<int> get selection => Set.unmodifiable(_selection);
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => _lastHits == puzzle.targetCount;
  @override
  bool get complete => reviewing && _round == deck.puzzles.length - 1;
  bool get ready => _selection.length == puzzle.targetCount;
  int get totalTargets =>
      deck.puzzles.fold(0, (sum, puzzle) => sum + puzzle.targetCount);
  @override
  int get points => (100 * _hits / totalTargets).round();

  bool canToggle(int position) =>
      !reviewing &&
      position >= 0 &&
      position < puzzle.tiles.length &&
      (_selection.contains(position) || !ready);

  bool toggle(int position) {
    if (!canToggle(position)) return false;
    if (!_selection.remove(position)) _selection.add(position);
    return true;
  }

  @override
  bool canApply(String action) {
    if (action == submit) return !reviewing && ready;
    if (action == advance) return reviewing && !complete;
    final position = int.tryParse(action, radix: 20);
    return action.length == 1 &&
        position != null &&
        position.toRadixString(20) == action &&
        canToggle(position);
  }

  @override
  bool apply(String action) {
    switch (action) {
      case submit:
        if (reviewing || !ready) return false;
        _lastHits = _selection.intersection(puzzle.targets).length;
        _hits += _lastHits;
        _reviewing = true;
        return true;
      case advance:
        if (!reviewing || complete) return false;
        _round++;
        _selection.clear();
        _reviewing = false;
        return true;
      default:
        final position = int.tryParse(action, radix: 20);
        return action.length == 1 &&
            position != null &&
            position.toRadixString(20) == action &&
            toggle(position);
    }
  }
}

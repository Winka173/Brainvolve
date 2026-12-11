import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum MosaicMatchTier {
  starter(rounds: 5, size: 3, mirror: false),
  standard(rounds: 6, size: 4, mirror: false),
  advanced(rounds: 6, size: 4, mirror: true);

  const MosaicMatchTier({
    required this.rounds,
    required this.size,
    required this.mirror,
  });

  final int rounds;
  final int size;

  /// Whether the player builds the left-to-right mirror image of the target.
  final bool mirror;
}

/// A tile is a square split on a diagonal; the value names its filled corner:
/// 0 top left, 1 top right, 2 bottom right, 3 bottom left.
typedef Tile = int;

/// The same tile flipped left to right.
Tile mirrorTile(Tile tile) => const [1, 0, 3, 2][tile];

final class MosaicPuzzle {
  MosaicPuzzle(this.size, Iterable<Tile> target, this.mirror)
    : target = List.unmodifiable(target);

  final int size;
  final List<Tile> target;
  final bool mirror;

  /// The tile map the player must build.
  List<Tile> get goal => [
    for (var r = 0; r < size; r++)
      for (var c = 0; c < size; c++)
        mirror
            ? mirrorTile(target[r * size + size - 1 - c])
            : target[r * size + c],
  ];
}

final class MosaicMatchDeck {
  MosaicMatchDeck({required int seed, required this.tier})
    : puzzles = _generate(seed, tier);

  MosaicMatchDeck.practice()
    : tier = MosaicMatchTier.starter,
      puzzles = List.unmodifiable([
        MosaicPuzzle(2, const [0, 1, 3, 2], false),
      ]);

  static const gameId = 'PAT07';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final MosaicMatchTier tier;
  final List<MosaicPuzzle> puzzles;

  static List<MosaicPuzzle> _generate(int seed, MosaicMatchTier tier) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final used = <String>{};
    final puzzles = <MosaicPuzzle>[];
    while (puzzles.length < tier.rounds) {
      final cells = tier.size * tier.size;
      final target = [for (var i = 0; i < cells; i++) random.next(4)];
      // Every orientation appears, and the start position is never the goal.
      if (target.toSet().length < 4 && tier.size > 2) continue;
      final puzzle = MosaicPuzzle(tier.size, target, tier.mirror);
      if (puzzle.goal.every((tile) => tile == 0)) continue;
      if (used.add(target.join())) puzzles.add(puzzle);
    }
    return List.unmodifiable(puzzles);
  }
}

final class MosaicMatchRun implements RoundRun {
  MosaicMatchRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const clearAction = 'c';
  static const editLimit = 100;
  static const _cellBase = 0x0C00;
  static String turnAction(int cell) => String.fromCharCode(_cellBase + cell);

  final MosaicMatchDeck deck;
  final _tiles = <Tile>[];
  var _round = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  MosaicPuzzle get puzzle => deck.puzzles[round];
  List<Tile> get tiles => List.unmodifiable(_tiles);
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  /// Cells whose tile differs from the goal.
  List<int> get mismatches => [
    for (var i = 0; i < _tiles.length; i++)
      if (_tiles[i] != puzzle.goal[i]) i,
  ];

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && mismatches.isEmpty;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return true;
    if (exhausted || action.length != 1) return false;
    if (action == clearAction) return _tiles.any((tile) => tile != 0);
    final cell = action.codeUnitAt(0) - _cellBase;
    return cell >= 0 && cell < _tiles.length;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
      case checkAction:
        _reviewing = true;
        if (correct) _totalCorrect++;
      case clearAction:
        _edits++;
        _tiles.fillRange(0, _tiles.length, 0);
      default:
        _edits++;
        final cell = action.codeUnitAt(0) - _cellBase;
        _tiles[cell] = (_tiles[cell] + 1) % 4;
    }
    return true;
  }

  void _reset() {
    _tiles
      ..clear()
      ..addAll(List.filled(puzzle.size * puzzle.size, 0));
    _edits = 0;
  }
}

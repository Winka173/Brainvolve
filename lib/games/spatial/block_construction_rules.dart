import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'cube_counting_rules.dart';

enum BlockConstructionTier {
  starter(side: 3, layers: 2, stacks: 4, spread: 3, rounds: 6),
  standard(side: 4, layers: 3, stacks: 6, spread: 3, rounds: 8),
  advanced(side: 4, layers: 4, stacks: 9, spread: 3, rounds: 10);

  const BlockConstructionTier({
    required this.side,
    required this.layers,
    required this.stacks,
    required this.spread,
    required this.rounds,
  });

  final int side;
  final int layers;
  final int stacks;
  final int spread;
  final int rounds;
}

/// A supported voxel model stored as one stack height per base cell.
final class BlockModel {
  BlockModel(this.side, Iterable<int> heights)
    : heights = List.unmodifiable(heights) {
    if (side < 1 || this.heights.length != side * side) {
      throw ArgumentError.value(side, 'side');
    }
  }

  final int side;
  final List<int> heights;

  int get blocks => heights.fold(0, (sum, height) => sum + height);
  int get height =>
      heights.fold(0, (top, height) => height > top ? height : top);

  /// Heights shown at each base cell after [turn] quarter turns of the view.
  List<int> turned(int turn) => [
    for (var row = 0; row < side; row++)
      for (var column = 0; column < side; column++)
        heights[rotatedCubeIndex(side, row, column, turn)],
  ];

  /// The occupied bounding box, independent of the model's place on the base.
  String get footprint {
    var top = side, bottom = -1, left = side, right = -1;
    for (final (index, height) in heights.indexed) {
      if (height == 0) continue;
      final row = index ~/ side, column = index % side;
      if (row < top) top = row;
      if (row > bottom) bottom = row;
      if (column < left) left = column;
      if (column > right) right = column;
    }
    if (bottom < 0) return '';
    return [
      for (var row = top; row <= bottom; row++)
        [
          for (var column = left; column <= right; column++)
            heights[row * side + column],
        ].join(','),
    ].join('/');
  }

  /// Equal footprints under a quarter turn describe the same physical model.
  String get signature => ([
    for (var turn = 0; turn < 4; turn++)
      BlockModel(side, turned(turn)).footprint,
  ]..sort()).first;

  bool congruent(BlockModel other) {
    if (other.side != side || other.blocks != blocks) return false;
    final shape = other.footprint;
    for (var turn = 0; turn < 4; turn++) {
      if (BlockModel(side, turned(turn)).footprint == shape) return true;
    }
    return false;
  }

  /// Every base cell shows its top face, or the bare base, in at least one view.
  bool get readable {
    final seen = List.filled(side * side, false);
    for (var turn = 0; turn < 4; turn++) {
      final shown = turned(turn);
      for (var row = 0; row < side; row++) {
        for (var column = 0; column < side; column++) {
          if (!_hidden(shown, row, column)) {
            seen[rotatedCubeIndex(side, row, column, turn)] = true;
          }
        }
      }
    }
    return seen.every((visible) => visible);
  }

  /// Follows the viewing ray from the centre of a top face toward the viewer.
  ///
  /// The isometric painter keeps a point fixed on screen along (1, 1, 0.9).
  /// Heights are scaled by 20 so every comparison stays in integers.
  /// A ray that grazes a vertical edge counts as hidden.
  bool _hidden(List<int> shown, int row, int column) {
    final base = 20 * shown[row * side + column];
    int? at(int r, int c) =>
        r < side && c < side ? 20 * shown[r * side + c] : null;
    for (var step = 0; row + step < side || column + step < side; step++) {
      final enter = at(row + step, column + step);
      if (step > 0 && enter != null && enter > base + 18 * step - 9) {
        return true;
      }
      final edge = base + 18 * step + 9;
      final left = at(row + step + 1, column + step);
      final right = at(row + step, column + step + 1);
      if ((left != null && left > edge) || (right != null && right > edge)) {
        return true;
      }
    }
    return false;
  }

  /// Fewest missing and extra blocks over every placement of the target.
  ({int missing, int extra}) difference(BlockModel built) {
    var best = (missing: blocks, extra: built.blocks);
    for (var turn = 0; turn < 4; turn++) {
      final shown = turned(turn);
      for (var down = 1 - side; down < side; down++) {
        for (var across = 1 - side; across < side; across++) {
          var missing = 0, extra = 0, fits = true;
          for (final (index, height) in shown.indexed) {
            if (height == 0) continue;
            final row = index ~/ side + down, column = index % side + across;
            if (row < 0 || row >= side || column < 0 || column >= side) {
              fits = false;
              break;
            }
          }
          if (!fits) continue;
          final placed = List.filled(side * side, 0);
          for (final (index, height) in shown.indexed) {
            if (height == 0) continue;
            placed[(index ~/ side + down) * side + index % side + across] =
                height;
          }
          for (var index = 0; index < placed.length; index++) {
            final gap = placed[index] - built.heights[index];
            if (gap > 0) missing += gap;
            if (gap < 0) extra -= gap;
          }
          if (missing + extra < best.missing + best.extra) {
            best = (missing: missing, extra: extra);
          }
        }
      }
    }
    return best;
  }
}

final class BlockConstructionPuzzle {
  const BlockConstructionPuzzle(this.target, this.layers);

  final BlockModel target;
  final int layers;
  int get side => target.side;
}

final class BlockConstructionDeck {
  factory BlockConstructionDeck({
    required int seed,
    required BlockConstructionTier tier,
  }) {
    final (puzzles, fallbacks) = _generate(seed, tier);
    return BlockConstructionDeck._(tier, puzzles, fallbacks);
  }

  BlockConstructionDeck._(this.tier, this.puzzles, this.fallbacks);

  BlockConstructionDeck.practice()
    : tier = BlockConstructionTier.starter,
      fallbacks = 0,
      puzzles = List.unmodifiable([
        BlockConstructionPuzzle(BlockModel(2, const [2, 1, 1, 0]), 2),
      ]);

  static const gameId = 'SPA10';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  static const attempts = 400;

  /// Readable, distinct models used only if the bounded search finds none.
  static final fallback = {
    BlockConstructionTier.starter: const [
      [0, 0, 0, 0, 2, 1, 0, 2, 2],
      [2, 2, 1, 1, 1, 0, 0, 0, 0],
      [0, 0, 0, 0, 2, 0, 1, 2, 1],
    ],
    BlockConstructionTier.standard: const [
      [0, 1, 2, 1, 0, 3, 3, 3, 0, 0, 2, 0, 0, 0, 0, 0],
      [0, 2, 1, 1, 0, 0, 1, 1, 0, 0, 2, 3, 0, 0, 0, 0],
      [0, 0, 2, 1, 0, 3, 3, 3, 0, 0, 3, 1, 0, 0, 0, 0],
    ],
    BlockConstructionTier.advanced: const [
      [0, 0, 0, 2, 0, 0, 1, 4, 2, 2, 3, 4, 0, 1, 2, 0],
      [0, 0, 1, 2, 0, 4, 2, 2, 0, 4, 4, 3, 0, 3, 1, 1],
      [0, 0, 4, 2, 0, 0, 3, 3, 0, 4, 3, 2, 0, 2, 3, 1],
    ],
  };

  final BlockConstructionTier tier;
  final List<BlockConstructionPuzzle> puzzles;

  /// Rounds that used the curated bank because the bounded search failed.
  final int fallbacks;

  static (List<BlockConstructionPuzzle>, int) _generate(
    int seed,
    BlockConstructionTier tier,
  ) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
    final random = SeededRandom(seed);
    final used = <String>{};
    final puzzles = <BlockConstructionPuzzle>[];
    var fallbacks = 0;
    for (var round = 0; round < tier.rounds; round++) {
      BlockModel? found;
      for (var attempt = 0; attempt < attempts && found == null; attempt++) {
        final model = _build(random, tier);
        if (model.readable && used.add(model.signature)) found = model;
      }
      if (found == null) {
        fallbacks++;
        found = BlockModel(
          tier.side,
          fallback[tier]![round % fallback[tier]!.length],
        );
      }
      puzzles.add(BlockConstructionPuzzle(found, tier.layers));
    }
    return (List<BlockConstructionPuzzle>.unmodifiable(puzzles), fallbacks);
  }

  static BlockModel _build(SeededRandom random, BlockConstructionTier tier) {
    final side = tier.side;
    final amount = tier.stacks + random.next(tier.spread);
    final occupied = <int>[random.next(side * side)];
    final frontier = <int>{..._neighbors(occupied.first, side)};
    while (occupied.length != amount) {
      final position = frontier.elementAt(random.next(frontier.length));
      occupied.add(position);
      frontier.remove(position);
      frontier.addAll(
        _neighbors(position, side).where((cell) => !occupied.contains(cell)),
      );
    }
    final heights = List.filled(side * side, 0);
    for (final position in occupied) {
      heights[position] = 1 + random.next(tier.layers);
    }
    heights[occupied[random.next(occupied.length)]] = tier.layers;
    return BlockModel(side, heights);
  }

  static Iterable<int> _neighbors(int index, int side) sync* {
    final row = index ~/ side, column = index % side;
    if (row > 0) yield index - side;
    if (row + 1 < side) yield index + side;
    if (column > 0) yield index - 1;
    if (column + 1 < side) yield index + 1;
  }
}

enum BlockCellState { placed, covered, open, unsupported }

final class BlockConstructionRun implements RoundRun {
  BlockConstructionRun(this.deck) {
    _reset();
  }

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const checkAction = '+';
  static const undoAction = 'u';
  static const clearAction = 'c';
  static const turnAction = 't';
  static const editLimit = 120;
  static const _cellBase = 0x0A00;
  static String layerAction(int layer) => '$layer';
  static String cellAction(int index) => String.fromCharCode(_cellBase + index);

  final BlockConstructionDeck deck;
  final _history = <List<int>>[];
  var _round = 0;
  var _layer = 1;
  var _turn = 0;
  var _edits = 0;
  var _totalCorrect = 0;
  var _reviewing = false;

  BlockConstructionPuzzle get puzzle => deck.puzzles[round];
  BlockModel get built => BlockModel(puzzle.side, _history.last);
  int get layer => _layer;
  int get turn => _turn;
  int get edits => _edits;
  bool get exhausted => _edits >= editLimit;
  int get totalCorrect => _totalCorrect;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && puzzle.target.congruent(built);
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * totalCorrect / roundCount).round();

  BlockCellState cell(int index) {
    final height = _history.last[index];
    if (height == layer) return BlockCellState.placed;
    if (height > layer) return BlockCellState.covered;
    return height == layer - 1
        ? BlockCellState.open
        : BlockCellState.unsupported;
  }

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (action == checkAction) return true;
    if (exhausted || action.length != 1) return false;
    switch (action) {
      case undoAction:
        return _history.length > 1;
      case clearAction:
        return _history.last.any((height) => height > 0);
      case turnAction:
        return true;
    }
    final number = int.tryParse(action);
    if (number != null) {
      return number >= 1 && number <= puzzle.layers && number != layer;
    }
    final index = action.codeUnitAt(0) - _cellBase;
    if (index < 0 || index >= puzzle.side * puzzle.side) return false;
    final state = cell(index);
    return state == BlockCellState.placed || state == BlockCellState.open;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case advanceAction:
        _round++;
        _reviewing = false;
        _reset();
        return true;
      case checkAction:
        _reviewing = true;
        if (correct) _totalCorrect++;
        return true;
    }
    _edits++;
    switch (action) {
      case undoAction:
        _history.removeLast();
      case clearAction:
        _history.add(List.filled(puzzle.side * puzzle.side, 0));
      case turnAction:
        _turn = (_turn + 1) % 4;
      default:
        final number = int.tryParse(action);
        if (number != null) {
          _layer = number;
        } else {
          final index = action.codeUnitAt(0) - _cellBase;
          final next = [..._history.last];
          next[index] = cell(index) == BlockCellState.placed
              ? layer - 1
              : layer;
          _history.add(next);
        }
    }
    return true;
  }

  void _reset() {
    _history
      ..clear()
      ..add(List.filled(puzzle.side * puzzle.side, 0));
    _layer = 1;
    _turn = 0;
    _edits = 0;
  }
}
